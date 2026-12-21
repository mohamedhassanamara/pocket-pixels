import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/progress/migration.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// `save_v2.json` was written by the app before the rework.
void main() {
  final now = DateTime(2026, 12, 24, 9);

  Map<String, dynamic> raw({int? chips}) {
    final j = jsonDecode(File('test/fixtures/save_v2.json').readAsStringSync()) as Map<String, dynamic>;
    if (chips != null) (j['bankroll'] as Map<String, dynamic>)['chips'] = chips;
    return j;
  }

  test('the balance is kept exactly and the old refill fields go', () {
    for (final chips in [1, 640, 1000, 7777]) {
      final json = migrateProfileJson(raw(chips: chips), now: now);
      final bank = json['bankroll'] as Map<String, dynamic>;
      expect(bank['chips'], chips);
      expect(bank.keys, isNot(anyOf(contains('daily'), contains('lucky'))));
      final p = PlayerProfile.fromJson(json);
      expect(p.bankroll.bankruptAtMs, 0);
      expect((p.bankroll.net, p.bankroll.rounds, p.bankroll.chipSkin), (-360, 51, 'chip_cherry'));
    }
  });

  test('an empty balance starts its seven days at the migration', () {
    final p = PlayerProfile.fromJson(migrateProfileJson(raw(chips: 0), now: now));
    expect(p.bankroll.chips, 0);
    expect(p.bankroll.bankruptAtMs, now.millisecondsSinceEpoch);
  });

  test('the migrated save is written at once, so the start time is not lost', () async {
    SharedPreferences.setMockInitialValues({SharedPrefsProgressRepository.key: jsonEncode(raw(chips: 0))});
    final prefs = await SharedPreferences.getInstance();
    final first = (await SharedPrefsProgressRepository(prefs).load()).bankroll.bankruptAtMs;
    expect(first, greaterThan(0));
    final stored = jsonDecode(prefs.getString(SharedPrefsProgressRepository.key)!) as Map<String, dynamic>;
    expect(stored['schemaVersion'], PlayerProfile.schemaVersion);
    expect((stored['bankroll'] as Map<String, dynamic>)['bankruptAt'], first);
  });
}
