import 'dart:typed_data';

import 'package:pocket_pixels/games/mega_reels/mega_reels_logic.dart';

/// Exact odds, worked out from the strips, lines and pays in [MegaModel].
///
/// Expected values add up, so a round splits into three parts:
/// line prizes of the paid spin + gift prizes + chance of the bonus x 8 x line
/// prizes of one free spin. Rounding happens once per spin on the sum of all
/// lines, so line prizes need the full distribution of that sum.
abstract final class MegaOdds {
  static const int _total = MegaModel.stops * MegaModel.stops * MegaModel.stops * MegaModel.stops * MegaModel.stops;

  static final Map<int, Map<int, int>> _cache = {};

  /// Total line shares of one spin -> number of the 3,200,000 reel positions.
  static Map<int, int> shareWays(int lines) => _cache.putIfAbsent(lines, () => _count(lines));

  /// Walks the reels left to right, dropping lines that broke. Once no line is
  /// left, all remaining positions give the same sum and are counted at once.
  static Map<int, int> _count(int lines) {
    final ways = <int, int>{};
    final wild = MegaSymbol.wild.index;
    final window = [
      for (var r = 0; r < MegaModel.reels; r++)
        Uint8List.fromList([
          for (var s = 0; s < MegaModel.stops; s++)
            for (var row = 0; row < MegaModel.rows; row++) MegaModel.at(r, s, row).index,
        ]),
    ];
    final liveLine = [for (var r = 0; r <= MegaModel.reels; r++) Uint8List(lines)];
    final liveSymbol = [for (var r = 0; r <= MegaModel.reels; r++) Uint8List(lines)];
    final pays = [for (final s in MegaSymbol.values) s.pays];

    void walk(int reel, int live, int shares, int rest) {
      if (live == 0 || reel == MegaModel.reels) {
        var sum = shares;
        for (var i = 0; i < live; i++) {
          sum += pays[liveSymbol[reel][i]][2];
        }
        ways[sum] = (ways[sum] ?? 0) + rest;
        return;
      }
      for (var stop = 0; stop < MegaModel.stops; stop++) {
        var kept = 0;
        var sum = shares;
        for (var i = 0; i < live; i++) {
          final line = liveLine[reel][i];
          final symbol = liveSymbol[reel][i];
          final here = window[reel][stop * MegaModel.rows + MegaModel.paylines[line][reel]];
          if (here == symbol || here == wild) {
            liveLine[reel + 1][kept] = line;
            liveSymbol[reel + 1][kept] = symbol;
            kept++;
          } else if (reel >= 3) {
            sum += pays[symbol][reel - 3];
          }
        }
        walk(reel + 1, kept, sum, rest ~/ MegaModel.stops);
      }
    }

    for (var stop = 0; stop < MegaModel.stops; stop++) {
      var live = 0;
      for (var line = 0; line < lines; line++) {
        final first = window[0][stop * MegaModel.rows + MegaModel.paylines[line][0]];
        if (pays[first].isEmpty) continue;
        liveLine[1][live] = line;
        liveSymbol[1][live] = first;
        live++;
      }
      walk(1, live, 0, _total ~/ MegaModel.stops);
    }
    return ways;
  }

  /// Expected line prize of one spin as a share of the bet, after rounding.
  static double lineReturn(int lines, int bet, {bool free = false}) {
    var chips = 0;
    for (final MapEntry(key: shares, value: n) in shareWays(lines).entries) {
      chips +=
          n * MegaModel.linePayout(shares, lines: lines, bet: bet, multiplier: free ? MegaModel.freeMultiplier : 1);
    }
    return chips / (_total * bet);
  }

  /// Chance that at least one line pays on a spin.
  static double anyLineChance(int lines) => 1 - (shareWays(lines)[0] ?? 0) / _total;

  /// Chance of exactly 0, 1, .. gifts in view; reels are independent.
  static final List<double> scatterChances = () {
    var dist = <double>[1];
    for (var r = 0; r < MegaModel.reels; r++) {
      final next = List.filled(dist.length + MegaModel.rows, 0.toDouble());
      for (var s = 0; s < MegaModel.stops; s++) {
        final n = [for (var row = 0; row < MegaModel.rows; row++) MegaModel.at(r, s, row)]
            .where((x) => x == MegaSymbol.scatter)
            .length;
        for (var i = 0; i < dist.length; i++) {
          next[i + n] += dist[i] / MegaModel.stops;
        }
      }
      dist = next;
    }
    return dist.sublist(0, MegaModel.reels + 1);
  }();

  static final double freeChance = scatterChances.skip(MegaModel.scattersNeeded).fold(0, (a, p) => a + p);

  static final double scatterReturn = () {
    var sum = 0.0;
    for (var i = 0; i < MegaModel.scatterPays.length; i++) {
      sum += scatterChances[MegaModel.scattersNeeded + i] * MegaModel.scatterPays[i];
    }
    return sum;
  }();

  static double rtp(int lines, int bet) =>
      lineReturn(lines, bet) + scatterReturn + freeChance * MegaModel.freeSpins * lineReturn(lines, bet, free: true);

  /// Chance that one given line shows exactly [count] of [symbol]. The same
  /// for every line because every stop is equally likely.
  static double lineChance(MegaSymbol symbol, int count) {
    double share(int reel) =>
        MegaModel.strips[reel].where((x) => x == symbol || x == MegaSymbol.wild).length / MegaModel.stops;
    var p = 1.0;
    for (var r = 0; r < count; r++) {
      p *= share(r);
    }
    return count < MegaModel.reels ? p * (1 - share(count)) : p;
  }
}
