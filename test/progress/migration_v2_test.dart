import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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

  test('a v1 save gains fresh campaigns and chips, and no gift', () {
    final json = migrateProfileJson(raw());
    expect(json['schemaVersion'], PlayerProfile.schemaVersion);
    final p = PlayerProfile.fromJson(json);
    expect(p.campaigns, isEmpty);
    expect(p.adventureGift, 0);
    expect(p.bankroll.chips, 1000);
    expect(p.settings.hideCasino, isFalse);
    expect(p.settings.sessionReminder, isTrue);
  });

  test('no v1 value is dropped or changed', () {
    final before = raw();
    final after = migrateProfileJson(raw());
    for (final e in before.entries) {
      if (e.key != 'schemaVersion' && e.key != 'games') expect(after[e.key], e.value, reason: e.key);
    }
    // Since v5 a level is stored under its mode as well.
    for (final MapEntry(:key, :value) in (before['games'] as Map<String, dynamic>).entries) {
      final was = value as Map<String, dynamic>;
      final now = (after['games'] as Map<String, dynamic>)[key] as Map<String, dynamic>;
      expect((now['levels'] as Map<String, dynamic>).values, (was['levels'] as Map<String, dynamic>).values);
      expect({...now}..remove('levels'), {...was}..remove('levels'));
    }
  });

  test('state survives a save and load', () {
    final p = PlayerProfile()
      ..bankroll.chips = 640
      ..settings.hideCasino = true;
    p.campaign('pixel_quest')
      ..goals[4] = 7
      ..secrets[4] = 5
      ..endingSeen = true
      ..records['speedrun'] = 91234
      ..data['items'] = ['boomerang'];
    final q = PlayerProfile.fromJson(migrateProfileJson(jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>));
    final c = q.peekCampaign('pixel_quest')!;
    expect((c.goal(4), c.secret(4), c.goal(5), c.endingSeen), (7, 5, 0, true));
    expect(c.records['speedrun'], 91234);
    expect(c.data['items'], ['boomerang']);
    expect(q.bankroll.chips, 640);
    expect(q.settings.hideCasino, isTrue);
  });
}
