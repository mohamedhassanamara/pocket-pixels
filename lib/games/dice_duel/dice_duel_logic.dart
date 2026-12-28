import 'package:flutter/foundation.dart' show immutable;
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

enum DiceKind { small, big, anyDouble, anyTriple, total, triple, single }

/// One spot on the table. [n] is the total or the number it is about.
@immutable
class DiceSpot {
  const DiceSpot(this.kind, [this.n = 0]);

  final DiceKind kind;
  final int n;

  static const small = DiceSpot(DiceKind.small);
  static const big = DiceSpot(DiceKind.big);
  static const anyDouble = DiceSpot(DiceKind.anyDouble);
  static const anyTriple = DiceSpot(DiceKind.anyTriple);
  static final List<DiceSpot> totals = [for (var t = 4; t <= 17; t++) DiceSpot(DiceKind.total, t)];
  static final List<DiceSpot> singles = [for (var f = 1; f <= 6; f++) DiceSpot(DiceKind.single, f)];
  static final List<DiceSpot> triples = [for (var f = 1; f <= 6; f++) DiceSpot(DiceKind.triple, f)];
  static final List<DiceSpot> all = [small, big, anyDouble, anyTriple, ...totals, ...singles, ...triples];

  /// Total return in fifths of the bet for totals 4 to 10. 17 pays like 4,
  /// 16 like 5 and so on, because their chances are the same.
  static const List<int> _totalFifths = [340, 170, 100, 68, 48, 40, 38];
  static const doubleFifths = 11;
  static const anyTripleFifths = 170;
  static const tripleFifths = 1000;

  /// Total return of a single number that shows on 1, 2 or 3 dice.
  static const List<int> singlePays = [2, 3, 4];

  /// Small and Big pay even money less this many chips per started 25 bet.
  static const evenFeePer = 25;

  static int evenPayout(int bet) => bet * 2 - (bet + evenFeePer - 1) ~/ evenFeePer;

  int get _totalFifth => _totalFifths[n <= 10 ? n - 4 : 17 - n];

  /// Chips paid back for [bet] when [r] is rolled, 0 for a miss.
  int payout(DiceRoll r, int bet) => switch (kind) {
    DiceKind.small => r.total <= 10 && !r.isTriple ? evenPayout(bet) : 0,
    DiceKind.big => r.total >= 11 && !r.isTriple ? evenPayout(bet) : 0,
    DiceKind.anyDouble => r.isDouble ? bet * doubleFifths ~/ 5 : 0,
    DiceKind.anyTriple => r.isTriple ? bet * anyTripleFifths ~/ 5 : 0,
    DiceKind.total => r.total == n ? bet * _totalFifth ~/ 5 : 0,
    DiceKind.triple => r.isTriple && r.faces.first == n ? bet * tripleFifths ~/ 5 : 0,
    DiceKind.single => r.count(n) == 0 ? 0 : bet * singlePays[r.count(n) - 1],
  };

  /// Exact chance of getting anything back, over all 216 rolls.
  double get chance => DiceRoll.every.where((r) => payout(r, 10) > 0).length / DiceRoll.every.length;

  /// Exact share of [bet] paid back on average.
  double rtp(int bet) => DiceRoll.every.fold(0, (a, r) => a + payout(r, bet)) / (DiceRoll.every.length * bet);

  String get label => switch (kind) {
    DiceKind.small => 'Small',
    DiceKind.big => 'Big',
    DiceKind.anyDouble => 'Any double',
    DiceKind.anyTriple => 'Any triple',
    DiceKind.total => 'Total $n',
    DiceKind.triple => 'Triple $n',
    DiceKind.single => 'Number $n',
  };

  static String _x(int fifths) => fifths % 5 == 0 ? '${fifths ~/ 5}' : (fifths / 5).toStringAsFixed(1);

  /// Total return as a bare number, e.g. `7.6`.
  String get pays => switch (kind) {
    DiceKind.small || DiceKind.big => '1.9', // never less, see [evenPayout]
    DiceKind.anyDouble => _x(doubleFifths),
    DiceKind.anyTriple => _x(anyTripleFifths),
    DiceKind.total => _x(_totalFifth),
    DiceKind.triple => _x(tripleFifths),
    DiceKind.single => '${singlePays.first}-${singlePays.last}',
  };

  @override
  bool operator ==(Object other) => other is DiceSpot && other.kind == kind && other.n == n;

  @override
  int get hashCode => Object.hash(kind, n);
}

/// Three fair dice.
class DiceRoll {
  const DiceRoll(this.faces);

  factory DiceRoll.draw(SeededRng rng) => DiceRoll([for (var i = 0; i < 3; i++) rng.nextInt(6) + 1]);

  final List<int> faces;

  static final List<DiceRoll> every = [
    for (var a = 1; a <= 6; a++)
      for (var b = 1; b <= 6; b++)
        for (var c = 1; c <= 6; c++) DiceRoll([a, b, c]),
  ];

  int get total => faces[0] + faces[1] + faces[2];
  bool get isTriple => faces[0] == faces[1] && faces[1] == faces[2];

  /// Exactly two alike.
  bool get isDouble => !isTriple && (faces[0] == faces[1] || faces[1] == faces[2] || faces[0] == faces[2]);
  int count(int face) => faces.where((f) => f == face).length;

  /// Settles every bet on the table at once.
  RoundOutcome settle(Map<DiceSpot, int> bets) {
    final lines = [
      for (final e in bets.entries) BetLine(e.key.label, bet: e.value, payout: e.key.payout(this, e.value)),
    ];
    return RoundOutcome.of(
      lines,
      tags: {
        for (final s in bets.keys)
          if (s.payout(this, 10) > 0) ...{
            'win_${s.kind.name}',
            if (s.kind == DiceKind.single && count(s.n) >= 2) 'win_single_twice',
          },
      },
    );
  }
}

abstract final class DiceTables {
  static final List<TableMission> all = [
    TableMission.play('Roll the dice 10 times', rounds: 10),
    TableMission.count('Win 4 Small bets', 'win_small', need: 4, rounds: 12),
    TableMission.tagRun('Win 3 Big bets in a row', 'win_big', need: 3, rounds: 20),
    TableMission.count('Hit an exact total', 'win_total', need: 1, rounds: 12),
    TableMission.count('Win on a number that shows twice', 'win_single_twice', need: 1, rounds: 15),
    TableMission.collect('Win Small, Big and Any double', const ['win_small', 'win_big', 'win_anyDouble'], rounds: 5),
    TableMission.play('Roll the dice 20 times', rounds: 20),
    TableMission.count('Win 5 bets on Any double', 'win_anyDouble', need: 5, rounds: 12),
    TableMission.tagRun('Win 4 Small bets in a row', 'win_small', need: 4, rounds: 30),
    TableMission.count('Hit 2 exact totals', 'win_total', need: 2, rounds: 18),
    TableMission.collect('Win Small and an exact total', const ['win_small', 'win_total'], rounds: 10),
    TableMission.count('Win on a number that shows twice, 2 times', 'win_single_twice', need: 2, rounds: 25),
    TableMission.tagRun('Win Any double twice in a row', 'win_anyDouble', need: 2, rounds: 12),
    TableMission.count('Win 7 Big bets', 'win_big', need: 7, rounds: 14),
    TableMission.collect('Win Big, a double, a total and a single', const [
      'win_big',
      'win_anyDouble',
      'win_total',
      'win_single',
    ], rounds: 7),
  ];
}
