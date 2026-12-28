import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/runs.dart';
import 'package:pocket_pixels/meta/shop.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/progress/progress_repository.dart';
import 'package:pocket_pixels/screens/run_screen.dart';

import '../helpers/test_app.dart';

/// A level with three buttons instead of a game.
class _ButtonGame extends MiniGame {
  const _ButtonGame();

  @override
  String get id => 'tidy_up';
  @override
  String get title => 'Buttons';
  @override
  String get tagline => 'Test';
  @override
  String get howToPlay => 'One\nTwo';
  @override
  GameCategory get category => GameCategory.play;
  @override
  Sprite get iconSprite => Sprites.star;

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) => Row(
    children: [
      for (final stars in [0, 1, 3])
        GestureDetector(
          key: ValueKey('stars $stars'),
          onTap: () =>
              onFinish(LevelResult(completed: stars > 0, stars: stars, score: 100, time: const Duration(seconds: 5))),
          child: const SizedBox(width: 40, height: 40, child: ColoredBox(color: Color(0xFF00FF00))),
        ),
    ],
  );
}

LevelResult _result(int stars, {int score = 50}) =>
    LevelResult(completed: stars > 0, stars: stars, score: score, time: const Duration(seconds: 20));

void main() {
  final games = dailyGames(gameRegistry);

  group('Daily Challenge', () {
    test('every level game has one, Casino and campaigns have none here', () {
      expect(games.map((g) => g.id), gameRegistry.where((g) => g.hasWorlds).map((g) => g.id));
      expect(games.any((g) => g.category == GameCategory.casino), isFalse);
    });

    test('is the same all day, changes by day and game, and has one twist', () {
      final seeds = <int>{};
      for (final g in games) {
        for (final day in [20261222, 20261223, 20270101]) {
          final a = LevelConfig.daily(g, day);
          final b = LevelConfig.daily(g, day);
          expect((a.seed, a.difficulty, a.modifiers.join()), (b.seed, b.difficulty, b.modifiers.join()));
          expect(a.modifiers, hasLength(1), reason: g.id);
          expect(a.difficulty, inInclusiveRange(0.3, 0.65));
          seeds.add(a.seed);
        }
      }
      expect(seeds, hasLength(games.length * 3));
      // Pinned: a change here would swap the challenge under the players.
      expect(LevelConfig.daily(gameById('pixel_pairs')!, 20261222).seed, _pinnedDaily);
    });

    test('keeps the best score and stars of the day and pays the award once', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final ctrl = c.read(progressProvider.notifier);
      final g = gameById('pixel_pairs')!;
      final today = dateKey(DateTime.now());
      final config = LevelConfig.daily(g, today);
      ctrl
        ..recordResult(g, config, _result(2, score: 70))
        ..recordResult(g, config, _result(1, score: 90));
      final r = c.read(progressProvider).game(g.id).record(LevelMode.daily, today)!;
      expect((r.stars, r.bestScore, r.plays), (2, 90, 2));
      expect(c.read(progressProvider).counter('dailiesDone'), 1);
      expect(c.read(progressProvider).achievements, contains('daily_1'));
      expect(c.read(progressProvider).game(g.id).totals.total, 0, reason: 'dailies do not count for the rank');
    });
  });

  group('Weekly Gauntlet', () {
    test('is fixed by the ISO week: five different games of one category', () {
      final categories = <GameCategory>{};
      final lineups = <String>{};
      for (var w = 1; w <= 52; w++) {
        final a = GauntletPlan.forWeek(202600 + w, gameRegistry);
        final b = GauntletPlan.forWeek(202600 + w, gameRegistry);
        final ids = [for (final g in a.games) g.id];
        expect(ids, [for (final g in b.games) g.id]);
        expect(ids.toSet(), hasLength(GauntletPlan.rounds));
        expect(a.games.every((g) => g.category == a.category && g.hasWorlds), isTrue);
        categories.add(a.category);
        lineups.add(ids.join());
      }
      expect(categories, hasLength(4));
      expect(lineups.length, greaterThan(45));
      expect(isoWeekKey(DateTime(2026, 12, 28)), 202653);
      expect(isoWeekKey(DateTime(2027)), 202653, reason: 'the week goes on over New Year');
      expect([for (final g in GauntletPlan.forWeek(202652, gameRegistry).games) g.id].join(','), _pinnedGauntlet);
    });

    test('rounds get harder and stars weigh more than score', () {
      final g = games.first;
      final d = [for (var r = 0; r < GauntletPlan.rounds; r++) LevelConfig.gauntlet(g, 202652, r).difficulty];
      expect(d, [...d]..sort());
      expect(GauntletPlan.points(_result(3, score: 99999)), GauntletPlan.maxPoints);
      expect(GauntletPlan.points(_result(2, score: 99999)), lessThan(GauntletPlan.points(_result(3, score: 0))));
      expect(GauntletPlan.points(_result(0, score: 500)), 0);
    });

    test('keeps the best run of each week, also in the save', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final ctrl = c.read(progressProvider.notifier);
      expect(ctrl.recordGauntlet(202651, 3000, 9), isTrue);
      expect(ctrl.recordGauntlet(202651, 2000, 12), isFalse);
      expect(ctrl.recordGauntlet(202652, 2500, 8), isTrue);
      final json = jsonDecode(jsonEncode(c.read(progressProvider).toJson())) as Map<String, dynamic>;
      final p = PlayerProfile.fromJson(json);
      expect(p.gauntlets.map((k, v) => MapEntry(k, (v.points, v.stars, v.runs))), {
        202651: (3000, 9, 2),
        202652: (2500, 8, 1),
      });
    });
  });

  group('Endless', () {
    test('weak rounds cost hearts and three end the run', () {
      final run = EndlessRun(1)
        ..finishRound(_result(3))
        ..finishRound(_result(1))
        ..finishRound(_result(0));
      expect((run.hearts, run.cleared, run.round, run.over), (1, 2, 3, false));
      run.finishRound(_result(1));
      expect((run.hearts, run.cleared, run.round, run.over), (0, 3, 3, true));
      run.finishRound(_result(3));
      expect(run.cleared, 3, reason: 'a finished run stays as it is');
    });

    testWidgets('plays round after round and keeps the best run', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final profile = PlayerProfile()..game('tidy_up').tutorialSeen = true;
      final container = ProviderContainer(
        overrides: [
          audioServiceProvider.overrideWithValue(SilentAudioService()),
          progressRepositoryProvider.overrideWithValue(InMemoryProgressRepository()),
          initialProfileProvider.overrideWithValue(profile),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EndlessRunScreen(game: _ButtonGame(), seed: 5)),
        ),
      );
      Future<void> play(int stars, String button) async {
        await tester.tap(find.byKey(ValueKey('stars $stars')));
        await tester.pump(const Duration(seconds: 2));
        await tester.tap(find.text(button));
        await tester.pump(const Duration(seconds: 1));
      }

      int? best() => container.read(progressProvider).game('tidy_up').record(LevelMode.endless, 0)?.bestScore;
      expect(find.text('ROUND 1'), findsOneWidget);
      await play(3, 'NEXT ROUND');
      expect(find.text('ROUND 2'), findsOneWidget);
      expect(best(), 1);
      await play(1, 'NEXT ROUND');
      await play(0, 'NEXT ROUND');
      await tester.tap(find.byKey(const ValueKey('stars 0')));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('RUN OVER: 2 CLEARED'), findsOneWidget);
      await tester.tap(find.text('NEW RUN'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('ROUND 1'), findsOneWidget);
      await play(3, 'NEXT ROUND');
      expect(best(), 2, reason: 'a shorter run does not replace the best');
    });

    testWidgets('its button waits for the Gate of World 3', (tester) async {
      for (final (cleared, open) in [(59, false), (60, true)]) {
        final p = PlayerProfile();
        for (var i = 0; i < cleared; i++) {
          p.game('tidy_up').levels[i] = LevelRecord(stars: 2);
        }
        await pumpApp(tester, location: '/game/tidy_up', profile: p);
        await tester.pump(const Duration(milliseconds: 400));
        final button = tester.widget<PixelButton>(
          find.ancestor(of: find.textContaining('ENDLESS'), matching: find.byType(PixelButton)),
        );
        expect(button.onPressed != null, open);
      }
    });
  });

  test('the first rank in a game gives its badge, higher ones do not give more', () {
    final g = gameById('tidy_up')!;
    final profile = PlayerProfile();
    for (var i = 0; i < 33; i++) {
      profile.game(g.id).levels[i] = LevelRecord(stars: 3);
    }
    final c = ProviderContainer(overrides: [initialProfileProvider.overrideWithValue(profile)]);
    addTearDown(c.dispose);
    final ctrl = c.read(progressProvider.notifier);
    final id = Shop.badgeId(g.id);
    ctrl.equip(id);
    expect(c.read(progressProvider).badge, isEmpty, reason: 'not earned yet');
    final reward = ctrl.recordResult(g, LevelConfig.world(g, 33), _result(3));
    expect(reward.rank, Mastery.bronze);
    expect(reward.unlocks, ['Tidy Up badge']);
    expect(ctrl.recordResult(g, LevelConfig.world(g, 34), _result(3)).rank, isNull);
    ctrl.equip(id);
    expect(c.read(progressProvider).badge, id);
    expect(PlayerProfile.fromJson(c.read(progressProvider).toJson()).badge, id);
    ctrl.equip(id);
    expect(c.read(progressProvider).badge, isEmpty);
  });

  testWidgets('the Daily tab lists every game and ticks the finished ones', (tester) async {
    final p = PlayerProfile();
    p.game('tidy_up').mode(LevelMode.daily)[dateKey(DateTime.now())] = LevelRecord(stars: 2, bestScore: 640);
    await pumpApp(tester, profile: p);
    await tester.tap(find.text('DAILY'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('1/${games.length}'), findsOneWidget);
    for (final g in games) {
      await tester.scrollUntilVisible(find.text(g.title.toUpperCase()), 200, scrollable: find.byType(Scrollable).first);
    }
    expect(find.text('WEEKLY GAUNTLET', skipOffstage: false), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

const _pinnedDaily = 1777688971;
const _pinnedGauntlet = 'number_hunt,steady_path,signal_watch,color_clash,quick_count';
