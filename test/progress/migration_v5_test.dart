import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/progress/level_key.dart';
import 'package:pocket_pixels/progress/migration.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// `save_v4.json` was written by the app before games had Worlds.
void main() {
  Map<String, dynamic> raw() =>
      jsonDecode(File('test/fixtures/save_v4.json').readAsStringSync()) as Map<String, dynamic>;
  Map<String, dynamic> part(Object? j, String key) => (j! as Map<String, dynamic>)[key] as Map<String, dynamic>;

  test('results of levels 1 to 30 stay where they were', () {
    final before = part(raw(), 'games');
    final p = PlayerProfile.fromJson(migrateProfileJson(raw()));
    for (final id in ['pixel_pairs', 'pipe_flow', 'number_hunt', 'mega_reels', 'pixel_quest', 'tiny_saga']) {
      final old = part(before[id], 'levels');
      final g = p.peekGame(id)!;
      expect(g.levels, hasLength(old.length), reason: id);
      for (final MapEntry(:key, :value) in old.entries) {
        expect(g.level(int.parse(key)).toJson(), value, reason: '$id $key');
      }
      expect(g.playTimeMs, (before[id] as Map<String, dynamic>)['playTimeMs']);
    }
    expect(p.peekGame('block_drop')!.endlessBest, 5230);
  });

  test('hand-made levels become Classic and Gallery results', () {
    final before = part(raw(), 'games');
    final p = PlayerProfile.fromJson(migrateProfileJson(raw()));
    for (final id in handMadeGames) {
      final old = part(before[id], 'levels');
      final g = p.peekGame(id)!;
      expect(g.levels, isEmpty);
      expect(g.mode(LevelMode.classic), hasLength(old.length));
      for (final MapEntry(:key, :value) in old.entries) {
        expect(g.record(LevelMode.classic, int.parse(key))!.toJson(), value, reason: '$id $key');
      }
    }
  });

  test('campaigns, chips and everything else are untouched', () {
    for (final change in [
      (Map<String, dynamic> b) {},
      (Map<String, dynamic> b) => b
        ..['chips'] = 0
        ..['bankruptAt'] = 1771234567890,
    ]) {
      final j = raw();
      change(part(j, 'bankroll'));
      final before = jsonDecode(jsonEncode(j)) as Map<String, dynamic>;
      final after = migrateProfileJson(j);
      expect(after['schemaVersion'], PlayerProfile.schemaVersion);
      for (final key in before.keys) {
        if (key != 'schemaVersion' && key != 'games') expect(after[key], before[key], reason: key);
      }
      final saved = PlayerProfile.fromJson(after).toJson();
      expect(saved['campaigns'], before['campaigns']);
      expect(saved['bankroll'], before['bankroll']);
    }
  });

  test('nobody loses a level they could play', () {
    final g = PlayerProfile.fromJson(migrateProfileJson(raw())).peekGame('pixel_pairs')!;
    for (var i = 0; i <= 30; i++) {
      expect(WorldRules.levelOpen(g, i), isTrue, reason: 'level ${i + 1}');
    }
    expect(WorldRules.nextLevel(g), 30);
  });

  test('stored totals are rebuilt when missing or wrong', () {
    final g = GameProgress(levels: {0: LevelRecord(stars: 3), 25: LevelRecord(stars: 2)});
    final j = jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>;
    expect((GameProgress.fromJson(j).totals.total, GameProgress.fromJson(j).totals.worlds[1]), (5, 2));
    for (final bad in <Object?>[
      null,
      'x',
      {'w': <int>[], 't': 5},
      {'w': List.filled(10, 60), 't': 600},
    ]) {
      expect(GameProgress.fromJson({...j, 'totals': bad}).totals, StarTotals.of(g));
    }
  });

  test('only played levels are stored, and unknown keys are skipped', () {
    final g = GameProgress()..level(12);
    expect(g.toJson()['levels'], isEmpty);
    final odd = GameProgress.fromJson({
      'levels': {
        'n3': {'s': 1},
        'q9': {'s': 3},
        '': {'s': 3},
        'nx': {'s': 3},
      },
    });
    expect(odd.records.keys, ['n3']);
  });
}
