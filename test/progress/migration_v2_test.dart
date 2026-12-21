import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/progress/migration.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// `save_v1.json` was written by the app before Adventure and Casino existed.
void main() {
  Map<String, dynamic> raw() =>
      jsonDecode(File('test/fixtures/save_v1.json').readAsStringSync()) as Map<String, dynamic>;

  test('a v1 save keeps everything the player earned', () {
    final p = PlayerProfile.fromJson(migrateProfileJson(raw()));
    expect(p.xp, 1840);
    expect(p.coins, 263);
    expect(p.theme, 'dusk');
    expect(p.hudFrame, 'gold');
    expect(p.owned, containsAll(['dusk', 'gold']));
    expect(p.achievements, containsAll(['first_clear', 'streak_3', 'shopper']));
    expect(p.streak.current, 4);
    expect(p.streak.best, 9);
    expect(p.counter('bubblesPopped'), 212);
    expect(p.counter('missionsDone'), 4);
    expect(p.settings.reduceMotion, isTrue);
    expect(p.settings.music, isFalse);
    final pairs = p.peekGame('pixel_pairs')!;
    expect(pairs.clearedCount, 12);
    for (var i = 0; i < 12; i++) {
      expect(pairs.level(i).stars, 1 + i % 3);
      expect(pairs.level(i).bestScore, 500 + i);
    }
    expect(p.peekGame('block_drop')!.level(0).stars, 3);
  });

  test('a v1 save gains fresh hero, story and bankroll state', () {
    final json = migrateProfileJson(raw());
    expect(json['schemaVersion'], PlayerProfile.schemaVersion);
    final p = PlayerProfile.fromJson(json);
    expect(p.hero.level, 1);
    expect(p.hero.chosen, isFalse);
    expect(p.hero.gear.keys, ['twig', 'tunic', 'acorn']);
    expect(p.story.nodes, isEmpty);
    expect(p.bankroll.chips, 1000);
    expect(p.settings.hideCasino, isFalse);
    expect(p.settings.sessionReminder, isTrue);
  });

  test('no v1 value is dropped or changed', () {
    final before = raw();
    final after = migrateProfileJson(raw());
    for (final e in before.entries) {
      if (e.key != 'schemaVersion') expect(after[e.key], e.value, reason: e.key);
    }
  });

  test('v2 state survives a save and load', () {
    final p = PlayerProfile()
      ..hero.cls = HeroClass.mage
      ..hero.gold = 77
      ..hero.gear['copper_sword'] = 2
      ..story.nodes['c1-1'] = 3
      ..bankroll.chips = 640
      ..settings.hideCasino = true;
    final q = PlayerProfile.fromJson(migrateProfileJson(jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>));
    expect(q.hero.cls, HeroClass.mage);
    expect(q.hero.gold, 77);
    expect(q.hero.gear['copper_sword'], 2);
    expect(q.story.isDone('c1-1'), isTrue);
    expect(q.bankroll.chips, 640);
    expect(q.settings.hideCasino, isTrue);
  });
}
