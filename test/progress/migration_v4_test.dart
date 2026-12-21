import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/progress/migration.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

import '../helpers/test_app.dart';

/// `save_v2.json` holds a hero with 340 gold, nine story scenes with 19 stars
/// and 14 stars in two of the old Adventure games.
void main() {
  final now = DateTime(2026, 12, 24, 9);

  Map<String, dynamic> raw([void Function(Map<String, dynamic> j)? change]) {
    final j = jsonDecode(File('test/fixtures/save_v2.json').readAsStringSync()) as Map<String, dynamic>;
    change?.call(j);
    return j;
  }

  PlayerProfile load(Map<String, dynamic> j) => PlayerProfile.fromJson(migrateProfileJson(j, now: now));

  test('the old Adventure goes and pays its coins once', () {
    final json = migrateProfileJson(raw(), now: now);
    expect(json.keys, isNot(anyOf(contains('hero'), contains('story'))));
    final p = PlayerProfile.fromJson(json);
    expect(p.adventureGift, 340 ~/ 2 + (19 + 14) * 5);
    expect(p.coins, 263 + p.adventureGift);
    for (final id in retiredAdventureGames) {
      expect(p.peekGame(id), isNull);
    }
    expect(p.counters.keys, isNot(contains('bossesDefeated')));
    final again = load(jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>);
    expect(again.coins, p.coins, reason: 'never paid twice');
  });

  test('everything else stays, earned old awards included', () {
    final p = load(raw());
    expect((p.xp, p.streak.current, p.streak.best, p.theme), (1840, 4, 9, 'dusk'));
    expect(p.peekGame('pixel_pairs')!.totalStars, 24);
    expect(p.peekGame('pixel_slots')!.totalStars, 7);
    expect(p.achievements, containsAll(['chapter_1', 'hero_5', 'shopper']));
    expect(p.counter('bubblesPopped'), 212);
    expect(p.missions.single.templateId, 'g_hunt');
    expect(p.bankroll.chips, 640);
  });

  test('the gift has a floor and a ceiling, and skips players without Adventure', () {
    Map<String, dynamic> hero(Map<String, dynamic> j) => j['hero'] as Map<String, dynamic>;
    void clear(Map<String, dynamic> j) {
      (j['games'] as Map<String, dynamic>)
        ..remove('dungeon_dash')
        ..remove('boss_duel');
      (j['story'] as Map<String, dynamic>)['nodes'] = <String, dynamic>{};
      hero(j)['gold'] = 0;
    }

    expect(load(raw(clear)).adventureGift, 25, reason: 'had chosen a hero');
    expect(
      load(
        raw((j) {
          clear(j);
          hero(j)['chosen'] = false;
        }),
      ).adventureGift,
      0,
    );
    expect(load(raw((j) => hero(j)['gold'] = 99999)).adventureGift, 1500);
  });

  test('a mission for a removed game is dropped', () {
    final p = load(
      raw(
        (j) => j['missions'] = [
          {'id': 'g_boss', 'target': 1},
          {'id': 'g_pipe', 'target': 1},
        ],
      ),
    );
    expect(p.missions.map((m) => m.templateId), ['g_pipe']);
  });

  testWidgets('home shows the notice until it is closed', (tester) async {
    await pumpApp(tester, profile: load(raw()));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ADVENTURE HAS BEEN REBUILT!'), findsOneWidget);
    expect(find.textContaining('335 coins'), findsOneWidget);
    await tester.tap(find.text('THANKS!'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ADVENTURE HAS BEEN REBUILT!'), findsNothing);
  });
}
