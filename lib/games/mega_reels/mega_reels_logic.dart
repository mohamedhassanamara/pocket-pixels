import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

/// Reel symbols. [pays] is for 3, 4 and 5 in a row from the left, in shares:
/// one share is the total bet divided by the number of lines.
enum MegaSymbol {
  clover('A', 'CLOVER', [4, 12, 40]),
  mushroom('B', 'MUSHROOM', [5, 15, 50]),
  fish('C', 'FISH', [8, 30, 100]),
  key('D', 'KEY', [14, 50, 150]),
  crown('E', 'CROWN', [24, 80, 300]),
  gem('F', 'GEM', [40, 150, 500]),
  rocket('G', 'ROCKET', [80, 300, 1000]),

  /// Stands for any symbol except the gift. Reels 2 to 5 only.
  wild('W', 'WILD', []),

  /// Counts anywhere. Never part of a line.
  scatter('S', 'GIFT', []);

  MegaSymbol(this.code, this.label, this.pays);

  final String code;
  final String label;
  final List<int> pays;

  static final List<MegaSymbol> paying = [
    for (final s in values)
      if (s.pays.isNotEmpty) s,
  ];
}

/// [count] of [symbol] along line number [line].
class LineWin {
  const LineWin(this.line, this.symbol, this.count, {required this.usesWild});

  final int line;
  final MegaSymbol symbol;
  final int count;
  final bool usesWild;

  int get shares => symbol.pays[count - 3];
}

/// One stop of all five reels.
class MegaSpin {
  const MegaSpin({required this.stops, required this.wins, required this.scatters, required this.payout});

  final List<int> stops;
  final List<LineWin> wins;
  final int scatters;

  /// Whole chips, including the gift prize of a paid spin.
  final int payout;
}

/// A paid spin with every free spin it started.
class MegaRound {
  const MegaRound({required this.lines, required this.base, required this.free, required this.outcome});

  final int lines;
  final MegaSpin base;
  final List<MegaSpin> free;
  final RoundOutcome outcome;
}

/// The whole machine: five reels of 20 stops, every stop equally likely.
abstract final class MegaModel {
  static const int reels = 5;
  static const int rows = 3;
  static const int stops = 20;
  static const List<int> lineOptions = [9, 15, 20];

  static const int freeSpins = 8;
  static const int freeMultiplier = 2;
  static const int scattersNeeded = 3;

  /// Gift prize for 3, 4 and 5 gifts, in total bets.
  static const List<int> scatterPays = [2, 5, 20];

  static final List<List<MegaSymbol>> strips = [
    _strip('ABCDAEBSCAFBDACBGDEB'),
    _strip('ACBDWAEBCFASBDCAGBEF'),
    _strip('BADCAFBWDACEBSAGBCDE'),
    _strip('CABEDAGBWACFBDASCBEA'),
    _strip('DBACFAEBWCBAGDSABCAB'),
  ];

  static List<MegaSymbol> _strip(String s) => [
    for (final c in s.split('')) MegaSymbol.values.firstWhere((x) => x.code == c),
  ];

  /// Row (0 = top) of every line on each reel. A machine with N lines uses
  /// the first N.
  static const List<List<int>> paylines = [
    [1, 1, 1, 1, 1], [0, 0, 0, 0, 0], [2, 2, 2, 2, 2], //
    [0, 1, 2, 1, 0], [2, 1, 0, 1, 2], [1, 0, 0, 0, 1],
    [1, 2, 2, 2, 1], [0, 0, 1, 2, 2], [2, 2, 1, 0, 0],
    [1, 0, 1, 2, 1], [1, 2, 1, 0, 1], [0, 1, 1, 1, 0],
    [2, 1, 1, 1, 2], [0, 1, 0, 1, 0], [2, 1, 2, 1, 2],
    [1, 1, 0, 1, 1], [1, 1, 2, 1, 1], [0, 0, 2, 0, 0],
    [2, 2, 0, 2, 2], [0, 2, 2, 2, 0],
  ];

  /// The symbol in [row] when [stop] rests in the middle row.
  static MegaSymbol at(int reel, int stop, int row) => strips[reel][(stop + row - 1) % stops];

  /// Line prizes of one spin: all shares are added up, turned into chips and
  /// rounded down once.
  static int linePayout(int shares, {required int lines, required int bet, int multiplier = 1}) =>
      shares * multiplier * bet ~/ lines;

  static List<LineWin> lineWins(List<int> s, int lines) {
    final wins = <LineWin>[];
    for (var l = 0; l < lines; l++) {
      final rows = paylines[l];
      final first = at(0, s[0], rows[0]);
      if (first.pays.isEmpty) continue;
      var count = 1;
      var wild = false;
      while (count < reels) {
        final next = at(count, s[count], rows[count]);
        if (next != first && next != MegaSymbol.wild) break;
        if (next == MegaSymbol.wild) wild = true;
        count++;
      }
      if (count >= 3) wins.add(LineWin(l, first, count, usesWild: wild));
    }
    return wins;
  }

  static int scattersIn(List<int> s) {
    var n = 0;
    for (var reel = 0; reel < reels; reel++) {
      for (var row = 0; row < rows; row++) {
        if (at(reel, s[reel], row) == MegaSymbol.scatter) n++;
      }
    }
    return n;
  }

  static MegaSpin settle(List<int> s, {required int lines, required int bet, bool free = false}) {
    final wins = lineWins(s, lines);
    final gifts = scattersIn(s);
    final shares = wins.fold(0, (a, w) => a + w.shares);
    var payout = linePayout(shares, lines: lines, bet: bet, multiplier: free ? freeMultiplier : 1);
    // Gifts do nothing during free spins: no prize and no further spins.
    if (!free && gifts >= scattersNeeded) payout += bet * scatterPays[gifts - scattersNeeded];
    return MegaSpin(stops: s, wins: wins, scatters: gifts, payout: payout);
  }

  static List<int> _draw(SeededRng rng) => [for (var i = 0; i < reels; i++) rng.nextInt(stops)];

  /// Draws a complete round, with all free spins, before anything moves.
  static MegaRound draw(SeededRng rng, {required int lines, required int bet}) {
    final base = settle(_draw(rng), lines: lines, bet: bet);
    final triggered = base.scatters >= scattersNeeded;
    final free = [
      if (triggered)
        for (var i = 0; i < freeSpins; i++) settle(_draw(rng), lines: lines, bet: bet, free: true),
    ];
    final all = [base, ...free];
    return MegaRound(
      lines: lines,
      base: base,
      free: free,
      outcome: RoundOutcome(
        bet: bet,
        payout: all.fold(0, (a, s) => a + s.payout),
        tags: {
          if (triggered) 'free',
          if (all.any((s) => s.wins.any((w) => w.usesWild))) 'wild',
          if (all.any((s) => s.wins.any((w) => w.count >= 4))) 'four',
        },
      ),
    );
  }
}
