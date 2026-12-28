import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_game.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_logic.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_view.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

double passRate(TableMission m, List<DiceSpot> Function(TableStats s) pick) {
  const attempts = 6000;
  final rng = SeededRng(5);
  var met = 0;
  for (var i = 0; i < attempts; i++) {
    final s = TableStats();
    while (!m.finished(s)) {
      s.add(DiceRoll.draw(rng).settle({for (final p in pick(s)) p: 10}));
    }
    if (m.met(s)) met++;
  }
  return met / attempts;
}

void main() {
  test('exact RTP is 90-97% for every spot and bet, with whole-chip payouts', () {
    expect(DiceSpot.all, hasLength(4 + 14 + 6 + 6));
    for (final s in DiceSpot.all) {
      for (final bet in BankrollRules.bets) {
        expect(s.rtp(bet), inInclusiveRange(0.90, 0.97), reason: '${s.label} at $bet');
        if (s.kind == DiceKind.total || s.kind == DiceKind.anyDouble) {
          expect(double.parse(s.pays) * bet % 1, closeTo(0, 1e-9), reason: 'whole chips for ${s.label}');
        }
      }
    }
  });

  test('100,000 simulated rolls agree with the exact RTP of every spot', () {
    const rounds = 100000;
    final rng = SeededRng(99);
    final paid = {for (final s in DiceSpot.all) s: 0};
    for (var i = 0; i < rounds; i++) {
      final r = DiceRoll.draw(rng);
      for (final s in DiceSpot.all) {
        paid[s] = paid[s]! + s.payout(r, 50);
      }
    }
    for (final s in DiceSpot.all) {
      final exact = s.rtp(50);
      final variance = DiceRoll.every.fold<double>(0, (a, r) => a + math.pow(s.payout(r, 50) / 50 - exact, 2)) / 216;
      expect(paid[s]! / (50 * rounds), closeTo(exact, 4.5 * math.sqrt(variance / rounds)), reason: s.label);
    }
  });

  test('triples make Small and Big lose', () {
    for (var f = 1; f <= 6; f++) {
      final r = DiceRoll([f, f, f]);
      expect(DiceSpot.small.payout(r, 50), 0);
      expect(DiceSpot.big.payout(r, 50), 0);
      expect(DiceSpot.anyDouble.payout(r, 50), 0, reason: 'a triple is not a double');
      expect(DiceSpot.anyTriple.payout(r, 10), 340);
      expect(DiceSpot.triples[f - 1].payout(r, 10), 2000);
      expect(DiceSpot.triples[f % 6].payout(r, 10), 0);
      expect(DiceSpot.singles[f - 1].payout(r, 10), 40);
    }
  });

  test('payouts of every other bet type', () {
    const r = DiceRoll([4, 4, 2]);
    expect(DiceSpot.small.payout(r, 10), 19);
    expect(DiceSpot.small.payout(r, 25), 49);
    expect(DiceSpot.small.payout(r, 50), 98);
    expect(DiceSpot.big.payout(r, 10), 0);
    expect(DiceSpot.big.payout(const DiceRoll([5, 4, 2]), 10), 19);
    expect(DiceSpot.anyDouble.payout(r, 10), 22);
    expect(DiceSpot.anyTriple.payout(r, 10), 0);
    expect(DiceSpot.totals[10 - 4].payout(r, 10), 76);
    expect(DiceSpot.totals[9 - 4].payout(r, 10), 0);
    expect(DiceSpot.singles[3].payout(r, 10), 30);
    expect(DiceSpot.singles[1].payout(r, 10), 20);
    expect(DiceSpot.singles[0].payout(r, 10), 0);
  });

  test('a round settles all bets together', () {
    final o = const DiceRoll([4, 4, 2]).settle({DiceSpot.small: 10, DiceSpot.big: 25, DiceSpot.singles[3]: 10});
    expect((o.bet, o.payout), (45, 49));
    expect(o.lines.map((l) => l.net), [9, -25, 20]);
    expect(o.tags, {'win_small', 'win_single', 'win_single_twice'});
  });

  test('each table can be passed but is not certain', () {
    final picks = <List<DiceSpot> Function(TableStats)>[
      (s) => [DiceSpot.small],
      (s) => [DiceSpot.small],
      (s) => [DiceSpot.big],
      (s) => [DiceSpot.totals[6]],
      (s) => [DiceSpot.singles.first],
      (s) => [DiceSpot.small, DiceSpot.big, DiceSpot.anyDouble],
      (s) => [DiceSpot.small],
      (s) => [DiceSpot.anyDouble],
      (s) => [DiceSpot.small],
      (s) => [DiceSpot.totals[6]],
      (s) => [DiceSpot.small, DiceSpot.totals[6]],
      (s) => [DiceSpot.singles.first],
      (s) => [DiceSpot.anyDouble],
      (s) => [DiceSpot.big],
      (s) => [DiceSpot.big, DiceSpot.anyDouble, DiceSpot.totals[7], DiceSpot.singles.first],
    ];
    expect(DiceTables.all, hasLength(15));
    for (var i = 1; i < DiceTables.all.length; i++) {
      final rate = passRate(DiceTables.all[i], picks[i]);
      final sure = i == 6;
      // ignore: avoid_print, records the observed value in the test log
      print('dice_duel table ${i + 1}: $rate');
      expect(rate, sure ? 1 : inInclusiveRange(0.2, 0.96), reason: '${DiceTables.all[i].goal}: $rate');
    }
  });

  for (final reduce in [false, true]) {
    testWidgets('several bets settle in one roll (reduceMotion: $reduce)', (tester) async {
      final c = await pumpGame(tester, const DiceDuelGame(), reduceMotion: reduce);
      await tester.pump(const Duration(milliseconds: 33));
      await tester.tap(find.text('ROLL'));
      await tester.pump(const Duration(milliseconds: 33));
      expect(c.read(progressProvider).bankroll.rounds, 0, reason: 'nothing bet yet');
      await tester.tap(find.bySemanticsLabel('Small, pays 1.9'));
      await tester.tap(find.bySemanticsLabel('Total 10, pays 7.6'));
      await tester.pump(const Duration(milliseconds: 33));
      expect(find.text('Bets 20'), findsOneWidget);
      final want = DiceRoll.draw(SeededRng(1234)).settle({DiceSpot.small: 10, DiceSpot.totals[6]: 10});
      await tester.tap(find.text('ROLL'));
      final d = await closeRound(tester);
      expect((d.outcome.bet, d.outcome.payout), (20, want.payout));
      expect(c.read(progressProvider).bankroll.chips, 980 + want.payout);
      final view = tester.state<DiceDuelViewState>(find.byType(DiceDuelView));
      expect(view.roll!.faces, DiceRoll.draw(SeededRng(1234)).faces);
      expect(view.bets, hasLength(2), reason: 'bets stay for the next roll');
      await tester.tap(find.text('CLEAR'));
      await tester.pump(const Duration(milliseconds: 33));
      expect(view.bets, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('bets can never add up to more than the balance', (tester) async {
    await pumpGame(tester, const DiceDuelGame(), bankroll: BankrollState(chips: 25));
    await tester.pump(const Duration(milliseconds: 33));
    final view = tester.state<DiceDuelViewState>(find.byType(DiceDuelView));
    DiceSpot.singles.forEach(view.tapSpot);
    expect(view.stake, 20);
  });
}
