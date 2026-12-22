import 'dart:math' as math;

import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

const int derbyHorses = 6;

enum DerbyBet {
  win('WIN', 'Finish 1st', 1),
  place('PLACE', 'Finish top 2', 2),
  show('SHOW', 'Finish top 3', 3);

  DerbyBet(this.label, this.rule, this.places);

  final String label;
  final String rule;

  /// The bet pays when the horse finishes in the first [places].
  final int places;
}

/// The Plackett-Luce race model: first place goes to a horse with chance
/// `strength / total`, then the same among the horses left, and so on.
abstract final class DerbyModel {
  /// Exact chance of each horse to finish in the first 1, 2 and 3 places,
  /// indexed by `DerbyBet.index` then horse. Sums over all ordered podiums.
  static List<List<double>> chances(List<double> strengths) {
    final n = strengths.length;
    final total = strengths.fold<double>(0, (a, b) => a + b);
    final win = List<double>.filled(n, 0);
    final place = List<double>.filled(n, 0);
    final show = List<double>.filled(n, 0);
    for (var a = 0; a < n; a++) {
      final pa = strengths[a] / total;
      win[a] += pa;
      place[a] += pa;
      show[a] += pa;
      for (var b = 0; b < n; b++) {
        if (b == a) continue;
        final pb = pa * strengths[b] / (total - strengths[a]);
        place[b] += pb;
        show[b] += pb;
        for (var c = 0; c < n; c++) {
          if (c == a || c == b) continue;
          show[c] += pb * strengths[c] / (total - strengths[a] - strengths[b]);
        }
      }
    }
    return [win, place, show];
  }

  /// Draws a full finishing order: horse indices, first to last.
  static List<int> drawOrder(List<double> strengths, SeededRng rng) {
    final left = [for (var i = 0; i < strengths.length; i++) i];
    final order = <int>[];
    while (left.length > 1) {
      var total = 0.0;
      for (final h in left) {
        total += strengths[h];
      }
      var r = rng.nextDouble() * total;
      var at = 0;
      while (at < left.length - 1 && r >= strengths[left[at]]) {
        r -= strengths[left[at]];
        at++;
      }
      order.add(left.removeAt(at));
    }
    return order..add(left.single);
  }
}

/// Six horses with their real chances and the payouts made from them.
class DerbyField {
  DerbyField._(this.names, this._strengths, this.chances, this._fifths, this.form);

  /// Draws strengths until every bet in the field pays back 90-97%. This
  /// happens before any bet is placed and never looks at the player.
  factory DerbyField.generate(SeededRng rng) {
    while (true) {
      final strengths = [for (var i = 0; i < derbyHorses; i++) math.exp(rng.nextDouble() * _spread)];
      final chances = DerbyModel.chances(strengths);
      final fifths = _price(chances);
      if (fifths == null || fifths[0].reduce(math.max) < outsiderFifths) continue;
      final form = [for (var i = 0; i < derbyHorses; i++) <int>[]];
      for (var run = 0; run < formRuns; run++) {
        final order = DerbyModel.drawOrder(strengths, rng);
        for (var p = 0; p < order.length; p++) {
          form[order[p]].add(p + 1);
        }
      }
      return DerbyField._(rng.sample(_names, derbyHorses), strengths, chances, fifths, form);
    }
  }

  static const minRtp = 0.90;
  static const maxRtp = 0.97;
  static const formRuns = 3;

  /// Total return of a 6/1 horse in fifths: 7 times the bet.
  static const outsiderFifths = 35;
  static const _spread = 2.0;

  final List<String> names;
  final List<double> _strengths;

  /// Real chances, indexed by `DerbyBet.index` then horse.
  final List<List<double>> chances;

  /// Total returns in fifths of the bet, so 10, 25 and 50 all pay whole chips.
  final List<List<int>> _fifths;

  /// Finishing places of each horse in practice runs of this same field.
  final List<List<int>> form;

  /// The largest payout per bet that keeps RTP at or under [maxRtp]; null if
  /// that leaves any bet under [minRtp] or paying no profit.
  static List<List<int>>? _price(List<List<double>> chances) {
    final out = <List<int>>[];
    for (final row in chances) {
      final prices = <int>[];
      for (final p in row) {
        final f = (maxRtp / p * 5 + 1e-9).floor();
        if (f <= 5 || p * f / 5 < minRtp) return null;
        prices.add(f);
      }
      out.add(prices);
    }
    return out;
  }

  double chance(DerbyBet type, int horse) => chances[type.index][horse];
  int fifths(DerbyBet type, int horse) => _fifths[type.index][horse];
  int pays(DerbyBet type, int horse, int bet) => bet * fifths(type, horse) ~/ 5;
  double rtp(DerbyBet type, int horse, int bet) => chance(type, horse) * pays(type, horse, bet) / bet;

  /// Profit per chip bet, as in `6.2/1`.
  String oddsText(DerbyBet type, int horse) {
    final profit = fifths(type, horse) - 5;
    return profit % 5 == 0 ? '${profit ~/ 5}/1' : '${(profit / 5).toStringAsFixed(1)}/1';
  }

  /// True for win odds of 6/1 or longer.
  bool isOutsider(int horse) => fifths(DerbyBet.win, horse) >= outsiderFifths;

  List<int> drawOrder(SeededRng rng) => DerbyModel.drawOrder(_strengths, rng);

  RoundOutcome outcome(DerbyBet type, int horse, int bet, List<int> order) {
    final hit = order.indexOf(horse) < type.places;
    return RoundOutcome(
      bet: bet,
      payout: hit ? pays(type, horse, bet) : 0,
      tags: {if (hit) 'won_${type.name}', if (hit && type == DerbyBet.win && isOutsider(horse)) 'won_outsider'},
    );
  }

  static const _names = [
    'Sir Naps',
    'Oat Boat',
    'Mild Rage',
    'Soggy Hat',
    'Jam Engine',
    'Odd Sock',
    'Late Again',
    'Gravy Jet',
    'Tax Season',
    'Moon Spoon',
    'Left Shoe',
    'Disco Shed',
    'Mop Bucket',
    'Pie Chart',
    'Turbo Tea',
    'Hay Maybe',
    'Wobble On',
    'Big Sneeze',
    'Plan C',
    'Carrot Tax',
    'Bus Stop',
    'Beanstorm',
    'Nap Queen',
    'Lost Keys',
  ];
}

abstract final class DerbyTables {
  static final List<TableMission> all = [
    TableMission.play('Bet on 3 races', rounds: 3),
    TableMission.count('Win a WIN bet', 'won_win', need: 1, rounds: 4),
    TableMission.count('Win 2 PLACE bets', 'won_place', need: 2, rounds: 4),
    TableMission.count('Win 3 SHOW bets', 'won_show', need: 3, rounds: 4),
    TableMission.collect('Win a WIN, a PLACE and a SHOW bet', [
      for (final b in DerbyBet.values) 'won_${b.name}',
    ], rounds: 7),
    TableMission.count('Win a WIN bet at 6/1 or longer', 'won_outsider', need: 1, rounds: 7),
    TableMission.play('Bet on 6 races', rounds: 6),
    TableMission.count('Win 2 WIN bets', 'won_win', need: 2, rounds: 6),
    TableMission.tagRun('Win 3 SHOW bets in a row', 'won_show', need: 3, rounds: 6),
    TableMission.count('Win 4 PLACE bets', 'won_place', need: 4, rounds: 7),
    TableMission.wins('Finish ahead on 5 races', need: 5, rounds: 8),
    TableMission.tagRun('Win 2 WIN bets in a row', 'won_win', need: 2, rounds: 8),
    TableMission.collect('Win a WIN, a PLACE and a SHOW bet in 5 races', [
      for (final b in DerbyBet.values) 'won_${b.name}',
    ], rounds: 5),
    TableMission.count('Win 6 SHOW bets', 'won_show', need: 6, rounds: 8),
    TableMission.count('Win 2 WIN bets at 6/1 or longer', 'won_outsider', need: 2, rounds: 14),
  ];
}
