import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/pixel_slots/pixel_slots_game.dart';
import 'package:pocket_pixels/games/pixel_slots/pixel_slots_logic.dart';
import 'package:pocket_pixels/games/pixel_slots/pixel_slots_sprites.dart';

import '../helpers/game_harness.dart';

void main() {
  const game = PixelSlotsGame();

  test('strips hold the documented symbols and art is well formed', () {
    for (final strip in SlotModel.strips) {
      expect(strip.length, SlotModel.stops);
      expect([for (final s in SlotSymbol.values) strip.where((x) => x == s).length], [6, 4, 4, 3, 2, 1]);
    }
    for (final s in SlotSprites.symbols) {
      expect(s.length, 12);
      expect(s.every((r) => r.length == 12), isTrue);
    }
    expect(game.iconSprite.length, 16);
    expect(game.iconSprite.every((r) => r.length == 16), isTrue);
  });

  test('line rules', () {
    const c = SlotSymbol.cherry;
    const l = SlotSymbol.lemon;
    expect(SlotModel.multiplier([l, l, l]), 10);
    expect(SlotModel.multiplier([c, c, c]), 5);
    expect(SlotModel.multiplier([c, l, c]), 2);
    expect(SlotModel.multiplier([l, l, c]), 0);
    expect(SlotModel.multiplier([SlotSymbol.seven, SlotSymbol.seven, SlotSymbol.star]), 0);
  });

  test('exact RTP is in range for every bet and the odds screen matches', () {
    for (final bet in BankrollRules.bets) {
      var paid = 0;
      for (var a = 0; a < 20; a++) {
        for (var b = 0; b < 20; b++) {
          for (var c = 0; c < 20; c++) {
            paid += SlotModel.settle([a, b, c], bet).outcome.payout;
          }
        }
      }
      final rtp = paid / (8000 * bet);
      expect(rtp, closeTo(SlotModel.rtp, 1e-9));
      expect(rtp, inInclusiveRange(0.90, 0.97));
    }
    final section = game.odds.sections.single;
    expect(section.rtp, SlotModel.rtp);
    expect(section.rows.fold<double>(0, (a, r) => a + r.chance), closeTo(1, 1e-9));
    final fromRows = section.rows.fold<double>(0, (a, r) => a + r.chance * int.parse(r.pays.replaceAll('x', '')));
    expect(fromRows, closeTo(SlotModel.rtp, 1e-9));
  });

  test('simulation agrees with the exact RTP', () {
    final second = SlotModel.distribution.entries.fold<double>(0, (a, e) => a + e.key * e.key * e.value);
    final sd = math.sqrt(second - SlotModel.rtp * SlotModel.rtp);
    const n = 500000;
    for (final bet in BankrollRules.bets) {
      final rng = SeededRng(100 + bet);
      var paid = 0;
      for (var i = 0; i < n; i++) {
        paid += SlotModel.spin(rng, bet).outcome.payout;
      }
      final rtp = paid / (n * bet);
      // Shown in the test log so the observed value can be compared.
      // ignore: avoid_print
      print('pixel_slots bet $bet: exact ${SlotModel.rtp} simulated $rtp');
      expect(rtp, closeTo(SlotModel.rtp, 4 * sd / math.sqrt(n)));
    }
  });

  test('table goals are fair at every bet', () {
    expect(game.tables.length, 6);
    for (final (i, m) in game.tables.indexed) {
      for (final bet in BankrollRules.bets) {
        final rng = SeededRng(7 + i);
        var met = 0;
        const tries = 5000;
        for (var t = 0; t < tries; t++) {
          final stats = TableStats();
          while (!m.finished(stats)) {
            stats.add(SlotModel.spin(rng, bet).outcome);
          }
          if (m.stars(stats) > 0) met++;
        }
        // Shown in the test log so the pass rate can be compared.
        // ignore: avoid_print
        print('pixel_slots table ${i + 1} bet $bet: ${met / tries}');
        expect(met / tries, i == 0 ? 1 : inInclusiveRange(0.20, 0.95), reason: m.goal);
      }
    }
  });

  for (final reduce in [false, true]) {
    testWidgets('a spin settles chips (reduce motion $reduce)', (tester) async {
      final container = await pumpGame(tester, game, reduceMotion: reduce);
      await tester.pump(const Duration(milliseconds: 16));
      final expected = SlotModel.spin(SeededRng(1234), 10).outcome;
      await tester.tap(find.text('SPIN'));
      await tester.pump();
      final bank = container.read(bankrollServiceProvider);
      expect(bank.chips, 1000 - 10 + expected.payout);
      expect(find.text('990'), findsOneWidget); // the payout stays hidden while rolling
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 33));
      }
      expect(find.text('${1000 - 10 + expected.payout}'), findsOneWidget);
      expect(find.text('1/10'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the lever spins and finishes the first table', (tester) async {
    final container = await pumpGame(tester, game, reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 16));
    for (var round = 0; round < 10; round++) {
      await tester.tap(find.bySemanticsLabel('Pull the lever'));
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 33));
      }
    }
    expect(container.read(bankrollServiceProvider).state.rounds, 10);
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(container.read(bankrollServiceProvider).state.rounds, 10);
    expect(find.text('NEXT TABLE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
