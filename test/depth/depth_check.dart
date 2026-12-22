import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Checks the 200 normal and 50 hard levels of [game]: every one is [valid],
/// no two are the same, all come quickly, and the numbers in [rising] (or
/// [falling]) follow the difficulty from World to World.
///
/// [build] makes a level, [print] turns it into text that is equal only for
/// equal levels.
void checkDepth<T>(
  MiniGame game, {
  required T Function(LevelConfig c) build,
  required void Function(LevelConfig c, T level) valid,
  required Object Function(T level) print,
  Map<String, num Function(T level)> rising = const {},
  Map<String, num Function(T level)> falling = const {},
}) {
  final normal = [for (var i = 0; i < kDepthLevels; i++) LevelConfig.world(game, i)];
  final hard = [for (var i = 0; i < 50; i++) LevelConfig.world(game, i * 4, hard: true)];

  test('${game.id}: 250 different levels, all valid and quick to make', () {
    final seen = <String, String>{};
    final slow = <(int, String)>[];
    var total = 0;
    for (final c in [...normal, ...hard]) {
      final name = '${game.id} ${c.mode.name} ${c.levelIndex + 1} ${c.modifiers.map((m) => m.label)}';
      final watch = Stopwatch()..start();
      final level = build(c);
      final ms = (watch..stop()).elapsedMicroseconds ~/ 1000;
      total += ms;
      if (ms > 50) slow.add((ms, name));
      valid(c, level);
      final text = '${print(level)}';
      expect(seen[text], isNull, reason: '$name is the same as ${seen[text]}');
      seen[text] = name;
      expect('${print(build(c))}', text, reason: '$name must not change');
    }
    // Soft budget: a busy test machine may stumble over a few levels.
    expect(total / 250, lessThan(50), reason: 'average ms, slowest: $slow');
    expect(slow.length, lessThan(13), reason: 'over 50 ms: $slow');
  });

  double average(Iterable<LevelConfig> levels, num Function(T) of) =>
      levels.fold<double>(0, (a, c) => a + of(build(c))) / levels.length;

  for (final (map, sign) in [(rising, 1), (falling, -1)]) {
    for (final MapEntry(:key, :value) in map.entries) {
      test('${game.id}: $key ${sign > 0 ? 'rises' : 'falls'} with the Worlds', () {
        final worlds = [
          for (var w = 0; w < kLevelWorlds; w++)
            average(normal.skip(w * kWorldLevels).take(kWorldLevels), value) * sign,
          average(hard.skip(40), value) * sign,
        ];
        final reach = worlds.last - worlds.first;
        expect(reach, greaterThan(0), reason: '$worlds');
        for (var w = 1; w < worlds.length; w++) {
          expect(worlds[w], greaterThan(worlds[w - 1] - reach * 0.12), reason: 'World ${w + 1} of $worlds');
        }
      });
    }
  }

  test('${game.id}: has its modifiers', () {
    expect(game.modifiers.length, inInclusiveRange(3, 6));
    expect(game.modifiers.toSet(), hasLength(game.modifiers.length));
    final used = {for (final c in normal) ...c.modifiers};
    expect(used, game.modifiers.toSet());
    expect(normal.take(60).any((c) => c.modifiers.isNotEmpty), isFalse);
    expect(hard.every((c) => c.modifiers.length == 2), isTrue);
    for (final m in game.modifiers) {
      expect(game.modifierText(m), isNotEmpty);
    }
    if (game.category == GameCategory.calm) expect(LevelModifier.gentle, containsAll(game.modifiers));
  });
}
