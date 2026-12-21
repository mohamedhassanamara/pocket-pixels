import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/meta/achievements.dart';
import 'package:pocket_pixels/meta/missions.dart';
import 'package:pocket_pixels/meta/streak.dart';
import 'package:pocket_pixels/progress/apply_result.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/xp.dart';

final _ctx = AchievementContext(
  categories: const {'pixel_pairs': GameCategory.memory, 'bubble_pop': GameCategory.calm},
  levelCounts: const {'pixel_pairs': 30, 'bubble_pop': 30},
  today: DateTime(2026, 12, 20),
);

LevelResult _win(int stars, {Map<String, num> stats = const {}}) =>
    LevelResult(completed: true, stars: stars, score: stars * 100, time: const Duration(seconds: 30), stats: stats);

void main() {
  group('streaks', () {
    test('consecutive days grow the streak', () {
      final s = StreakState();
      StreakLogic.registerPlay(s, DateTime(2026, 12, 14));
      StreakLogic.registerPlay(s, DateTime(2026, 12, 14, 20));
      StreakLogic.registerPlay(s, DateTime(2026, 12, 15));
      expect(s.current, 2);
      expect(s.best, 2);
    });

    test('one missed day is forgiven by a freeze once per week', () {
      final s = StreakState();
      StreakLogic.registerPlay(s, DateTime(2026, 12, 14)); // Mon
      final used = StreakLogic.registerPlay(s, DateTime(2026, 12, 16)); // Wed
      expect(used, isTrue);
      expect(s.current, 2);
      // Second gap in the same ISO week resets.
      final again = StreakLogic.registerPlay(s, DateTime(2026, 12, 18)); // Fri
      expect(again, isFalse);
      expect(s.current, 1);
      // Next week the freeze is available again.
      StreakLogic.registerPlay(s, DateTime(2026, 12, 19)); // Sat -> 2
      final nextWeek = StreakLogic.registerPlay(s, DateTime(2026, 12, 21)); // Mon, gap 2
      expect(nextWeek, isTrue);
      expect(s.current, 3);
      expect(s.best, 3);
    });

    test('two missed days reset the streak', () {
      final s = StreakState();
      StreakLogic.registerPlay(s, DateTime(2026, 12));
      StreakLogic.registerPlay(s, DateTime(2026, 12, 2));
      StreakLogic.registerPlay(s, DateTime(2026, 12, 5));
      expect(s.current, 1);
      expect(s.best, 2);
    });

    test('displayed streak lapses after a long gap', () {
      final s = StreakState();
      StreakLogic.registerPlay(s, DateTime(2026, 12));
      expect(StreakLogic.displayed(s, DateTime(2026, 12, 2)), 1);
      expect(StreakLogic.displayed(s, DateTime(2026, 12, 3)), 1); // freeze would cover
      expect(StreakLogic.displayed(s, DateTime(2026, 12, 4)), 0);
    });

    test('iso week keys', () {
      expect(isoWeekKey(DateTime(2026, 12, 14)), isoWeekKey(DateTime(2026, 12, 20)));
      expect(isoWeekKey(DateTime(2026, 12, 20)), isNot(isoWeekKey(DateTime(2026, 12, 21))));
      expect(isoWeekKey(DateTime(2021)), 202053);
    });
  });

  group('daily missions', () {
    test('descriptions use the singular for one', () {
      expect(Missions.template('g_hunt')!.describe(1), 'Play 1 round of Number Hunt');
      expect(Missions.template('g_flip')!.describe(1), 'Solve 1 Light Flip puzzle');
      expect(Missions.template('perfect')!.describe(1), 'Get 3 stars on 1 level');
      expect(Missions.template('g_hunt')!.describe(2), 'Play 2 rounds of Number Hunt');
    });

    test('same date gives same missions', () {
      final a = Missions.forDate(20261220);
      final b = Missions.forDate(20261220);
      expect(a.map((m) => '${m.templateId}:${m.target}'), b.map((m) => '${m.templateId}:${m.target}'));
      expect(a, hasLength(3));
    });

    test('missions vary across dates and never repeat a kind', () {
      final seen = <String>{};
      for (var d = 1; d <= 28; d++) {
        final ms = Missions.forDate(20260200 + d);
        final kinds = ms.map((m) => Missions.template(m.templateId)!.kind).toSet();
        expect(kinds, hasLength(3));
        seen.addAll(ms.map((m) => m.templateId));
      }
      expect(seen.length, greaterThan(6));
    });

    test('progress filters by category and game', () {
      final ms = [
        MissionProgress(templateId: 'stars_memory', target: 4),
        MissionProgress(templateId: 'g_bubble', target: 1),
      ];
      final done1 = Missions.apply(
        ms,
        MissionEvent(gameId: 'pixel_pairs', category: GameCategory.memory, result: _win(3)),
      );
      expect(done1, isEmpty);
      expect(ms[0].progress, 3);
      expect(ms[1].progress, 0);
      final done2 = Missions.apply(
        ms,
        MissionEvent(gameId: 'bubble_pop', category: GameCategory.calm, result: _win(2)),
      );
      expect(done2.single.templateId, 'g_bubble');
    });
  });

  group('applyResult', () {
    test('first clear grants XP, coins, unlock and achievement', () {
      final p = PlayerProfile();
      final r = applyResult(
        p,
        gameId: 'pixel_pairs',
        category: GameCategory.memory,
        levelIndex: 0,
        result: _win(2),
        now: DateTime(2026, 12, 20),
        context: _ctx,
      );
      expect(r.firstClear, isTrue);
      expect(r.newStars, 2);
      expect(r.xp, 2 * Xp.perNewStar + Xp.firstClear);
      expect(p.game('pixel_pairs').isUnlocked(1), isTrue);
      expect(p.achievements, contains('first_clear'));
      expect(p.streak.current, 1);
    });

    test('replays only pay for new stars', () {
      final p = PlayerProfile();
      void play(int stars) => applyResult(
        p,
        gameId: 'pixel_pairs',
        category: GameCategory.memory,
        levelIndex: 0,
        result: _win(stars),
        now: DateTime(2026, 12, 20),
        context: _ctx,
      );
      play(2);
      final xpAfterFirst = p.xp;
      play(1);
      expect(p.game('pixel_pairs').level(0).stars, 2);
      expect(p.xp - xpAfterFirst, Xp.replayClear);
    });

    test('failed run earns nothing but counts plays', () {
      final p = PlayerProfile();
      final r = applyResult(
        p,
        gameId: 'pixel_pairs',
        category: GameCategory.memory,
        levelIndex: 0,
        result: const LevelResult(completed: false, stars: 0, score: 0, time: Duration(seconds: 5)),
        now: DateTime(2026, 12, 20),
        context: _ctx,
      );
      expect(r.xp, 0);
      expect(p.game('pixel_pairs').level(0).plays, 1);
      expect(p.game('pixel_pairs').isUnlocked(1), isFalse);
    });

    test('stats aggregate into counters', () {
      final p = PlayerProfile();
      applyResult(
        p,
        gameId: 'bubble_pop',
        category: GameCategory.calm,
        levelIndex: -1,
        result: _win(3, stats: {'popped': 120}),
        now: DateTime(2026, 12, 20),
        context: _ctx,
      );
      expect(p.counter('bubblesPopped'), 120);
      expect(p.achievements, contains('bubbles_100'));
      expect(p.game('bubble_pop').endlessBest, 300);
    });
  });
}
