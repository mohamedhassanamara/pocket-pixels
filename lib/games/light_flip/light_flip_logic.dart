import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class LightFlipLevel {
  const LightFlipLevel({
    required this.size,
    required this.lights,
    required this.scramble,
    required this.optimal,
    this.corners = false,
  });

  /// Whether a press flips the four corners instead of the four sides.
  final bool corners;

  final int size;

  /// Lit state per cell, row-major.
  final List<bool> lights;

  /// The presses applied to the solved board to create this level.
  final List<int> scramble;

  /// Minimum number of presses that clears the board.
  final int optimal;
}

/// Solves lights-out boards over GF(2) with bitmask Gaussian elimination.
abstract final class LightFlipSolver {
  /// Bitmask of the cells toggled by pressing [i]: itself and its orthogonal
  /// neighbours, or the diagonal ones with [corners].
  static int pressMask(int size, int i, {bool corners = false}) {
    final r = i ~/ size;
    final c = i % size;
    var m = 1 << i;
    if (corners) {
      for (final (dr, dc) in const [(-1, -1), (-1, 1), (1, -1), (1, 1)]) {
        final (y, x) = (r + dr, c + dc);
        if (y >= 0 && x >= 0 && y < size && x < size) m |= 1 << (y * size + x);
      }
      return m;
    }
    if (r > 0) m |= 1 << (i - size);
    if (r < size - 1) m |= 1 << (i + size);
    if (c > 0) m |= 1 << (i - 1);
    if (c < size - 1) m |= 1 << (i + 1);
    return m;
  }

  static int popCount(int v) {
    var n = 0;
    var x = v;
    while (x != 0) {
      x &= x - 1;
      n++;
    }
    return n;
  }

  /// A minimum-press solution (cell indices), or null if the board is unsolvable.
  static List<int>? solve(int size, List<bool> lights, {bool corners = false}) {
    final n = size * size;
    final rhs = 1 << n;
    // The press matrix is symmetric, so row i is also pressMask(i).
    final rows = [for (var i = 0; i < n; i++) pressMask(size, i, corners: corners) | (lights[i] ? rhs : 0)];
    final pivotCols = <int>[];
    final free = <int>[];
    var r = 0;
    for (var col = 0; col < n; col++) {
      final bit = 1 << col;
      var p = r;
      while (p < n && rows[p] & bit == 0) {
        p++;
      }
      if (p == n) {
        free.add(col);
        continue;
      }
      final t = rows[p];
      rows[p] = rows[r];
      rows[r] = t;
      for (var q = 0; q < n; q++) {
        if (q != r && rows[q] & bit != 0) rows[q] ^= rows[r];
      }
      pivotCols.add(col);
      r++;
    }
    for (var q = r; q < n; q++) {
      if (rows[q] & rhs != 0) return null;
    }
    var particular = 0;
    for (var k = 0; k < r; k++) {
      if (rows[k] & rhs != 0) particular |= 1 << pivotCols[k];
    }
    final basis = <int>[];
    for (final f in free) {
      var v = 1 << f;
      for (var k = 0; k < r; k++) {
        if (rows[k] & (1 << f) != 0) v |= 1 << pivotCols[k];
      }
      basis.add(v);
    }
    var best = particular;
    var bestCount = popCount(particular);
    for (var combo = 1; combo < (1 << basis.length); combo++) {
      var x = particular;
      for (var b = 0; b < basis.length; b++) {
        if (combo & (1 << b) != 0) x ^= basis[b];
      }
      final c = popCount(x);
      if (c < bestCount) {
        best = x;
        bestCount = c;
      }
    }
    return [
      for (var i = 0; i < n; i++)
        if (best & (1 << i) != 0) i,
    ];
  }
}

abstract final class LightFlipGenerator {
  /// 3x3 → 4x4 → 5x5 → 6x6 over the 30 levels.
  static int sizeFor(int level) {
    if (level < 2) return 3;
    if (level < 12) return 4;
    if (level < 24) return 5;
    return 6;
  }

  static (int first, int last) _band(int size) => switch (size) {
    3 => (0, 1),
    4 => (2, 11),
    5 => (12, 23),
    _ => (24, 29),
  };

  /// Number of scramble presses: rises within each size band.
  static int pressesFor(int level) {
    final size = sizeFor(level);
    final (first, last) = _band(size);
    final t = (level - first) / (last - first);
    final (lo, hi) = switch (size) {
      3 => (2, 4),
      4 => (3, 6),
      5 => (5, 9),
      _ => (7, 11),
    };
    return (lo + (hi - lo) * t).round().clamp(2, 14);
  }

  static LightFlipLevel generate(LevelConfig config) {
    final level = config.tier;
    final corners = config.has(LevelModifier.reverse);
    final size = sizeFor(level);
    final k = pressesFor(level);
    final rng = SeededRng(config.seed);
    final cells = List.generate(size * size, (i) => i);
    LightFlipLevel? fallback;
    for (var attempt = 0; attempt < 20 || fallback == null; attempt++) {
      final presses = rng.sample(cells, k)..sort();
      final lights = List.filled(size * size, false);
      for (final p in presses) {
        toggle(size, lights, p, corners: corners);
      }
      if (!lights.contains(true)) continue;
      final optimal = LightFlipSolver.solve(size, lights, corners: corners)!.length;
      final lvl = LightFlipLevel(size: size, lights: lights, scramble: presses, optimal: optimal, corners: corners);
      // Prefer scrambles that are already minimal so the par matches the intent.
      if (optimal == k) return lvl;
      if (fallback == null || optimal > fallback.optimal) fallback = lvl;
    }
    return fallback;
  }

  static void toggle(int size, List<bool> lights, int i, {bool corners = false}) {
    final m = LightFlipSolver.pressMask(size, i, corners: corners);
    for (var j = 0; j < lights.length; j++) {
      if (m & (1 << j) != 0) lights[j] = !lights[j];
    }
  }
}

/// Pure rules for one Light Flip board.
class LightFlipLogic {
  LightFlipLogic(this.level) : lights = [...level.lights];

  final LightFlipLevel level;
  final List<bool> lights;
  int moves = 0;

  int get size => level.size;
  int get litCount => lights.where((l) => l).length;
  bool get solved => !lights.contains(true);

  /// Presses cell [i]; returns false if ignored.
  bool press(int i) {
    if (solved || i < 0 || i >= lights.length) return false;
    LightFlipGenerator.toggle(size, lights, i, corners: level.corners);
    moves++;
    return true;
  }

  /// Cells affected by pressing [i].
  List<int> affected(int i) {
    final m = LightFlipSolver.pressMask(size, i, corners: level.corners);
    return [
      for (var j = 0; j < lights.length; j++)
        if (m & (1 << j) != 0) j,
    ];
  }

  static int twoStarSlack(int optimal) => optimal ~/ 2 < 3 ? 3 : optimal ~/ 2;

  /// 3 stars at par, 2 within a small slack, else 1.
  static int stars(int moves, int optimal) => starsLowerBetter(moves, optimal, optimal + twoStarSlack(optimal));

  static int score(int moves, int optimal, Duration time) =>
      (optimal * 100 - (moves - optimal) * 20 - time.inSeconds).clamp(10, 99999);
}
