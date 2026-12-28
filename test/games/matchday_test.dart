import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/matchday/matchday_game.dart';
import 'package:pocket_pixels/games/matchday/matchday_logic.dart';
import 'package:pocket_pixels/games/matchday/matchday_sim.dart';
import 'package:pocket_pixels/games/matchday/matchday_sprites.dart';
import 'package:pocket_pixels/games/matchday/matchday_teams.dart';
import 'package:pocket_pixels/games/matchday/matchday_view.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

/// The likeliest of [picks].
Pick likeliest(Fixture f, List<Pick> picks) => picks.reduce((a, b) => f.chance(b) > f.chance(a) ? b : a);

double passRate(TableMission m, Iterable<Pick> Function(Fixture f) pick) {
  const attempts = 1500;
  final rng = SeededRng(21);
  final cards = [for (var i = 0; i < 200; i++) MatchCard.generate(rng)];
  var met = 0;
  for (var i = 0; i < attempts; i++) {
    final s = TableStats();
    while (!m.finished(s)) {
      final card = rng.pick(cards);
      s.add(
        card.settle({
          for (var f = 0; f < MatchCard.matches; f++)
            for (final p in pick(card.fixtures[f])) (f, p): 10,
        }, card.drawScores(rng)),
      );
    }
    if (m.met(s)) met++;
  }
  return met / attempts;
}

void main() {
  test('sixteen different teams with ratings from 1 to 5 and their own crest', () {
    expect(kTeams, hasLength(16));
    expect(kTeams.map((t) => t.name).toSet(), hasLength(16));
    expect(kTeams.map((t) => t.code).toSet(), hasLength(16));
    expect(MatchdaySprites.crests.map((c) => c.join()).toSet(), hasLength(16));
    for (final t in kTeams) {
      expect(t.attack, inInclusiveRange(1, 5));
      expect(t.defence, inInclusiveRange(1, 5));
      expect(t.kit, isNot(t.trim));
    }
  });

  test('every price on 300 cards returns 90-97%, and the chances add up', () {
    final rng = SeededRng(3);
    for (var i = 0; i < 300; i++) {
      final card = MatchCard.generate(rng);
      expect({
        for (final f in card.fixtures) ...{f.home, f.away},
      }, hasLength(6));
      for (final f in card.fixtures) {
        expect(f.model.table.expand((r) => r).fold<double>(0, (a, b) => a + b), closeTo(1, 1e-9));
        for (final group in [Pick.result, Pick.goals, Pick.both]) {
          expect(group.fold<double>(0, (a, p) => a + f.chance(p)), closeTo(1, 1e-9));
        }
        for (final p in Pick.all) {
          for (final bet in [10, 25, 50]) {
            expect(f.rtp(p, bet), inInclusiveRange(0.90, 0.97 + 1e-9), reason: '${p.label} at $bet');
            expect(f.payout(p, bet), (bet * f.odds(p) + 1e-9).floor());
          }
        }
      }
    }
  });

  test('100,000 simulated matches agree with the shown odds of every bet', () {
    const matches = 100000;
    final rng = SeededRng(8);
    for (final (home, away) in [(0, 1), (4, 6)]) {
      final f = Fixture.generate(home, away, rng);
      final counts = <(int, int), int>{};
      for (var i = 0; i < matches; i++) {
        final s = f.model.draw(rng);
        counts[s] = (counts[s] ?? 0) + 1;
      }
      for (final p in Pick.all) {
        final hits = counts.entries.where((e) => p.wins(e.key.$1, e.key.$2)).fold(0, (a, e) => a + e.value);
        final chance = f.chance(p);
        final tolerance = 4.5 * math.sqrt(chance * (1 - chance) / matches);
        expect(hits / matches, closeTo(chance, tolerance), reason: p.label);
        // Odds are the real chance after the margin.
        expect(
          hits / matches * f.odds(p),
          inInclusiveRange(0.90 - tolerance * f.odds(p), 0.97 + tolerance * f.odds(p)),
        );
      }
    }
  });

  test('every pairing of teams can be priced', () {
    final rng = SeededRng(2);
    for (var h = 0; h < kTeams.length; h++) {
      for (var a = 0; a < kTeams.length; a++) {
        if (h != a) expect(Fixture.generate(h, a, rng).home, h);
      }
    }
  });

  test('better teams win more often', () {
    final rng = SeededRng(5);
    final strong = Fixture.generate(8, 11, rng);
    final weak = Fixture.generate(11, 8, rng);
    expect(strong.chance(const Pick(Market.home)), greaterThan(weak.chance(const Pick(Market.home))));
  });

  test('the film always ends on the decided score', () {
    final rng = SeededRng(11);
    for (var h = 0; h <= GoalModel.maxGoals; h++) {
      for (var a = 0; a <= 5; a++) {
        final film = MatchFilm(h, a, rng);
        expect(film.goalsAt(0, 0) + film.goalsAt(0, 1), 0);
        expect((film.goalsAt(MatchFilm.duration, 0), film.goalsAt(MatchFilm.duration, 1)), (h, a));
        expect(film.minuteAt(MatchFilm.duration), 90);
        var before = 0;
        for (var t = 0.0; t <= MatchFilm.duration; t += 0.05) {
          final total = film.goalsAt(t, 0) + film.goalsAt(t, 1);
          expect(total, inInclusiveRange(before, before + 1), reason: 'goals come one at a time');
          before = total;
          final (x, y) = film.ballAt(t);
          expect(x, inInclusiveRange(-1, MatchFilm.width + 1));
          expect(y, inInclusiveRange(0, MatchFilm.height));
        }
        // The ball is in the right net when a goal counts.
        for (final e in film.events.where((e) => e.goal)) {
          final (x, _) = film.ballAt(MatchFilm.timeOf(e.minute) + 0.01);
          expect(x, e.side == 0 ? greaterThan(MatchFilm.width - 4) : lessThan(4));
        }
      }
    }
  });

  test('the ball never jumps between passes', () {
    final film = MatchFilm(2, 1, SeededRng(4));
    var (x, y) = film.ballAt(0);
    var jumps = 0;
    for (var t = 0.0; t < MatchFilm.duration; t += 1 / 60) {
      final (nx, ny) = film.ballAt(t);
      if ((nx - x).abs() + (ny - y).abs() > 14) jumps++;
      (x, y) = (nx, ny);
    }
    // Only when the ball changes hands or play restarts.
    expect(jumps, lessThan(25));
  });

  test('each table can be passed but is not certain', () {
    final picks = <Iterable<Pick> Function(Fixture)>[
      (f) => [Pick.result.first],
      (f) => [
        likeliest(f, const [Pick(Market.home), Pick(Market.away)]),
      ],
      (f) => [Pick.result[1]],
      (f) => [likeliest(f, Pick.goals)],
      (f) => [
        likeliest(f, const [Pick(Market.home), Pick(Market.away)]),
        likeliest(f, Pick.goals),
        likeliest(f, Pick.both),
      ],
      (f) => [likeliest(f, Pick.scores)],
      (f) => [Pick.result.first],
      (f) => [likeliest(f, Pick.both)],
      (f) => [Pick.result[1]],
      (f) => [
        likeliest(f, const [Pick(Market.home), Pick(Market.away)]),
      ],
      (f) => [likeliest(f, Pick.both)],
      (f) => [Pick.result[1], likeliest(f, Pick.scores)],
      (f) => [likeliest(f, Pick.scores)],
      (f) => [
        likeliest(f, const [Pick(Market.home), Pick(Market.away)]),
        Pick.result[1],
        likeliest(f, Pick.goals),
      ],
      (f) => [likeliest(f, Pick.goals)],
    ];
    expect(MatchdayTables.all, hasLength(15));
    final rates = <String>[];
    final out = <String>[];
    for (var i = 1; i < MatchdayTables.all.length; i++) {
      final m = MatchdayTables.all[i];
      final rate = passRate(m, picks[i]);
      rates.add('${m.goal}: $rate');
      if (i == 6 ? rate != 1 : rate < 0.2 || rate > 0.96) out.add('${m.goal}: $rate');
    }
    // ignore: avoid_print, records the observed values in the test log
    print('matchday tables\n${rates.join('\n')}');
    expect(out, isEmpty, reason: rates.join('\n'));
  });

  testWidgets('a full matchday plays out and settles', (tester) async {
    final c = await pumpGame(tester, const MatchdayGame());
    await tester.pump(const Duration(milliseconds: 33));
    final view = tester.state<MatchdayViewState>(find.byType(MatchdayView))
      ..tapPick(Pick.result.first)
      ..tapPick(Pick.goals.first);
    await tester.pump(const Duration(milliseconds: 33));
    await tester.tap(find.bySemanticsLabel(RegExp('^Match 2')));
    await tester.pump(const Duration(milliseconds: 33));
    view.tapPick(Pick.scores[2]);
    expect(view.bets, hasLength(3));
    final card = view.card;
    await tester.pump(const Duration(milliseconds: 33));
    await tester.tap(find.text('KICK OFF'));
    await tester.pump(const Duration(milliseconds: 33));
    expect(find.text('MATCH 1 OF 3'), findsOneWidget);
    final d = await finishRound(tester);
    expect(d.outcome.lines, hasLength(3));
    final want = card.settle(view.bets, view.scores);
    expect((d.outcome.bet, d.outcome.payout), (30, want.payout));
    expect(c.read(progressProvider).bankroll.chips, 970 + want.payout);
    for (final (h, a) in view.scores) {
      expect(find.text('$h-$a'), findsWidgets);
    }
    await closeRound(tester, button: 'PLAY AGAIN');
    expect(view.rolling, isFalse, reason: 'new odds are shown before the next kick-off');
    expect(view.card, isNot(same(card)));
    expect(view.bets, hasLength(3));
    expect(tester.takeException(), isNull);
  });
}
