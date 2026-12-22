import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/games/adventure/epilogue.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_page.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';
import 'package:pocket_pixels/meta/achievements.dart';
import 'package:pocket_pixels/meta/daily_mix.dart';
import 'package:pocket_pixels/meta/missions.dart';
import 'package:pocket_pixels/meta/shop.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/adventure_screen.dart';
import 'package:pocket_pixels/screens/trophy_hall_screen.dart';

import '../helpers/game_harness.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

final _context = AchievementContext(
  categories: {for (final g in gameRegistry) g.id: g.category},
  levelCounts: {for (final g in gameRegistry) g.id: g.levelCount},
  today: DateTime(2026, 12, 20),
);

Set<String> _awards(PlayerProfile p) => {for (final a in Achievements.check(p, _context)) a.id};

void main() {
  group('awards', () {
    test('ids and titles are unique, also with the retired ones', () {
      final all = [...Achievements.all, ...Achievements.retired];
      expect({for (final a in all) a.id}, hasLength(all.length));
      expect({for (final a in Achievements.all) a.title}, hasLength(Achievements.all.length));
      expect(Achievements.all.where((a) => a.id.startsWith('adv_') || a.id.startsWith('end_')), hasLength(25));
    });

    test('a new profile has none, one finished campaign has the first ones', () {
      expect(_awards(PlayerProfile()), isEmpty);
      final p = PlayerProfile();
      finishCampaigns(p, campaigns.take(1));
      final got = _awards(p);
      expect(
        got,
        containsAll(['end_pixel_quest', 'adv_boss_1', 'adv_full', 'adv_world', 'adv_stages_30', 'adv_post_1']),
      );
      expect(got.intersection({'end_tiny_saga', 'adv_all', 'adv_boss_12', 'adv_epilogue'}), isEmpty);
    });

    test('every Adventure award can be earned', () {
      final p = PlayerProfile();
      finishCampaigns(p, campaigns);
      p.owned.add(Shop.goldenCartridge);
      final got = _awards(p);
      for (final a in Achievements.all.where((a) => a.id.startsWith('adv_') || a.id.startsWith('end_'))) {
        expect(got, contains(a.id));
      }
    });

    test('the second season games have an award each', () {
      final p = PlayerProfile();
      for (final id in ['gem_swap', 'dice_duel']) {
        for (var i = 0; i < 30; i++) {
          p.game(id).levels[i] = LevelRecord(stars: 1);
        }
      }
      expect(_awards(p), containsAll(['all_gem_swap', 'dice_all']));
    });
  });

  group('daily mix', () {
    test('never holds a casino game and reaches every campaign', () {
      final seen = <String>{};
      for (var d = 1; d <= 400; d++) {
        final mix = dailyMixFor(20260000 + d, gameRegistry);
        expect(mix, hasLength(3));
        expect(mix.any((id) => gameById(id)!.category == GameCategory.casino), isFalse);
        seen.addAll(mix);
      }
      expect(seen, containsAll([for (final g in campaigns) g.id]));
    });

    test('takes any stage that is open, others their next level', () {
      final p = PlayerProfile();
      final saga = campaigns.last;
      expect(dailyMixLevel(saga, p, 20261220), 0);
      for (var i = 0; i < 9; i++) {
        p.game(saga.id).levels[i] = LevelRecord(stars: 1);
        p.game('gem_swap').levels[i] = LevelRecord(stars: 1);
      }
      final days = {for (var d = 1; d < 200; d++) dailyMixLevel(saga, p, 20260000 + d)};
      expect(days, {for (var i = 0; i <= 9; i++) i});
      expect(dailyMixLevel(gameById('gem_swap')!, p, 20261220), 9);
    });
  });

  test('missions only name real games, never a casino one', () {
    for (final m in Missions.pool) {
      expect(m.category, isNot(GameCategory.casino));
      if (m.gameId != null) {
        expect(gameById(m.gameId!)?.category, isNot(anyOf(isNull, GameCategory.casino)), reason: m.id);
      }
    }
    expect({for (final m in Missions.pool) m.id}, hasLength(Missions.pool.length));
  });

  group('trophy hall', () {
    testWidgets('shows shadows until a boss is beaten', (t) async {
      final p = PlayerProfile();
      p.campaign('pixel_quest').goals[4] = Goal.clear;
      await pumpApp(t, location: '/trophies', profile: p, size: const Size(420, 5200));
      expect(find.byType(CartridgeArt), findsNWidgets(8));
      expect(find.byType(BossPortrait), findsNWidgets(48));
      expect(find.text('???'), findsNWidgets(47));
      expect(find.text(campaigns.first.spec.worlds.first.boss.name), findsOneWidget);
      expect(find.text('1/48'), findsOneWidget);
      expect(find.text('KNOCK, KNOCK!'), findsNothing);
      await t.tap(find.text('BEST TIMES').first);
      await t.pump();
      expect(find.text('ALL STAGES'), findsOneWidget);
    });

    testWidgets('after all eight the heroes meet and the shelf turns golden', (t) async {
      final p = PlayerProfile();
      finishCampaigns(p, campaigns);
      final c = await pumpApp(t, location: '/trophies', profile: p);
      await t.tap(find.text('KNOCK, KNOCK!'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(find.byType(ScenePlayer), findsOneWidget);
      await t.tap(find.text('SKIP'));
      await t.pump(const Duration(milliseconds: 50));
      await t.pump(const Duration(milliseconds: 50));
      final now = c.read(progressProvider);
      expect(now.cartridge, Shop.goldenCartridge);
      expect(now.achievements, contains('adv_epilogue'));
      expect(find.text('THE EIGHT MEET'), findsOneWidget);
      // The old look can be chosen again, and it is saved.
      c.read(progressProvider.notifier).equip('cartridge_grey');
      expect(PlayerProfile.fromJson(c.read(progressProvider).toJson()).cartridge, 'cartridge_grey');
      // Seeing it again does not take the choice away.
      c.read(progressProvider.notifier).finishEpilogue();
      expect(c.read(progressProvider).cartridge, 'cartridge_grey');
    });

    test('the epilogue has all eight heroes and lines that fit', () {
      final scenes = epilogue();
      expect(scenes.last.art.pieces.where((a) => campaigns.any((g) => identical(g.spec.hero, a.sprite))), hasLength(8));
      for (final l in [for (final s in scenes) ...s.lines]) {
        expect(l.text.length, lessThanOrEqualTo(Line.maxLength), reason: l.text);
      }
    });
  });

  testWidgets('time spent reading the story is not on the clock', (t) async {
    await pumpGame(t, campaigns.first);
    final scope = GameScope.of(t.element(find.byType(ScenePlayer)));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
    expect(scope.elapsed.inMilliseconds, greaterThan(650));
    await t.tap(find.text('SKIP'));
    await t.pump();
    expect(find.byType(StageView), findsOneWidget);
    expect(scope.elapsed.inMilliseconds, lessThan(600));
  });
}
