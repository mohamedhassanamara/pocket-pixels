import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/plinko_drop/plinko_drop_game.dart';
import 'package:pocket_pixels/games/plinko_drop/plinko_drop_logic.dart';
import 'package:pocket_pixels/games/plinko_drop/plinko_drop_view.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

double passRate(TableMission mission, PlinkoRisk Function(TableStats s) pick, {int attempts = 20000}) {
  final rng = SeededRng(77);
  var met = 0;
  for (var i = 0; i < attempts; i++) {
    final s = TableStats();
    while (!mission.finished(s)) {
      s.add(PlinkoDrop.draw(rng).outcome(pick(s), 10));
    }
    if (mission.met(s)) met++;
  }
  return met / attempts;
}

void main() {
  test('slot chances are binomial and sum to 1', () {
    expect([for (var s = 0; s < Board.slots; s++) Board.paths(s)], [1, 8, 28, 56, 70, 56, 28, 8, 1]);
    // Every one of the 256 equally likely paths, counted by brute force.
    final counts = List.filled(Board.slots, 0);
    for (var bits = 0; bits < Board.allPaths; bits++) {
      counts[PlinkoDrop([for (var r = 0; r < Board.rows; r++) bits >> r & 1 == 1]).slot]++;
    }
    expect(counts, [for (var s = 0; s < Board.slots; s++) Board.paths(s)]);
  });

  test('exact RTP is 90-97% for every risk and stake, with whole-chip payouts', () {
    for (final r in PlinkoRisk.values) {
      expect(r.fifths, r.fifths.reversed.toList());
      for (final bet in BankrollRules.bets) {
        expect(r.rtp(bet), inInclusiveRange(0.90, 0.97), reason: '${r.name} at $bet');
        for (final f in r.fifths) {
          expect(bet * f % 5, 0);
        }
      }
    }
  });

  test('400,000 drops per risk agree with the exact RTP and slot chances', () {
    const rounds = 400000;
    for (final r in PlinkoRisk.values) {
      final rng = SeededRng(2024 + r.index);
      final slots = List.filled(Board.slots, 0);
      var paid = 0;
      for (var i = 0; i < rounds; i++) {
        final d = PlinkoDrop.draw(rng);
        slots[d.slot]++;
        paid += d.outcome(r, 10).payout;
      }
      final rtp = r.rtp(10);
      var variance = 0.0;
      for (var s = 0; s < Board.slots; s++) {
        variance += Board.chance(s) * math.pow(r.fifths[s] / 5 - rtp, 2);
        final p = Board.chance(s);
        expect(slots[s] / rounds, closeTo(p, 4.5 * math.sqrt(p * (1 - p) / rounds)));
      }
      final got = paid / (rounds * 10);
      // ignore: avoid_print, records the observed value in the test log
      print('plinko_drop ${r.name}: exact $rtp, simulated $got');
      expect(got, closeTo(rtp, 4 * math.sqrt(variance / rounds)));
    }
  });

  test('the animated chip follows every drawn side and ends in the drawn slot', () {
    final rng = SeededRng(31);
    final motion = PlinkoMotion();
    for (var i = 0; i < 5000; i++) {
      final drop = PlinkoDrop.draw(rng);
      // Uneven frame times, as on a real device.
      final dt = const [0.008, 0.0166, 0.033, 0.05][i % 4];
      motion.start(drop, SeededRng(i));
      var time = 0.0;
      var rows = 0;
      var k = 0;
      while (motion.active) {
        motion.step(dt);
        time += dt;
        expect(motion.x, inInclusiveRange(6, Board.width - 6));
        expect(motion.y, inInclusiveRange(0, Board.restY + 0.001));
        if (motion.hitRow >= 0) {
          expect(motion.hitRow, rows, reason: 'touches one peg in every row');
          expect(motion.hitPeg, k);
          if (drop.rights[rows]) k++;
          rows++;
        }
        expect(time, lessThan(6));
      }
      expect(rows, Board.rows);
      expect(motion.resting, isTrue);
      expect(motion.slotAtX, drop.slot);
      expect(motion.x, Board.slotX(drop.slot));
      expect(time, inInclusiveRange(2.5, 5));
    }
  });

  test('shown odds add up and match the payout tables', () {
    final odds = const PlinkoDropGame().odds;
    expect(odds.sections, hasLength(3));
    for (final s in odds.sections) {
      expect(s.rows.fold<double>(0, (a, r) => a + r.chance), closeTo(1, 1e-9));
      final fromRows = s.rows.fold<double>(0, (a, r) => a + r.chance * double.parse(r.pays.substring(1)));
      expect(fromRows, closeTo(s.rtp, 1e-9));
    }
  });

  test('fifteen tables, each reachable but not certain', () {
    final tables = const PlinkoDropGame().tables;
    expect(tables, hasLength(15));
    for (var i = 0; i < 15; i++) {
      final rate = passRate(tables[i], switch (i) {
        4 => (s) => PlinkoRisk.values.firstWhere((r) => s.tag('win_${r.name}') == 0),
        11 => (_) => PlinkoRisk.high,
        _ => (_) => PlinkoRisk.low,
      });
      // ignore: avoid_print, records the observed value in the test log
      print('plinko_drop table ${i + 1}: $rate');
      expect(rate, i == 0 || i == 6 ? 1.0 : inInclusiveRange(0.2, 0.95), reason: 'table ${i + 1}');
    }
  });

  for (final reduce in [false, true]) {
    testWidgets('plays rounds and settles chips (reduceMotion: $reduce)', (tester) async {
      final container = await pumpGame(tester, const PlinkoDropGame(), reduceMotion: reduce);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final view = tester.state<PlinkoDropViewState>(find.byType(PlinkoDropView));
      final expected = SeededRng(1234);
      var chips = 1000;
      await tester.tap(find.text('HIGH'));
      await tester.pump(const Duration(milliseconds: 16));
      expect(view.risk, PlinkoRisk.high);
      for (var round = 1; round <= 3; round++) {
        final drop = PlinkoDrop.draw(expected);
        expected.nextInt(1 << 30); // bounce heights
        await tester.tap(find.text('DROP'));
        await tester.pump(const Duration(milliseconds: 16));
        expect(view.shownChips, chips - 10, reason: 'the result is not given away');
        for (var i = 0; i < 400 && view.rolling; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pump(const Duration(milliseconds: 16));
        chips += PlinkoRisk.high.payout(10, drop.slot) - 10;
        expect(view.rolling, isFalse);
        expect(view.board!.landed, drop.slot);
        expect(container.read(progressProvider).bankroll.chips, chips);
        expect(view.shownChips, chips);
        await closeRound(tester);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('pausing holds the chip in the air', (tester) async {
    await pumpGame(tester, const PlinkoDropGame());
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final view = tester.state<PlinkoDropViewState>(find.byType(PlinkoDropView));
    await tester.tap(find.text('DROP'));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(const Duration(milliseconds: 16));
    final y = view.board!.motion.y;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(view.scope.paused.value, isTrue);
    expect(view.board!.motion.y, y);
    expect(view.rolling, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });
}
