import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_game.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_logic.dart';

import '../helpers/game_harness.dart';

List<int> _counts(List<int> cells) => [for (var k = 0; k < 8; k++) cells.where((c) => c == k).length];

void main() {
  const game = ScratchWinGame();

  test('art and icon are well formed', () {
    expect(game.sprites.length, 24);
    for (final s in game.sprites) {
      expect(s.length, 10);
      expect(s.every((r) => r.length == 10), isTrue);
    }
    expect(game.iconSprite.length, 16);
    expect(game.iconSprite.every((r) => r.length == 16), isTrue);
  });

  test('exact RTP is in range for every theme and matches the odds screen', () {
    final sections = game.odds.sections;
    expect(sections.length, ScratchTheme.values.length);
    for (final t in ScratchTheme.values) {
      expect(t.prizes.length, 8);
      expect(t.rtp, inInclusiveRange(0.90, 0.97));
      final s = sections[t.index];
      expect(s.rtp, t.rtp);
      expect(s.rows.fold<double>(0, (a, r) => a + r.chance), closeTo(1, 1e-9));
      final fromRows = s.rows.fold<double>(0, (a, r) => a + r.chance * int.parse(r.pays.replaceAll('x', '')));
      expect(fromRows, closeTo(t.rtp, 1e-9));
    }
  });

  test('cards show exactly the drawn prize', () {
    final rng = SeededRng(3);
    for (final t in ScratchTheme.values) {
      for (var i = 0; i < 20000; i++) {
        final card = ScratchModel.draw(rng, t, 25);
        final counts = _counts(card.cells);
        expect(card.cells.length, 9);
        for (var k = 0; k < 8; k++) {
          expect(k == card.prize ? counts[k] == 3 : counts[k] <= 2, isTrue);
        }
        expect(card.outcome.payout, card.prize < 0 ? 0 : 25 * t.prizes[card.prize].pays);
      }
    }
  });

  test('cards without a prize are uniform over all cards without a trio', () {
    // Exact share of such cards with p pairs: choose the pairs and singles,
    // then arrange them. 2p + s = 9 with p + s <= 8.
    int fact(int n) => n < 2 ? 1 : n * fact(n - 1);
    int choose(int n, int k) => fact(n) ~/ (fact(k) * fact(n - k));
    final ways = {for (var p = 1; p <= 4; p++) p: choose(8, p) * choose(8 - p, 9 - 2 * p) * (fact(9) ~/ (1 << p))};
    final all = ways.values.reduce((a, b) => a + b);
    final rng = SeededRng(11);
    const n = 100000;
    final seen = <int, int>{};
    final perPicture = List.filled(8, 0);
    for (var i = 0; i < n; i++) {
      final counts = _counts(ScratchModel.fill(rng, -1));
      final pairs = counts.where((c) => c == 2).length;
      seen[pairs] = (seen[pairs] ?? 0) + 1;
      for (var k = 0; k < 8; k++) {
        perPicture[k] += counts[k];
      }
    }
    for (final MapEntry(key: p, value: w) in ways.entries) {
      expect((seen[p] ?? 0) / n, closeTo(w / all, 0.01), reason: '$p pairs');
    }
    for (final c in perPicture) {
      expect(c / (9 * n), closeTo(1 / 8, 0.002));
    }
  });

  test('simulation agrees with the exact RTP', () {
    const n = 300000;
    for (final t in ScratchTheme.values) {
      final second = t.prizes.fold<double>(0, (a, p) => a + p.pays * p.pays * p.weight / ScratchModel.total);
      final sd = math.sqrt(second - t.rtp * t.rtp);
      for (final bet in BankrollRules.bets) {
        final rng = SeededRng(500 + bet + t.index);
        var paid = 0;
        for (var i = 0; i < n; i++) {
          paid += ScratchModel.draw(rng, t, bet).outcome.payout;
        }
        final rtp = paid / (n * bet);
        // Shown in the test log so the observed value can be compared.
        // ignore: avoid_print
        print('scratch_win ${t.label} bet $bet: exact ${t.rtp} simulated $rtp');
        expect(rtp, closeTo(t.rtp, 4 * sd / math.sqrt(n)));
      }
    }
  });

  test('table goals are fair in every theme', () {
    expect(game.tables.length, 6);
    for (final (i, m) in game.tables.indexed) {
      // The three-theme table is played by moving on after each win.
      final tour = i == 2;
      for (final t in tour ? [ScratchTheme.garden] : ScratchTheme.values) {
        final rng = SeededRng(40 + i);
        var met = 0;
        const tries = 4000;
        for (var n = 0; n < tries; n++) {
          final stats = TableStats();
          while (!m.finished(stats)) {
            final theme = tour ? ScratchTheme.values.firstWhere((x) => stats.tag(ScratchModel.winTag(x)) == 0) : t;
            stats.add(ScratchModel.draw(rng, theme, 10).outcome);
          }
          if (m.stars(stats) > 0) met++;
        }
        // Shown in the test log so the pass rate can be compared.
        // ignore: avoid_print
        print('scratch_win table ${i + 1} ${tour ? 'ALL' : t.label}: ${met / tries}');
        expect(met / tries, i == 0 ? 1 : inInclusiveRange(0.20, 0.95), reason: '${m.goal} ${t.label}');
      }
    }
  });

  test('foil opens a cell when half of it is scratched', () {
    final foil = ScratchFoil();
    expect(foil.scratch(20, 20), 0);
    expect(foil.touched(0), isTrue);
    expect(foil.open(0), isFalse);
    var opened = 0;
    for (var y = 4.0; y < 40; y += 8) {
      for (var x = 4.0; x < 30; x += 4) {
        opened += foil.scratch(x, y);
      }
    }
    expect(opened, 1);
    expect(foil.open(0), isTrue);
    expect(foil.openCells, 1);
  });

  testWidgets('REVEAL finishes a card and pays the drawn prize', (tester) async {
    final container = await pumpGame(tester, game, shapeMode: true);
    await tester.pump(const Duration(milliseconds: 16));
    final chips = 1000 - 10 + ScratchModel.draw(SeededRng(1234), ScratchTheme.garden, 10).outcome.payout;
    await tester.tap(find.text('BUY CARD'));
    await tester.pump();
    expect(container.read(bankrollServiceProvider).chips, chips);
    expect(find.text('990'), findsOneWidget);
    await tester.tap(find.text('REVEAL'));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(find.text('$chips'), findsOneWidget);
    expect(find.text('1/6'), findsOneWidget);
    expect(find.text('REVEAL'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scratching by finger finishes a card in another theme', (tester) async {
    final container = await pumpGame(tester, game, reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tap(find.text('OCEAN'));
    await tester.pump();
    final chips = 1000 - 10 + ScratchModel.draw(SeededRng(1234), ScratchTheme.ocean, 10).outcome.payout;
    await tester.tap(find.text('BUY CARD'));
    await tester.pump();
    final view = tester.getRect(find.descendant(of: find.byType(PixelViewport), matching: find.byType(FittedBox)));
    final unit = view.width / 180;
    Offset at(double x, double y) => view.topLeft + Offset(x * unit, (44 + y) * unit);
    final finger = await tester.startGesture(at(30, 64));
    for (var row = 0; row < 16; row++) {
      final y = 66.0 + row * 8;
      await finger.moveTo(at(row.isEven ? 152 : 30, y));
      await finger.moveTo(at(row.isEven ? 152 : 30, y + 8));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(find.text('1/6'), findsOneWidget);
    expect(container.read(bankrollServiceProvider).chips, chips);
    expect(find.text('$chips'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
