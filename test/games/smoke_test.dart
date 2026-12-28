import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/depth/play_modes.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';

import '../helpers/game_harness.dart';

void main() {
  test('registry ids are unique and metadata is filled in', () {
    final ids = gameRegistry.map((g) => g.id).toSet();
    expect(ids.length, gameRegistry.length);
    for (final g in gameRegistry) {
      expect(g.title, isNotEmpty);
      expect(g.tagline, isNotEmpty);
      expect(g.howToPlay.split('\n').length, inInclusiveRange(2, 4), reason: g.id);
      expect(g.iconSprite.length, 16, reason: '${g.id} icon must be 16x16');
      expect(g.iconSprite.every((r) => r.length == 16), isTrue, reason: '${g.id} icon must be 16x16');
      expect(
        g.levelCount,
        g.hasWorlds
            ? 200
            : g.category == GameCategory.casino
            ? 15
            : 30,
      );
    }
  });

  for (final game in gameRegistry) {
    for (final level in game.hasWorlds ? const [0, 19, 99, 199] : const [0]) {
      testWidgets('${game.id} level ${level + 1} runs a few frames', (tester) async {
        await pumpGame(tester, game, level: level, shapeMode: true);
        await _poke(tester);
      });
    }
    if (game.hasEndlessMode) {
      testWidgets('${game.id} runs its own endless level', (tester) async {
        await pumpGame(tester, game, level: LevelConfig.endlessIndex, reduceMotion: true);
        await _poke(tester);
      });
    }
    if (game.hasWorlds) {
      testWidgets('${game.id} runs round 31 of an Endless run', (tester) async {
        final config = LevelConfig.endlessStage(game, 7, 30);
        await pumpGame(
          tester,
          game,
          run: RunHost(config: config, onResult: (_) {}, summary: (_) => const []),
        );
        await _poke(tester);
      });
    }
  }
}

/// Starts the level, lets it run and touches the play area.
Future<void> _poke(WidgetTester tester) async {
  await skipNote(tester);
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  final center = tester.getCenter(find.byType(PixelViewport));
  await tester.tapAt(center);
  await tester.dragFrom(center, const Offset(30, 60));
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pump(const Duration(milliseconds: 100));
  expect(tester.takeException(), isNull);
}
