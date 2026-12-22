import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/lucky_wheel/lucky_wheel_game.dart';
import 'package:pocket_pixels/games/lucky_wheel/lucky_wheel_logic.dart';
import 'package:pocket_pixels/games/lucky_wheel/lucky_wheel_view.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

/// Share of simulated attempts at [mission] that reach the goal.
double passRate(TableMission mission, WheelBet Function(TableStats s) pick, {int attempts = 20000}) {
  final rng = SeededRng(77);
  var met = 0;
  for (var i = 0; i < attempts; i++) {
    final s = TableStats();
    while (!mission.finished(s)) {
      s.add(WheelStop.draw(rng).outcome(pick(s), 10));
    }
    if (mission.met(s)) met++;
  }
  return met / attempts;
}

void main() {
  test('exact RTP is 90-97% for every bet and stake, with whole-chip payouts', () {
    for (final b in WheelBet.all) {
      for (final bet in BankrollRules.bets) {
        expect(b.rtp(bet), inInclusiveRange(0.90, 0.97), reason: '${b.tag} at $bet');
        expect(b.rtp(bet), closeTo(b.chance * b.paysFifths / 5, 1e-12));
        expect(bet * b.paysFifths % 5, 0);
      }
    }
  });

  test('250,000 spins per bet agree with the exact RTP', () {
    const rounds = 250000;
    for (final b in WheelBet.all) {
      final rng = SeededRng(2024);
      var paid = 0;
      for (var i = 0; i < rounds; i++) {
        paid += WheelStop.draw(rng).outcome(b, 10).payout;
      }
      final pays = b.paysFifths / 5;
      final sd = pays * math.sqrt(b.chance * (1 - b.chance) / rounds);
      final got = paid / (rounds * 10);
      // ignore: avoid_print, records the observed value in the test log
      print('lucky_wheel ${b.color?.name ?? 'x${b.multiplier}'}: exact ${b.rtp(10)}, simulated $got');
      expect(got, closeTo(b.rtp(10), 4 * sd));
    }
  });

  test('segments and spots inside them are drawn evenly', () {
    final rng = SeededRng(5);
    final counts = List.filled(Wheel.segments, 0);
    var within = 0.0;
    for (var i = 0; i < 100000; i++) {
      final s = WheelStop.draw(rng);
      counts[s.segment]++;
      within += s.within;
      expect(s.position.floor(), s.segment);
    }
    for (final c in counts) {
      expect(c, closeTo(4000, 280));
    }
    expect(within / 100000, closeTo(0.5, 0.005));
  });

  test('the spin only slows down and ends on the drawn spot', () {
    final rng = SeededRng(9);
    var from = 0.5;
    for (var i = 0; i < 500; i++) {
      final stop = WheelStop.draw(rng);
      final spin = WheelSpin(from: from, to: stop);
      expect(spin.duration, inInclusiveRange(3, 4.5));
      // The physics itself, not only the final snap, arrives at the stop.
      final last = (from - spin.travelled(spin.duration - 1e-7)) % Wheel.segments;
      expect(last, closeTo(stop.position, 1e-3));
      expect(spin.positionAt(spin.duration), stop.position);
      var step = double.infinity;
      for (var t = 0.0; t + 0.1 < spin.duration; t += 0.1) {
        final d = spin.travelled(t + 0.1) - spin.travelled(t);
        expect(d, lessThan(step));
        expect(d, greaterThan(0));
        step = d;
      }
      from = stop.position;
    }
  });

  test('shown odds come from the wheel and add up', () {
    final odds = const LuckyWheelGame().odds;
    expect(odds.sections, hasLength(2));
    for (final s in odds.sections) {
      expect(s.rows.fold<double>(0, (a, r) => a + r.chance), closeTo(1, 1e-9));
      expect(s.rtp, inInclusiveRange(0.90, 0.97));
    }
    for (final b in [WheelBet.colors, WheelBet.multipliers]) {
      expect(b.map((x) => x.rtp(10)).toSet(), hasLength(1), reason: 'one RTP is shown per section');
    }
  });

  test('fifteen tables, each reachable but not certain', () {
    const tables = LuckyWheelGame();
    expect(tables.tables, hasLength(15));
    final x2 = WheelBet.multipliers.first;
    final picks = <WheelBet Function(TableStats)>[
      (_) => x2,
      (_) => x2,
      (s) => WheelBet.multipliers.firstWhere((b) => s.tag(b.tag) == 0),
      (_) => WheelBet.colors[2],
      (_) => x2,
      (_) => x2,
      (_) => x2,
      (_) => x2,
      (_) => WheelBet.multipliers[1],
      (_) => WheelBet.multipliers[2],
      (_) => WheelBet.colors.first,
      (s) => s.tag('win_x6') == 0 ? WheelBet.multipliers[2] : WheelBet.colors.first,
      (_) => x2,
      (_) => x2,
      (_) => x2,
    ];
    for (var i = 0; i < 15; i++) {
      final rate = passRate(tables.tables[i], picks[i]);
      // ignore: avoid_print, records the observed value in the test log
      print('lucky_wheel table ${i + 1}: $rate');
      expect(rate, i == 0 || i == 6 ? 1.0 : inInclusiveRange(0.2, 0.95), reason: 'table ${i + 1}');
    }
  });

  for (final reduce in [false, true]) {
    testWidgets('plays rounds and settles chips (reduceMotion: $reduce)', (tester) async {
      final container = await pumpGame(tester, const LuckyWheelGame(), reduceMotion: reduce);
      await tester.pump(const Duration(milliseconds: 16));
      final view = tester.state<LuckyWheelViewState>(find.byType(LuckyWheelView));
      BankrollState bank() => container.read(progressProvider).bankroll;
      final expected = SeededRng(1234);
      var chips = 1000;
      await tester.tap(find.text('x3'));
      await tester.pump(const Duration(milliseconds: 16));
      final x3 = WheelBet.multipliers[1];
      expect(view.face.pick, x3);
      for (var round = 1; round <= 3; round++) {
        final stop = WheelStop.draw(expected);
        await tester.tap(find.text('SPIN'));
        await tester.pump(const Duration(milliseconds: 16));
        expect(view.shownChips, chips - 10, reason: 'the result is not given away');
        for (var i = 0; i < 400 && view.rolling; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pump(const Duration(milliseconds: 16));
        chips += x3.payout(10, stop.segment) - 10;
        expect(view.rolling, isFalse);
        expect(view.face.landed, stop.segment);
        expect(view.face.position.floor(), stop.segment);
        expect(bank().chips, chips);
        expect(view.shownChips, chips);
        await closeRound(tester);
        expect(bank().rounds, round);
      }
      expect(find.byType(PixelViewport), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
