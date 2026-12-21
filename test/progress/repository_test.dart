import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/progress/migration.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

PlayerProfile _sample() {
  final p = PlayerProfile(xp: 420, coins: 77, theme: 'dusk')
    ..owned.add('dusk')
    ..achievements.add('first_clear')
    ..moods.add(MoodEntry(dateKey: 20261220, gameId: 'breath_orb', before: 2, after: 4))
    ..counters['bubblesPopped'] = 12
    ..nbackTrend.addAll([60, 80]);
  p.game('pixel_pairs').levels[0] = LevelRecord(stars: 3, bestScore: 900, bestTimeMs: 12000, plays: 2);
  p.game('pixel_pairs').tutorialSeen = true;
  p.settings.reduceMotion = true;
  p.streak
    ..current = 4
    ..best = 9
    ..lastDateKey = 20261219;
  return p;
}

void main() {
  test('profile JSON round-trips', () {
    final p = _sample();
    final back = PlayerProfile.fromJson(jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>);
    expect(jsonEncode(back.toJson()), jsonEncode(p.toJson()));
    expect(back.game('pixel_pairs').level(0).stars, 3);
    expect(back.settings.reduceMotion, isTrue);
    expect(back.moods.single.after, 4);
  });

  test('shared prefs repository round-trips', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = SharedPrefsProgressRepository(prefs);
    await repo.save(_sample());
    final loaded = await repo.load();
    expect(loaded.xp, 420);
    expect(loaded.coins, 77);
    expect(loaded.game('pixel_pairs').level(0).bestTimeMs, 12000);
    expect(loaded.streak.best, 9);
    await repo.reset();
    expect((await repo.load()).xp, 0);
  });

  test('corrupt save falls back to a fresh profile', () async {
    SharedPreferences.setMockInitialValues({SharedPrefsProgressRepository.key: '{not json'});
    final repo = SharedPrefsProgressRepository(await SharedPreferences.getInstance());
    expect((await repo.load()).xp, 0);
  });

  test('migration upgrades v0 flat star lists', () {
    final v0 = <String, dynamic>{
      'xp': 100,
      'stars': {
        'light_flip': [3, 2, 0],
      },
    };
    final migrated = migrateProfileJson(v0);
    expect(migrated['schemaVersion'], PlayerProfile.schemaVersion);
    final p = PlayerProfile.fromJson(migrated);
    expect(p.xp, 100);
    expect(p.game('light_flip').level(0).stars, 3);
    expect(p.game('light_flip').level(1).stars, 2);
    expect(p.game('light_flip').levels.containsKey(2), isFalse);
  });

  test('migration leaves current saves untouched', () {
    final j = _sample().toJson();
    expect(jsonEncode(migrateProfileJson(j)), jsonEncode(j));
  });

  test('level unlocking follows clears', () {
    final g = GameProgress();
    expect(g.isUnlocked(0), isTrue);
    expect(g.isUnlocked(1), isFalse);
    g.levels[0] = LevelRecord(stars: 1);
    expect(g.isUnlocked(1), isTrue);
    expect(g.nextLevel(30), 1);
  });
}
