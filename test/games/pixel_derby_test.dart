import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_game.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_logic.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_motion.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_view.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

const _horses = [0, 1, 2, 3, 4, 5];

/// The likeliest horse for [type] among those passing [where].
int best(DerbyField f, DerbyBet type, {bool Function(int h)? where}) =>
    _horses.where(where ?? (_) => true).reduce((a, b) => f.chance(type, b) > f.chance(type, a) ? b : a);

double passRate(TableMission mission, (DerbyBet, int) Function(TableStats s, DerbyField f) pick) {
  const attempts = 8000;
  final rng = SeededRng(77);
  var met = 0;
  for (var i = 0; i < attempts; i++) {
    final s = TableStats();
    while (!mission.finished(s)) {
      final f = DerbyField.generate(rng);
      final (type, horse) = pick(s, f);
      s.add(f.outcome(type, horse, 10, f.drawOrder(rng)));
    }
    if (mission.met(s)) met++;
  }
  return met / attempts;
}

void main() {
  test('win, place and show chances match all 720 finishing orders', () {
    final rng = SeededRng(3);
    for (var round = 0; round < 20; round++) {
      final s = [for (final _ in _horses) 0.5 + rng.nextDouble() * 6];
      final want = [for (final _ in DerbyBet.values) List<double>.filled(6, 0)];
      var orders = 0;
      void walk(List<int> order, double p) {
        if (order.length == 6) {
          orders++;
          for (final b in DerbyBet.values) {
            for (var i = 0; i < b.places; i++) {
              want[b.index][order[i]] += p;
            }
          }
          return;
        }
        final left = _horses.where((h) => !order.contains(h)).toList();
        final total = left.fold<double>(0, (a, h) => a + s[h]);
        for (final h in left) {
          walk([...order, h], p * s[h] / total);
        }
      }

      walk([], 1);
      expect(orders, 720);
      final got = DerbyModel.chances(s);
      for (final b in DerbyBet.values) {
        for (final h in _horses) {
          expect(got[b.index][h], closeTo(want[b.index][h], 1e-9));
        }
      }
    }
  });

  test('every bet in 10,000 random fields has 90-97% RTP at every stake', () {
    final rng = SeededRng(11);
    final low = [1.0, 1.0, 1.0];
    final high = [0.0, 0.0, 0.0];
    for (var i = 0; i < 10000; i++) {
      final f = DerbyField.generate(rng);
      expect(f.names.toSet(), hasLength(6));
      expect(_horses.any(f.isOutsider), isTrue);
      for (final b in DerbyBet.values) {
        expect(_horses.fold<double>(0, (a, h) => a + f.chance(b, h)), closeTo(b.places, 1e-9));
        for (final h in _horses) {
          expect(f.fifths(b, h), greaterThan(5), reason: 'a hit always makes a profit');
          for (final bet in BankrollRules.bets) {
            expect(bet * f.fifths(b, h) % 5, 0, reason: 'whole chips');
            final rtp = f.rtp(b, h, bet);
            if (rtp < 0.90 - 1e-9 || rtp > 0.97 + 1e-9) fail('${b.name} at $bet has RTP $rtp');
            low[b.index] = math.min(low[b.index], rtp);
            high[b.index] = math.max(high[b.index], rtp);
          }
        }
      }
    }
    // ignore: avoid_print, records the observed range in the test log
    print('pixel_derby exact RTP range win/place/show: $low .. $high');
  });

  test('simulated races match the shown chances and RTP', () {
    const fields = 5;
    const rounds = 200000;
    for (var i = 0; i < fields; i++) {
      final rng = SeededRng(500 + i);
      final f = DerbyField.generate(rng);
      final hits = [for (final _ in DerbyBet.values) List.filled(6, 0)];
      for (var r = 0; r < rounds; r++) {
        final order = f.drawOrder(rng);
        for (final b in DerbyBet.values) {
          for (var p = 0; p < b.places; p++) {
            hits[b.index][order[p]]++;
          }
        }
      }
      for (final b in DerbyBet.values) {
        for (final h in _horses) {
          final p = f.chance(b, h);
          expect(hits[b.index][h] / rounds, closeTo(p, 4.5 * math.sqrt(p * (1 - p) / rounds)));
        }
      }
    }
  });

  test('200,000 bets per type over changing fields agree with the exact RTP', () {
    const rounds = 200000;
    for (final b in DerbyBet.values) {
      final rng = SeededRng(900 + b.index);
      var paid = 0;
      var exact = 0.0;
      var variance = 0.0;
      for (var i = 0; i < rounds; i++) {
        final f = DerbyField.generate(rng);
        final horse = i % 6;
        paid += f.outcome(b, horse, 10, f.drawOrder(rng)).payout;
        exact += f.rtp(b, horse, 10);
        final p = f.chance(b, horse);
        variance += p * (1 - p) * math.pow(f.fifths(b, horse) / 5, 2);
      }
      final got = paid / (rounds * 10);
      // ignore: avoid_print, records the observed value in the test log
      print('pixel_derby ${b.name}: exact ${exact / rounds}, simulated $got');
      expect(got, closeTo(exact / rounds, 4 * math.sqrt(variance) / rounds));
    }
  });

  test('outcomes, tags and odds text', () {
    final f = DerbyField.generate(SeededRng(4));
    final longShot = _horses.firstWhere(f.isOutsider);
    final others = _horses.where((h) => h != longShot).toList();
    final win = f.outcome(DerbyBet.win, longShot, 25, [longShot, ...others]);
    expect(win.payout, 25 * f.fifths(DerbyBet.win, longShot) ~/ 5);
    expect(win.payout, greaterThanOrEqualTo(25 * 7));
    expect(win.tags, {'won_win', 'won_outsider'});
    final third = [others[0], others[1], longShot, ...others.skip(2)];
    expect(f.outcome(DerbyBet.win, longShot, 25, third).payout, 0);
    expect(f.outcome(DerbyBet.place, longShot, 25, third).payout, 0);
    expect(f.outcome(DerbyBet.show, longShot, 25, third).tags, {'won_show'});
    for (final h in _horses) {
      final odds = double.parse(f.oddsText(DerbyBet.win, h).split('/').first);
      expect((odds + 1) * 5, closeTo(f.fifths(DerbyBet.win, h), 1e-9));
      expect(f.isOutsider(h), odds >= 6);
    }
  });

  test('fields are the same for the same seed', () {
    final a = DerbyField.generate(SeededRng(8));
    final b = DerbyField.generate(SeededRng(8));
    expect(a.names, b.names);
    expect(a.chances, b.chances);
    expect(a.form, b.form);
  });

  test('the race ends in the drawn order without late swaps', () {
    final rng = SeededRng(21);
    var leadChanges = 0;
    const races = 400;
    for (var i = 0; i < races; i++) {
      final order = DerbyField.generate(rng).drawOrder(rng);
      final m = DerbyMotion(order, SeededRng(i));
      final dt = i.isEven ? 1 / 60 : 0.2; // normal and 4x at a low frame rate
      final crossed = <int>[];
      final last = List<double>.filled(6, -1);
      var leader = -1;
      while (!m.allHome) {
        m
          ..advance(dt)
          ..rank();
        for (final h in _horses) {
          if (m.time > 1.5) expect(m.x[h], greaterThan(last[h]), reason: 'nobody runs backwards');
          last[h] = m.x[h];
        }
        for (final h in m.standing) {
          if (m.x[h] >= DerbyMotion.track && !crossed.contains(h)) crossed.add(h);
        }
        if (m.standing.first != leader) leadChanges++;
        leader = m.standing.first;
        if (m.share >= DerbyMotion.settled) expect(m.standing, order);
      }
      expect(crossed, order);
      expect(m.time, inInclusiveRange(18, 21));
    }
    expect(leadChanges / races, greaterThan(2), reason: 'the lead changes hands early on');
  });

  test('shown odds use the real field and add up', () {
    final odds = const PixelDerbyGame().odds;
    expect(odds.sections, hasLength(3));
    for (final b in DerbyBet.values) {
      final s = odds.sections[b.index];
      expect(s.rows.fold<double>(0, (a, r) => a + r.chance), closeTo(b.places, 1e-9));
      expect(s.rtp, inInclusiveRange(0.90, 0.97));
    }
  });

  test('six tables, each reachable but not certain', () {
    final tables = const PixelDerbyGame().tables;
    expect(tables, hasLength(6));
    (DerbyBet, int) fav(DerbyBet b, DerbyField f) => (b, best(f, b));
    final picks = <(DerbyBet, int) Function(TableStats, DerbyField)>[
      (s, f) => fav(DerbyBet.win, f),
      (s, f) => fav(DerbyBet.win, f),
      (s, f) => fav(DerbyBet.place, f),
      (s, f) => fav(DerbyBet.show, f),
      (s, f) => fav(DerbyBet.values.firstWhere((b) => s.tag('won_${b.name}') == 0), f),
      (s, f) => (DerbyBet.win, best(f, DerbyBet.win, where: f.isOutsider)),
    ];
    for (var i = 0; i < 6; i++) {
      final rate = passRate(tables[i], picks[i]);
      // ignore: avoid_print, records the observed value in the test log
      print('pixel_derby table ${i + 1}: $rate');
      expect(rate, i == 0 ? 1.0 : inInclusiveRange(0.2, 0.95), reason: 'table ${i + 1}');
    }
  });

  for (final reduce in [false, true]) {
    testWidgets('bets, races and settles chips (reduceMotion: $reduce)', (tester) async {
      final container = await pumpGame(tester, const PixelDerbyGame(), reduceMotion: reduce);
      await tester.pump(const Duration(milliseconds: 16));
      final view = tester.state<PixelDerbyViewState>(find.byType(PixelDerbyView));
      final expected = SeededRng(1234);
      var chips = 1000;
      await tester.tap(find.text('RACE'));
      await tester.pump(const Duration(milliseconds: 16));
      expect(view.rolling, isFalse, reason: 'a horse has to be picked first');
      for (var round = 1; round <= 2; round++) {
        final field = DerbyField.generate(expected);
        expect(view.field.names, field.names);
        final horse = best(field, DerbyBet.show);
        await tester.tap(find.text(field.names[horse]));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.tap(find.text('SHOW').last);
        await tester.pump(const Duration(milliseconds: 16));
        final order = field.drawOrder(expected);
        expected.nextInt(1 << 30); // surges
        await tester.tap(find.text('RACE'));
        await tester.pump(const Duration(milliseconds: 16));
        expect(view.shownChips, chips - 10, reason: 'the result is not given away');
        await tester.tap(find.text('4x'));
        for (var i = 0; i < 900 && view.rolling; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pump(const Duration(milliseconds: 16));
        chips += field.outcome(DerbyBet.show, horse, 10, order).net;
        expect(view.rolling, isFalse);
        expect(view.result, order);
        expect(container.read(progressProvider).bankroll.chips, chips);
        expect(view.shownChips, chips);
        await tester.tap(find.text('NEXT'));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a WIN bet at 6/1 or longer reports derbyOutsider', (tester) async {
    // Find a seed whose first race is won by an outsider.
    var seed = 0;
    late DerbyField field;
    late int horse;
    for (var found = false; !found; found = found || field.isOutsider(horse)) {
      final rng = SeededRng(++seed);
      field = DerbyField.generate(rng);
      horse = field.drawOrder(rng).first;
    }
    await pumpGame(tester, const PixelDerbyGame(), casinoSeed: seed);
    await tester.pump(const Duration(milliseconds: 16));
    final view = tester.state<PixelDerbyViewState>(find.byType(PixelDerbyView));
    expect(view.extraStats, isEmpty);
    await tester.tap(find.text(field.names[horse]));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tap(find.text('RACE'));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tap(find.text('4x'));
    for (var i = 0; i < 900 && view.rolling; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(view.extraStats, {'derbyOutsider': 1});
  });
}
