import 'package:flutter/widgets.dart' show Size, SizedBox, Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/result_dialog.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_logic.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/games/matchday/matchday_logic.dart';
import 'package:pocket_pixels/games/matchday/matchday_view.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

/// Taps that start a round of each game from a resting table.
final starters = <String, Future<void> Function(WidgetTester t)>{
  'pixel_slots': (t) => t.tap(find.text('SPIN')),
  'mega_reels': (t) => t.tap(find.text('SPIN')),
  'lucky_wheel': (t) => t.tap(find.text('SPIN')),
  'plinko_drop': (t) => t.tap(find.text('DROP')),
  'scratch_win': (t) async {
    await t.tap(find.text('BUY CARD'));
    await t.pump(const Duration(milliseconds: 33));
    await t.tap(find.text('REVEAL'));
  },
  'dice_duel': (t) async {
    final v = t.state<DiceDuelViewState>(find.byType(DiceDuelView));
    if (v.bets.isEmpty) {
      [DiceSpot.big, DiceSpot.singles[3], DiceSpot.anyDouble].forEach(v.tapSpot);
      await t.pump(const Duration(milliseconds: 33));
    }
    await t.tap(find.text('ROLL'));
  },
  'matchday': (t) async {
    final v = t.state<MatchdayViewState>(find.byType(MatchdayView));
    if (v.bets.isEmpty) {
      [Pick.result.first, Pick.goals.last, Pick.scores[5]].forEach(v.tapPick);
      await t.pump(const Duration(milliseconds: 33));
    }
    await t.tap(find.text('KICK OFF'));
    await t.pump(const Duration(milliseconds: 33));
    await t.tap(find.text('SKIP TO RESULT'));
  },
  'pixel_derby': (t) async {
    if (find.text('NEXT').evaluate().isNotEmpty) {
      await t.tap(find.text('NEXT'));
      await t.pump(const Duration(milliseconds: 33));
    }
    await t.tap(find.text('SHOW').last);
    await t.tapAt(t.getCenter(find.textContaining('/1').at(1)));
    await t.pump(const Duration(milliseconds: 33));
    await t.tap(find.text('RACE'));
    await t.pump(const Duration(milliseconds: 33));
    await t.tap(find.text('4x'));
  },
};

void main() {
  final games = gamesIn(GameCategory.casino).cast<CasinoGame>();

  for (final g in games) {
    testWidgets('${g.id}: the pop-up matches the bankroll on wins and losses', (tester) async {
      final headlines = <String>{};
      // Fresh tables with different seeds until a win and a loss were seen.
      for (var seed = 1; seed < 40 && !headlines.containsAll({'WIN', 'LOSS'}); seed++) {
        await tester.pumpWidget(const SizedBox());
        final c = await pumpGame(tester, g, reduceMotion: true, casinoSeed: seed * 7919);
        await tester.pump(const Duration(milliseconds: 33));
        for (var round = 0; round < 3; round++) {
          final before = c.read(progressProvider).bankroll.chips;
          await starters[g.id]!(tester);
          final d = await finishRound(tester);
          final after = c.read(progressProvider).bankroll.chips;
          expect(after, before - d.outcome.bet + d.outcome.payout);
          expect(d.balance, after);
          if (d.outcome.lines.isNotEmpty) {
            expect(d.outcome.lines.fold<int>(0, (a, l) => a + l.bet), d.outcome.bet);
            expect(d.outcome.lines.fold<int>(0, (a, l) => a + l.payout), d.outcome.payout);
          }
          expect(find.text(d.headline), findsWidgets);
          expect(find.text(signed(d.outcome.net)), findsWidgets);
          expect(find.text('$after'), findsWidgets);
          expect(d.headline, after > before ? 'WIN' : (after == before ? 'PUSH' : 'LOSS'));
          headlines.add(d.headline);
          await closeRound(tester);
        }
      }
      expect(headlines, containsAll(['WIN', 'LOSS']));
      expect(tester.takeException(), isNull);
    });
  }

  Future<void> pumpDialog(WidgetTester tester, RoundOutcome o, {int balance = 500, double scale = 1}) async {
    tester.view.physicalSize = const Size(320, 568) * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MaterialApp(
        home: CasinoResultDialog(
          outcome: o,
          balance: balance,
          chipSkin: 'chip_classic',
          summary: const Text('what happened'),
          onOdds: () {},
          reduceMotion: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }

  testWidgets('push, partial return and an empty balance are labelled plainly', (tester) async {
    await pumpDialog(tester, const RoundOutcome(bet: 50, payout: 50));
    expect(find.text('PUSH'), findsOneWidget);
    expect(find.text('Bet returned'), findsOneWidget);
    await pumpDialog(tester, const RoundOutcome(bet: 100, payout: 50));
    expect(find.text('LOSS'), findsOneWidget);
    expect(find.text('Returned 50 of 100'), findsOneWidget);
    await pumpDialog(tester, const RoundOutcome(bet: 50, payout: 0), balance: 0);
    expect(find.textContaining('Refill in 7 days'), findsOneWidget);
  });

  testWidgets('several bets get a line each and a total', (tester) async {
    final o = RoundOutcome.of(const [
      BetLine('Small', bet: 10, payout: 20),
      BetLine('Total 9', bet: 25, payout: 0),
      BetLine('Any double', bet: 10, payout: 0),
    ]);
    expect((o.bet, o.payout, o.net), (45, 20, -25));
    for (final scale in [1.0, 2.0]) {
      await pumpDialog(tester, o, scale: scale);
      for (final l in o.lines) {
        expect(find.text(l.label), findsOneWidget);
      }
      expect(find.text('TOTAL BET'), findsOneWidget);
      expect(find.text('-25'), findsWidgets);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('tapping outside closes it without starting a round, PLAY AGAIN repeats the bet', (tester) async {
    final c = await pumpGame(tester, games.first, reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 33));
    await starters[games.first.id]!(tester);
    await finishRound(tester);
    await tester.tapAt(const Offset(4, 300));
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(find.byType(CasinoResultDialog), findsNothing);
    expect(c.read(progressProvider).bankroll.rounds, 1);
    await starters[games.first.id]!(tester);
    await closeRound(tester, button: 'PLAY AGAIN');
    expect(c.read(progressProvider).bankroll.rounds, 3);
    await finishRound(tester);
    await tester.tap(find.text('ODDS & PAYOUTS'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('RTP'), findsWidgets);
  });

  testWidgets('losing the last chips ends in the locked table', (tester) async {
    for (var seed = 1; ; seed++) {
      await tester.pumpWidget(const SizedBox());
      final c = await pumpGame(
        tester,
        games.first,
        reduceMotion: true,
        casinoSeed: seed,
        bankroll: BankrollState(chips: 10),
      );
      await tester.pump(const Duration(milliseconds: 33));
      await starters[games.first.id]!(tester);
      final d = await finishRound(tester);
      if (d.balance > 0) continue;
      expect(find.textContaining('Refill in 7 days'), findsOneWidget);
      await closeRound(tester);
      await tester.pump(const Duration(milliseconds: 33));
      expect(find.text('OUT OF CHIPS'), findsOneWidget);
      expect(c.read(progressProvider).bankroll.bankruptAtMs, greaterThan(0));
      break;
    }
  });

  testWidgets('leaving shows a session summary that adds up', (tester) async {
    final c = await pumpGame(tester, games.first, reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 33));
    var bet = 0;
    var won = 0;
    for (var i = 0; i < 3; i++) {
      await starters[games.first.id]!(tester);
      final d = await closeRound(tester);
      bet += d.outcome.bet;
      won += d.outcome.payout;
    }
    final visit = c.read(bankrollServiceProvider).endVisit()!;
    expect((visit.rounds, visit.bet, visit.won, visit.net), (3, bet, won, won - bet));
    expect(visit.time, greaterThan(Duration.zero));
    expect(c.read(bankrollServiceProvider).endVisit(), isNull, reason: 'shown once');
  });

  testWidgets('the summary appears when quitting from the pause menu', (tester) async {
    await pumpGame(tester, games.first, reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 33));
    await starters[games.first.id]!(tester);
    await closeRound(tester);
    await tester.tap(find.bySemanticsLabel('Pause'));
    await tester.pump(const Duration(milliseconds: 33));
    await tester.tap(find.text('QUIT'));
    await tester.pump(const Duration(milliseconds: 33));
    expect(find.text('SESSION SUMMARY'), findsOneWidget);
    for (final row in ['ROUNDS', 'TOTAL BET', 'TOTAL WON', 'NET', 'TIME']) {
      expect(find.text(row), findsOneWidget);
    }
  });
}
