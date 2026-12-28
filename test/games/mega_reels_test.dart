import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/result_dialog.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_game.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_logic.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_odds.dart';

import '../helpers/game_harness.dart';

void main() {
  const game = MegaReelsGame();

  test('strips, lines and art are well formed', () {
    for (final (i, strip) in MegaModel.strips.indexed) {
      expect(strip.length, MegaModel.stops);
      expect(strip.where((s) => s == MegaSymbol.scatter).length, 1);
      expect(strip.where((s) => s == MegaSymbol.wild).length, i == 0 ? 0 : 1);
    }
    expect(MegaModel.paylines.length, MegaModel.lineOptions.last);
    expect(MegaModel.paylines.map((l) => l.join()).toSet().length, MegaModel.paylines.length);
    for (final s in game.sprites) {
      expect(s.length, 12);
      expect(s.every((r) => r.length == 12), isTrue);
    }
    expect(game.sprites.length, MegaSymbol.values.length);
    expect(game.iconSprite.length, 16);
    expect(game.iconSprite.every((r) => r.length == 16), isTrue);
  });

  test('line wins follow the window, wilds and rounding', () {
    final rng = SeededRng(21);
    for (var n = 0; n < 20000; n++) {
      final s = [for (var i = 0; i < 5; i++) rng.nextInt(20)];
      final spin = MegaModel.settle(s, lines: 20, bet: 25);
      final seen = {for (final w in spin.wins) w.line: w};
      var shares = 0;
      for (var l = 0; l < 20; l++) {
        final row = [for (var r = 0; r < 5; r++) MegaModel.at(r, s[r], MegaModel.paylines[l][r])];
        var count = 0;
        while (count < 5 && (row[count] == row[0] || row[count] == MegaSymbol.wild)) {
          count++;
        }
        final pays = count >= 3 && row[0] != MegaSymbol.scatter;
        expect(seen[l]?.count, pays ? count : null);
        if (pays) shares += row[0].pays[count - 3];
      }
      final gifts = spin.scatters >= 3 ? 25 * MegaModel.scatterPays[spin.scatters - 3] : 0;
      expect(spin.payout, (shares * 25 / 20).floor() + gifts);
    }
  });

  test('share distribution equals a plain count of all 3,200,000 positions', () {
    // The game's own win rules on every position, without any shortcut.
    for (final lines in MegaModel.lineOptions) {
      final plain = <int, int>{};
      final s = List.filled(5, 0);
      for (var n = 0; n < 3200000; n++) {
        for (var i = 0, rest = n; i < 5; i++, rest ~/= 20) {
          s[i] = rest % 20;
        }
        final shares = MegaModel.lineWins(s, lines).fold(0, (a, w) => a + w.shares);
        plain[shares] = (plain[shares] ?? 0) + 1;
      }
      expect(plain, MegaOdds.shareWays(lines));
    }
  });

  test('line odds agree with the share distribution', () {
    for (final lines in MegaModel.lineOptions) {
      final ways = MegaOdds.shareWays(lines);
      expect(ways.values.reduce((a, b) => a + b), math.pow(20, 5));
      final mean = ways.entries.fold<double>(0, (a, e) => a + e.key * e.value) / math.pow(20, 5);
      var perLine = 0.0;
      for (final s in MegaSymbol.paying) {
        for (var n = 3; n <= 5; n++) {
          perLine += MegaOdds.lineChance(s, n) * s.pays[n - 3];
        }
      }
      expect(mean / lines, closeTo(perLine, 1e-9));
    }
  });

  test('exact RTP is in range for every line count and bet', () {
    for (final lines in MegaModel.lineOptions) {
      for (final bet in BankrollRules.bets) {
        expect(MegaOdds.rtp(lines, bet), inInclusiveRange(0.90, 0.97), reason: '$lines lines, bet $bet');
      }
    }
    expect(MegaOdds.scatterChances.reduce((a, b) => a + b), closeTo(1, 1e-9));
    final odds = game.odds;
    expect(odds.sections.length, 3);
    for (final (i, lines) in MegaModel.lineOptions.indexed) {
      final s = odds.sections[i];
      expect(s.rtp, BankrollRules.bets.map((b) => MegaOdds.rtp(lines, b)).reduce(math.min));
      final gifts = s.rows.where((r) => r.label.endsWith('GIFTS')).fold<double>(0, (a, r) => a + r.chance);
      expect(gifts, closeTo(s.rows.firstWhere((r) => r.label == 'FREE SPINS').chance, 1e-9));
    }
  });

  test('free spins are bounded, doubled and part of one round', () {
    final rng = SeededRng(8);
    var bonuses = 0;
    for (var i = 0; i < 20000; i++) {
      final r = MegaModel.draw(rng, lines: 15, bet: 10);
      expect(r.free.length, r.base.scatters >= 3 ? 8 : 0);
      expect(r.outcome.payout, r.base.payout + r.free.fold(0, (a, s) => a + s.payout));
      expect(r.outcome.tags.contains('free'), r.free.isNotEmpty);
      for (final s in r.free) {
        expect(s.payout, s.wins.fold(0, (a, w) => a + w.shares) * 2 * 10 ~/ 15);
      }
      if (r.free.isNotEmpty) bonuses++;
    }
    expect(bonuses / 20000, closeTo(MegaOdds.freeChance, 0.005));
  });

  test('simulation agrees with the exact RTP', () {
    const n = 200000;
    for (final lines in MegaModel.lineOptions) {
      for (final bet in BankrollRules.bets) {
        final rng = SeededRng(lines * 100 + bet);
        var sum = 0.0;
        var squares = 0.0;
        for (var i = 0; i < n; i++) {
          final x = MegaModel.draw(rng, lines: lines, bet: bet).outcome.payout / bet;
          sum += x;
          squares += x * x;
        }
        final rtp = sum / n;
        final error = math.sqrt((squares / n - rtp * rtp) / n);
        final exact = MegaOdds.rtp(lines, bet);
        // Shown in the test log so the observed value can be compared.
        // ignore: avoid_print
        print('mega_reels $lines lines bet $bet: exact $exact simulated $rtp (error $error)');
        expect(error, lessThan(0.012));
        expect(rtp, closeTo(exact, 4 * error));
      }
    }
  });

  test('table goals are fair for every line count and bet', () {
    expect(game.tables.length, 15);
    for (final (i, m) in game.tables.indexed) {
      for (final lines in MegaModel.lineOptions) {
        for (final bet in BankrollRules.bets) {
          final rng = SeededRng(60 + i);
          var met = 0;
          const tries = 2000;
          for (var n = 0; n < tries; n++) {
            final stats = TableStats();
            while (!m.finished(stats)) {
              stats.add(MegaModel.draw(rng, lines: lines, bet: bet).outcome);
            }
            if (m.stars(stats) > 0) met++;
          }
          // Shown in the test log so the pass rate can be compared.
          // ignore: avoid_print
          print('mega_reels table ${i + 1}, $lines lines, bet $bet: ${met / tries}');
          expect(met / tries, i == 0 || i == 6 ? 1 : inInclusiveRange(0.20, 0.95), reason: m.goal);
        }
      }
    }
  });

  /// First seed whose opening round has free spins, or has none.
  MegaRound firstRound(int seed, {int lines = 9}) => MegaModel.draw(SeededRng(seed), lines: lines, bet: 10);
  int seedWhere(bool Function(MegaRound r) ok) => Iterable<int>.generate(5000).firstWhere((s) => ok(firstRound(s)));

  testWidgets('a paid spin settles chips', (tester) async {
    final seed = seedWhere((r) => r.free.isEmpty && r.base.wins.length > 1);
    final container = await pumpGame(tester, game, casinoSeed: seed, shapeMode: true);
    await tester.pump(const Duration(milliseconds: 16));
    final chips = 990 + firstRound(seed).outcome.payout;
    await tester.tap(find.text('SPIN'));
    await tester.pump();
    expect(container.read(bankrollServiceProvider).chips, chips);
    expect(find.text('990'), findsOneWidget);
    await closeRound(tester);
    expect(find.text('$chips'), findsOneWidget);
    expect(find.text('1/8'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final reduce in [false, true]) {
    testWidgets('free spins play out inside one round (reduce motion $reduce)', (tester) async {
      final seed = seedWhere((r) => r.free.isNotEmpty);
      final container = await pumpGame(tester, game, casinoSeed: seed, reduceMotion: reduce);
      await tester.pump(const Duration(milliseconds: 16));
      final chips = 990 + firstRound(seed).outcome.payout;
      await tester.tap(find.text('SPEED: NORMAL'));
      await tester.tap(find.text('SPIN'));
      await tester.pump();
      expect(container.read(bankrollServiceProvider).chips, chips);
      var sawFree = false;
      for (var i = 0; i < 220 && !sawFree; i++) {
        await tester.pump(const Duration(milliseconds: 33));
        sawFree = find.text('FREE SPIN 8 OF 8').evaluate().isNotEmpty;
        expect(find.byType(CasinoResultDialog), findsNothing, reason: 'one pop-up, after the bonus');
      }
      expect(sawFree, isTrue);
      final dialog = await closeRound(tester);
      expect(dialog.bonusTotal, firstRound(seed).free.fold<int>(0, (a, s) => a + s.payout));
      expect(container.read(bankrollServiceProvider).state.rounds, 1);
      expect(find.text('$chips'), findsOneWidget);
      expect(find.text('PAYS ${chips - 990}'), findsOneWidget);
      expect(find.text('1/8'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a line count can be picked', (tester) async {
    final container = await pumpGame(tester, game);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tap(find.text('20'));
    await tester.pump(const Duration(milliseconds: 33));
    expect(find.text('20 LINES'), findsOneWidget);
    await tester.tap(find.text('SPIN'));
    await tester.pump();
    final expected = firstRound(1234, lines: 20).outcome.payout;
    expect(container.read(bankrollServiceProvider).chips, 990 + expected);
    expect(tester.takeException(), isNull);
  });
}
