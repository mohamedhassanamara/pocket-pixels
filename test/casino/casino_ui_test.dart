import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/casino_rewards.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/achievements.dart';
import 'package:pocket_pixels/meta/daily_mix.dart';
import 'package:pocket_pixels/meta/missions.dart';
import 'package:pocket_pixels/progress/apply_special.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';
import '../helpers/test_app.dart';

void main() {
  final games = gamesIn(GameCategory.casino).cast<CasinoGame>();

  test('every casino game lists fair odds and six tables', () {
    for (final g in games) {
      expect(g.tables, hasLength(6), reason: g.id);
      expect(g.odds.sections, isNotEmpty, reason: g.id);
      for (final s in g.odds.sections) {
        expect(s.rtp, inInclusiveRange(0.90, 0.97), reason: '${g.id} ${s.title}');
        expect(s.rows, isNotEmpty);
      }
      expect(CasinoRewards.rewardFor(g.id, 2), isNotNull, reason: g.id);
      expect(CasinoRewards.rewardFor(g.id, 5), isNotNull, reason: g.id);
    }
  });

  test('a finished table gives flat XP and never coins, gold, streak or missions', () {
    final now = DateTime(2026, 5, 4);
    AchievementContext ctx() => AchievementContext(
      categories: {for (final g in gameRegistry) g.id: g.category},
      levelCounts: {for (final g in gameRegistry) g.id: g.levelCount},
      today: now,
    );
    final xps = <int>{};
    for (final net in [-900, 0, 5000]) {
      final p = PlayerProfile();
      final r = applyCasinoResult(
        p,
        gameId: 'pixel_slots',
        table: 0,
        result: LevelResult(
          completed: true,
          stars: 3,
          score: 0,
          time: const Duration(minutes: 1),
          stats: {'rounds': 10, 'net': net},
        ),
        context: ctx(),
      );
      xps.add(r.xp);
      expect((r.coins, r.gold, r.heroXp), (0, 0, 0));
      expect((p.coins, p.hero.gold, p.streak.current), (0, 0, 0));
      expect(p.achievements, isEmpty, reason: 'casino never counts toward general awards');
    }
    expect(xps, {casinoTableXp});
  });

  test('daily mix and missions never involve the casino', () {
    final casinoIds = games.map((g) => g.id).toSet();
    for (var d = 0; d < 400; d++) {
      final key = 20260101 + d;
      expect(dailyMixFor(key, gameRegistry).toSet().intersection(casinoIds), isEmpty);
    }
    for (final t in Missions.pool) {
      expect(t.category, isNot(GameCategory.casino));
      expect(casinoIds, isNot(contains(t.gameId)));
    }
  });

  testWidgets('hiding the casino removes it and every chip reference', (tester) async {
    final p = PlayerProfile()..settings.hideCasino = true;
    for (final route in ['/', '/stats', '/achievements', '/shop', '/category/casino', '/game/pixel_slots']) {
      await pumpApp(tester, location: route, profile: p, size: const Size(420, 6000));
      await tester.pump(const Duration(milliseconds: 500));
      for (final word in [RegExp('casino', caseSensitive: false), RegExp(r'\bchips?\b', caseSensitive: false)]) {
        expect(find.textContaining(word), findsNothing, reason: '$route shows $word');
      }
      expect(find.textContaining(RegExp('Pixel Slots|Derby', caseSensitive: false)), findsNothing, reason: route);
    }
  });

  testWidgets('the hub offers no refill while there are chips', (tester) async {
    for (final chips in [1000, 420, 3]) {
      await pumpApp(
        tester,
        location: '/category/casino',
        profile: PlayerProfile(bankroll: BankrollState(chips: chips)),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('$chips CHIPS'), findsOneWidget);
      expect(find.textContaining(RegExp('refill', caseSensitive: false)), findsNothing);
    }
  });

  testWidgets('an empty balance locks every casino game with a countdown', (tester) async {
    final hitZero = DateTime.now().subtract(const Duration(hours: 10));
    for (final route in [
      '/category/casino',
      for (final g in games) ...['/game/${g.id}', '/play/${g.id}/0'],
    ]) {
      final p = PlayerProfile(bankroll: BankrollState(chips: 0, bankruptAtMs: hitZero.millisecondsSinceEpoch));
      await pumpApp(tester, location: route, profile: p);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('Out of chips — refill in 6d 1'), findsOneWidget, reason: route);
      expect(find.text(games.first.title.toUpperCase()), findsNothing);
    }
    await tester.tap(find.text('OTHER GAMES'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('CALM'), findsOneWidget);
  });

  testWidgets('too few chips: normal tables say so, low-stakes ones still play', (tester) async {
    for (final g in games) {
      final c = await pumpGame(tester, g, bankroll: BankrollState(chips: 7));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('NOT ENOUGH CHIPS FOR THIS TABLE'), g.lowStakes ? findsNothing : findsOneWidget, reason: g.id);
      expect(
        find.byWidgetPredicate((w) => w is BetChip && w.value == 1),
        g.lowStakes ? findsOneWidget : findsNothing,
        reason: g.id,
      );
      expect(c.read(progressProvider).bankroll.chips, 7);
    }
  });
}
