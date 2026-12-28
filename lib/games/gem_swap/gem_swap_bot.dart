import 'dart:math' as math;

import 'package:pocket_pixels/games/gem_swap/gem_swap_logic.dart';

/// A quick, simple player: always takes the swap that helps the goal most
/// right now. The generator lets it play every new level a few times, so each
/// level gets a move limit that fits its own board.
abstract final class GemBot {
  /// The best swap for [goals] (kinds still wanted) on [k], or null.
  static (int, int)? choose(List<int> k, List<bool> ice, Set<int> goals) {
    (int, int)? best;
    var bestValue = -1.0;
    for (var a = 0; a < k.length; a++) {
      for (var way = 0; way < 2; way++) {
        final b = way == 0 ? a + 1 : a + kGemSide;
        if (b >= k.length || way == 0 && b % kGemSide == 0 || k[a] == k[b]) continue;
        final t = k[a];
        k[a] = k[b];
        k[b] = t;
        final v = _value(k, ice, goals, a) + _value(k, ice, goals, b);
        k[b] = k[a];
        k[a] = t;
        if (v > bestValue && v > 0) {
          bestValue = v;
          best = (a, b);
        }
      }
    }
    return best;
  }

  /// What the match through [i] is worth, 0 without one.
  static double _value(List<int> k, List<bool> ice, Set<int> goals, int i) {
    final kind = k[i];
    if (kind == Gem.acornKind) return 0;
    final x = i % kGemSide;
    final y = i ~/ kGemSide;
    var x0 = x;
    var x1 = x;
    var y0 = y;
    var y1 = y;
    while (x0 > 0 && k[i - x + x0 - 1] == kind) {
      x0--;
    }
    while (x1 < kGemSide - 1 && k[i - x + x1 + 1] == kind) {
      x1++;
    }
    while (y0 > 0 && k[(y0 - 1) * kGemSide + x] == kind) {
      y0--;
    }
    while (y1 < kGemSide - 1 && k[(y1 + 1) * kGemSide + x] == kind) {
      y1++;
    }
    final wide = x1 - x0 >= 2;
    final tall = y1 - y0 >= 2;
    if (!wide && !tall) return 0;
    var v = 0.0;
    var cells = 0;
    void take(int c) {
      cells++;
      v += goals.contains(kind) ? 1.2 : 0.1;
      if (ice[c]) v += 3;
      // Every acorn above comes down one.
      for (var up = c - kGemSide; up >= 0; up -= kGemSide) {
        if (k[up] == Gem.acornKind) v += 2.5;
      }
    }

    if (wide) {
      for (var n = x0; n <= x1; n++) {
        take(y * kGemSide + n);
      }
    }
    if (tall) {
      for (var n = y0; n <= y1; n++) {
        if (n != y || !wide) take(n * kGemSide + x);
      }
    }
    return cells > 3 ? v + 1.5 : v;
  }

  /// Moves it takes to reach the goal of [level], at most [cap].
  static int play(GemLevel level, {int cap = 50}) {
    final g = GemBoard(level);
    while (g.phase != GemPhase.won && g.phase != GemPhase.lost) {
      if (g.phase == GemPhase.idle) {
        if (level.moves - g.movesLeft >= cap) return cap;
        final goals = {
          for (final e in g.left.entries)
            if (e.value > 0) e.key,
        };
        final (a, b) = choose(g.kinds, g.ice, goals)!;
        g.swap(a, b);
      }
      g.update(20);
    }
    return level.moves - g.movesLeft;
  }

  /// Moves needed in [tries] games with different gems falling in, rising.
  static List<int> measure(GemLevel level, int tries) {
    final out = [for (var n = 0; n < tries; n++) play(level.withMoves(1000, seed: level.seed + n * 7919))];
    return out..sort();
  }

  /// A limit for a level of [difficulty]: 1.4 times what the bot needs at the
  /// start, 0.78 times at the end. Lucky and hopeless games weigh little, and
  /// acorns and boards with six colours always get enough time.
  static int limit(GemLevel level, double difficulty) {
    final need = measure(level, 5);
    final middle = [(need[1] + need[2] + need[3]) / 3, need[2] * 1.25, 46.0].reduce(math.min);
    final least = 8 + 5 * level.acorns + (level.kinds > 5 ? 16 : 0);
    return math.max(least, (middle * math.max(0.78, 1.4 - 0.65 * difficulty)).round() + 1);
  }
}
