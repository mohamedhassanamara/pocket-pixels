import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

/// Reel symbols. [triple] is what three on the line pay, in whole bets.
enum SlotSymbol {
  cherry('C', 'CHERRY', 5),
  lemon('L', 'LEMON', 10),
  plum('P', 'PLUM', 15),
  bell('B', 'BELL', 30),
  star('S', 'STAR', 75),
  seven('7', 'SEVEN', 300);

  SlotSymbol(this.code, this.label, this.triple);

  final String code;
  final String label;
  final int triple;
}

/// What the middle row pays.
enum SlotWin { none, twoCherries, triple }

/// One finished spin: which stop of each reel rests on the line.
class SlotSpin {
  const SlotSpin(this.stops, this.outcome);

  final List<int> stops;
  final RoundOutcome outcome;
}

/// The whole machine: three reels of 20 stops, every stop equally likely.
/// Everything shown or published is derived from [strips].
abstract final class SlotModel {
  static const int stops = 20;
  static const int twoCherryPay = 2;

  static final List<List<SlotSymbol>> strips = [
    _strip('CLPCBLCSPCLBCPS7CPLB'),
    _strip('LCPBCLCPSCLPCB7CPSLB'),
    _strip('PCBLCSCPLCBPC7LCSPBL'),
  ];

  static List<SlotSymbol> _strip(String s) => [
    for (final c in s.split('')) SlotSymbol.values.firstWhere((x) => x.code == c),
  ];

  /// The symbol [row] places below the line (-1 is above it).
  static SlotSymbol at(int reel, int stop, [int row = 0]) => strips[reel][(stop + row) % stops];

  static List<SlotSymbol> line(List<int> s) => [for (var r = 0; r < 3; r++) at(r, s[r])];

  static SlotWin winOf(List<SlotSymbol> line) {
    if (line[0] == line[1] && line[1] == line[2]) return SlotWin.triple;
    return line.where((s) => s == SlotSymbol.cherry).length == 2 ? SlotWin.twoCherries : SlotWin.none;
  }

  /// Payout in whole bets, so every bet size has the same RTP.
  static int multiplier(List<SlotSymbol> line) => switch (winOf(line)) {
    SlotWin.triple => line[0].triple,
    SlotWin.twoCherries => twoCherryPay,
    SlotWin.none => 0,
  };

  /// Draws three independent, uniform stops.
  static SlotSpin spin(SeededRng rng, int bet) => settle([for (var r = 0; r < 3; r++) rng.nextInt(stops)], bet);

  static SlotSpin settle(List<int> stops, int bet) {
    final l = line(stops);
    final win = winOf(l);
    return SlotSpin(
      stops,
      RoundOutcome(
        bet: bet,
        payout: bet * multiplier(l),
        tags: {
          if (win == SlotWin.triple) 'triple',
          if (win != SlotWin.none && l.where((s) => s == SlotSymbol.cherry).length >= 2) 'cherries',
        },
      ),
    );
  }

  /// Exact chance of three [s] on the line.
  static double tripleChance(SlotSymbol s) {
    var ways = 1;
    for (final strip in strips) {
      ways *= strip.where((x) => x == s).length;
    }
    return ways / _total;
  }

  static const int _total = stops * stops * stops;

  /// Chance of each multiplier, by going through all 8,000 results.
  static final Map<int, double> distribution = () {
    final ways = <int, int>{};
    for (var i = 0; i < _total; i++) {
      final m = multiplier(line([i % stops, i ~/ stops % stops, i ~/ (stops * stops)]));
      ways[m] = (ways[m] ?? 0) + 1;
    }
    return {for (final e in ways.entries) e.key: e.value / _total};
  }();

  static final double rtp = distribution.entries.fold(0, (a, e) => a + e.key * e.value);
}
