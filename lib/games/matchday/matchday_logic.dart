import 'dart:math' as math;

import 'package:flutter/foundation.dart' show immutable;
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/matchday/matchday_teams.dart';

enum Market { home, draw, away, over, under, bothYes, bothNo, score }

/// One thing to bet on in a match. [h] and [a] are only for exact scores.
@immutable
class Pick {
  const Pick(this.market, [this.h = 0, this.a = 0]);

  final Market market;
  final int h;
  final int a;

  static const List<Pick> result = [Pick(Market.home), Pick(Market.draw), Pick(Market.away)];
  static const List<Pick> goals = [Pick(Market.over), Pick(Market.under)];
  static const List<Pick> both = [Pick(Market.bothYes), Pick(Market.bothNo)];
  static const List<Pick> scores = [
    Pick(Market.score, 1),
    Pick(Market.score, 2),
    Pick(Market.score, 2, 1),
    Pick(Market.score, 3, 1),
    Pick(Market.score),
    Pick(Market.score, 1, 1),
    Pick(Market.score, 2, 2),
    Pick(Market.score, 3),
    Pick(Market.score, 0, 1),
    Pick(Market.score, 0, 2),
    Pick(Market.score, 1, 2),
    Pick(Market.score, 1, 3),
  ];
  static const List<Pick> all = [...result, ...goals, ...both, ...scores];

  bool wins(int home, int away) => switch (market) {
    Market.home => home > away,
    Market.draw => home == away,
    Market.away => home < away,
    Market.over => home + away >= 3,
    Market.under => home + away <= 2,
    Market.bothYes => home > 0 && away > 0,
    Market.bothNo => home == 0 || away == 0,
    Market.score => home == h && away == a,
  };

  String get label => switch (market) {
    Market.home => 'Home win',
    Market.draw => 'Draw',
    Market.away => 'Away win',
    Market.over => 'Over 2.5 goals',
    Market.under => 'Under 2.5 goals',
    Market.bothYes => 'Both score',
    Market.bothNo => 'Not both score',
    Market.score => 'Score $h-$a',
  };

  /// Mission tag of a won bet.
  String get tag => switch (market) {
    Market.home || Market.away => 'win_side',
    Market.draw => 'win_draw',
    Market.over || Market.under => 'win_goals',
    Market.bothYes || Market.bothNo => 'win_both',
    Market.score => 'win_score',
  };

  @override
  bool operator ==(Object other) => other is Pick && other.market == market && other.h == h && other.a == a;

  @override
  int get hashCode => Object.hash(market, h, a);
}

/// Goals of both sides follow independent Poisson distributions, cut off at
/// [maxGoals] and scaled back to a total of 1.
class GoalModel {
  GoalModel(this.homeMean, this.awayMean) : table = _table(homeMean, awayMean);

  static const maxGoals = 7;

  final double homeMean;
  final double awayMean;

  /// `table[h][a]` is the chance of the final score h-a. Sums to 1.
  final List<List<double>> table;

  static List<double> _poisson(double mean) {
    final p = <double>[math.exp(-mean)];
    for (var k = 1; k <= maxGoals; k++) {
      p.add(p.last * mean / k);
    }
    final sum = p.reduce((a, b) => a + b);
    return [for (final v in p) v / sum];
  }

  static List<List<double>> _table(double home, double away) {
    final h = _poisson(home);
    final a = _poisson(away);
    return [
      for (final x in h) [for (final y in a) x * y],
    ];
  }

  double chance(Pick pick) {
    var p = 0.0;
    for (var h = 0; h <= maxGoals; h++) {
      for (var a = 0; a <= maxGoals; a++) {
        if (pick.wins(h, a)) p += table[h][a];
      }
    }
    return p;
  }

  (int, int) draw(SeededRng rng) {
    var x = rng.nextDouble();
    for (var h = 0; h <= maxGoals; h++) {
      for (var a = 0; a <= maxGoals; a++) {
        x -= table[h][a];
        if (x < 0) return (h, a);
      }
    }
    return (0, 0);
  }
}

/// A match with prices for every [Pick].
class Fixture {
  Fixture._(this.home, this.away, this.homeForm, this.awayForm, this.model, this._chances, this._tenths);

  /// Draws today's form until every price lands in the allowed return range.
  /// This happens before any bet and never looks at the player.
  factory Fixture.generate(int home, int away, SeededRng rng) {
    while (true) {
      final hf = rng.range(-maxForm, maxForm);
      final af = rng.range(-maxForm, maxForm);
      // A little luck of the day, so that no two meetings are priced alike.
      final day = [0.9 + rng.nextDouble() * 0.2, 0.9 + rng.nextDouble() * 0.2];
      final model = GoalModel(
        _homeBase * _strength(kTeams[home].attack) / _strength(kTeams[away].defence) * (1 + hf * _formStep) * day[0],
        _awayBase * _strength(kTeams[away].attack) / _strength(kTeams[home].defence) * (1 + af * _formStep) * day[1],
      );
      final chances = {for (final p in Pick.all) p: model.chance(p)};
      final tenths = {for (final e in chances.entries) e.key: (maxRtp / e.value * 10 + 1e-9).floor()};
      final f = Fixture._(home, away, hf, af, model, chances, tenths);
      if (Pick.all.every(
        (p) => tenths[p]! > 10 && BankrollRules.bets.every((b) => f.payout(p, b) > b && f.rtp(p, b) >= minRtp),
      )) {
        return f;
      }
    }
  }

  static const minRtp = 0.90;
  static const maxRtp = 0.97;
  static const maxForm = 2;
  static const _homeBase = 1.5;
  static const _awayBase = 1.2;
  static const _formStep = 0.07;
  static double _strength(int rating) => 0.7 + 0.1 * rating;

  /// Indices in [kTeams].
  final int home;
  final int away;

  /// Form of the day, -2 to 2.
  final int homeForm;
  final int awayForm;
  final GoalModel model;
  final Map<Pick, double> _chances;

  /// Total returns in tenths of the bet.
  final Map<Pick, int> _tenths;

  double chance(Pick p) => _chances[p]!;
  double odds(Pick p) => _tenths[p]! / 10;

  /// Exact share of [bet] paid back on average.
  double rtp(Pick p, int bet) => chance(p) * payout(p, bet) / bet;

  /// Whole chips; a half chip on a 25 bet is rounded down.
  int payout(Pick p, int bet) => bet * _tenths[p]! ~/ 10;

  /// `2.4`, `11`.
  String oddsText(Pick p) => _tenths[p]! % 10 == 0 ? '${_tenths[p]! ~/ 10}' : odds(p).toStringAsFixed(1);

  Team get homeTeam => kTeams[home];
  Team get awayTeam => kTeams[away];
}

/// The three matches of one round.
class MatchCard {
  const MatchCard(this.fixtures);

  factory MatchCard.generate(SeededRng rng) {
    final teams = rng.sample([for (var i = 0; i < kTeams.length; i++) i], matches * 2);
    return MatchCard([for (var m = 0; m < matches; m++) Fixture.generate(teams[m * 2], teams[m * 2 + 1], rng)]);
  }

  static const matches = 3;

  final List<Fixture> fixtures;

  List<(int, int)> drawScores(SeededRng rng) => [for (final f in fixtures) f.model.draw(rng)];

  /// Settles [bets], keyed by match number and pick.
  RoundOutcome settle(Map<(int, Pick), int> bets, List<(int, int)> scores) {
    bool hit((int, Pick) k) => k.$2.wins(scores[k.$1].$1, scores[k.$1].$2);
    return RoundOutcome.of(
      [
        for (final e in bets.entries)
          BetLine(
            '${fixtures[e.key.$1].homeTeam.code}-${fixtures[e.key.$1].awayTeam.code} ${e.key.$2.label}',
            bet: e.value,
            payout: hit(e.key) ? fixtures[e.key.$1].payout(e.key.$2, e.value) : 0,
          ),
      ],
      tags: {
        for (final k in bets.keys)
          if (hit(k)) k.$2.tag,
      },
    );
  }
}

/// How the teams did since the app was opened. For show only: it never
/// changes ratings, form or odds.
class SeasonTable {
  SeasonTable();

  static final SeasonTable instance = SeasonTable();

  final List<int> played = List.filled(kTeams.length, 0);
  final List<int> points = List.filled(kTeams.length, 0);
  final List<int> goalDiff = List.filled(kTeams.length, 0);

  void add(int home, int away, int h, int a) {
    for (final (team, own, other) in [(home, h, a), (away, a, h)]) {
      played[team]++;
      goalDiff[team] += own - other;
      points[team] += own > other ? 3 : (own == other ? 1 : 0);
    }
  }

  List<int> get ranking => [for (var i = 0; i < kTeams.length; i++) i]
    ..sort((a, b) {
      final p = points[b].compareTo(points[a]);
      return p != 0 ? p : goalDiff[b].compareTo(goalDiff[a]);
    });
}

abstract final class MatchdayTables {
  static final List<TableMission> all = [
    TableMission.play('Bet on 3 matchdays', rounds: 3),
    TableMission.count('Pick a winning team on 3 matchdays', 'win_side', need: 3, rounds: 4),
    TableMission.count('Correctly predict a draw', 'win_draw', need: 1, rounds: 3),
    TableMission.tagRun('Win over/under bets 3 matchdays in a row', 'win_goals', need: 3, rounds: 4),
    TableMission.collect('Win a side, a goals and a both-score bet at once', const [
      'win_side',
      'win_goals',
      'win_both',
    ], rounds: 1),
    TableMission.count('Win an exact score bet', 'win_score', need: 1, rounds: 5),
    TableMission.play('Bet on 6 matchdays', rounds: 6),
    TableMission.count('Win a both-score bet on 3 matchdays', 'win_both', need: 3, rounds: 4),
    TableMission.count('Predict a draw on 2 matchdays', 'win_draw', need: 2, rounds: 5),
    TableMission.tagRun('Pick a winning team 3 matchdays in a row', 'win_side', need: 3, rounds: 5),
    TableMission.tagRun('Win both-score bets 4 matchdays in a row', 'win_both', need: 4, rounds: 7),
    TableMission.collect('Predict a draw and an exact score', const ['win_draw', 'win_score'], rounds: 4),
    TableMission.count('Win an exact score bet on 2 matchdays', 'win_score', need: 2, rounds: 7),
    TableMission.collect('Win a side, a draw and a goals bet at once', const [
      'win_side',
      'win_draw',
      'win_goals',
    ], rounds: 1),
    TableMission.tagRun('Win over/under bets 5 matchdays in a row', 'win_goals', need: 5, rounds: 9),
  ];
}
