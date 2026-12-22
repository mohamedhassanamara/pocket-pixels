import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// The glass, in art pixels.
const double kGlassLeft = 10;
const double kGlassRight = 170;
const double kGlassTop = 34;
const double kGlassBottom = 286;

/// Radius of a drop holding [size] units of water.
double dropRadius(int size) => 3.5 + 2.1 * math.sqrt(size);

class RainDrop {
  RainDrop(this.x, this.y, this.size);

  double x;
  double y;
  int size;

  /// The ring it fills, once it holds exactly the right amount.
  RainRing? ring;

  double get radius => dropRadius(size);
}

/// A chalk ring on the glass asking for [size] units of water.
class RainRing {
  RainRing(this.x, this.y, this.size);

  final double x;
  final double y;
  final int size;
  bool full = false;

  double get radius => dropRadius(size) + 3;
}

class RainLevel {
  const RainLevel(this.rings, this.drops);

  /// (x, y, size)
  final List<(double, double, int)> rings;
  final List<(double, double, int)> drops;
}

abstract final class RainWindowGenerator {
  /// Ring arrangements on a 0-100 field, by number of rings.
  static const Map<int, List<List<(int, int)>>> patterns = {
    2: [
      [(25, 40), (75, 40)],
      [(30, 20), (70, 62)],
    ],
    3: [
      [(50, 14), (20, 62), (80, 62)],
      [(16, 26), (50, 48), (84, 26)],
      [(18, 14), (50, 40), (82, 66)],
    ],
    4: [
      [(50, 8), (82, 38), (50, 68), (18, 38)],
      [(20, 14), (80, 14), (20, 62), (80, 62)],
      [(14, 50), (38, 20), (62, 20), (86, 50)],
    ],
    5: [
      [(24, 12), (76, 12), (50, 36), (20, 64), (80, 64)], // a five
      [(26, 14), (74, 14), (14, 48), (50, 70), (86, 48)], // a smile
      [(50, 6), (18, 32), (82, 32), (32, 70), (68, 70)], // a ring of five
    ],
    6: [
      [(28, 10), (72, 10), (10, 38), (90, 38), (30, 68), (70, 68)],
      [(50, 6), (30, 36), (70, 36), (10, 68), (50, 68), (90, 68)], // a pyramid
      [(16, 12), (50, 26), (84, 12), (16, 56), (50, 72), (84, 56)],
    ],
    7: [
      [(28, 10), (72, 10), (50, 26), (10, 36), (90, 36), (28, 62), (72, 62)],
      [(50, 38), (50, 4), (86, 22), (86, 56), (50, 74), (14, 56), (14, 22)], // a flower
      [(24, 6), (76, 6), (8, 32), (50, 28), (92, 32), (26, 60), (74, 60)],
    ],
  };

  static int ringsFor(int tier) => 2 + (tier ~/ 5).clamp(0, 5);

  static RainLevel generate(LevelConfig c) {
    final rng = SeededRng(c.seed);
    final count = ringsFor(c.tier);
    // Drawn arrangements first; from World 2 on two of three are new ones.
    final options = patterns[count]!;
    final drawn = c.levelIndex >= 20 && rng.chance(0.67) ? _arrange(rng, count) : null;
    final pattern = drawn ?? options[c.levelIndex % options.length];
    final flip = drawn == null && c.levelIndex >= 20 && rng.chance(0.5);
    final big = c.lerpInt(2, 4).clamp(2, 5);
    final sizes = [for (var i = 0; i < count; i++) rng.range(i == 0 ? 2 : 1, big)];
    final rings = [
      for (var i = 0; i < count; i++)
        (24.0 + (flip ? 100 - pattern[i].$1 : pattern[i].$1) * 1.32, kGlassTop + 26 + pattern[i].$2 * 1.75, sizes[i]),
    ];
    // Every ring's water is split into drops, so the total always fits.
    final bits = <int>[];
    for (final s in sizes) {
      var left = s;
      while (left > 0) {
        final bit = math.min(left, rng.range(1, left == s && s > 1 ? s - 1 : math.max(1, left)));
        bits.add(bit);
        left -= bit;
      }
    }
    rng.shuffle(bits);
    final spots = <(double, double)>[];
    var tries = 0;
    while (spots.length < bits.length) {
      final x = kGlassLeft + 12 + rng.nextDouble() * (kGlassRight - kGlassLeft - 24);
      final y = kGlassTop + 12 + rng.nextDouble() * (kGlassBottom - kGlassTop - 24);
      final need = tries++ < 400 ? 22 : 15;
      bool far((double, double) p, double d) => (p.$1 - x) * (p.$1 - x) + (p.$2 - y) * (p.$2 - y) > d * d;
      if (rings.every((r) => far((r.$1, r.$2), need.toDouble() + 2)) && spots.every((s) => far(s, need.toDouble()))) {
        spots.add((x.roundToDouble(), y.roundToDouble()));
      }
    }
    return RainLevel(rings, [for (final (i, s) in bits.indexed) (spots[i].$1, spots[i].$2, s)]);
  }

  /// A new arrangement: pairs mirrored left and right, and a ring in the
  /// middle for odd counts. Null if the rings would not fit.
  static List<(int, int)>? _arrange(SeededRng rng, int count) {
    for (var tries = 0; tries < 12; tries++) {
      final out = <(int, int)>[if (count.isOdd) (50, rng.range(4, 72))];
      for (var n = 0; n < 40 && out.length < count; n++) {
        final p = (rng.range(6, 37), rng.range(4, 72));
        // In pixels one step sideways is 1.32 and one down is 1.75.
        bool far((int, int) q) {
          final dx = (p.$1 - q.$1) * 1.32;
          final dy = (p.$2 - q.$2) * 1.75;
          return dx * dx + dy * dy > 34 * 34;
        }

        if (out.every(far)) out.addAll([p, (100 - p.$1, p.$2)]);
      }
      if (out.length == count) return out;
    }
    return null;
  }
}

enum RainEvent { none, merged, filled, complete }

/// Water on a window. A finger leads one drop at a time; drops that touch
/// become one. Water never gets lost, and a tap splits a drop, so every
/// mistake can be undone.
class RainWindow {
  RainWindow(RainLevel level)
    : rings = [for (final (x, y, s) in level.rings) RainRing(x, y, s)],
      drops = [for (final (x, y, s) in level.drops) RainDrop(x, y, s)];

  final List<RainRing> rings;
  final List<RainDrop> drops;
  RainDrop? held;
  double _tx = 0;
  double _ty = 0;
  int merges = 0;

  int get full => rings.where((r) => r.full).length;
  bool get complete => full == rings.length;
  int get water => drops.fold(0, (a, d) => a + d.size);

  static const pickReach = 16.0;
  static const slideSpeed = 3.0;

  RainDrop? _nearest(double x, double y) {
    RainDrop? best;
    var bestD = double.infinity;
    for (final d in drops) {
      if (d.ring != null) continue;
      final dist = math.sqrt((d.x - x) * (d.x - x) + (d.y - y) * (d.y - y));
      if (dist < math.max(pickReach, d.radius + 6) && dist < bestD) {
        best = d;
        bestD = dist;
      }
    }
    return best;
  }

  bool grab(double x, double y) {
    held = _nearest(x, y);
    _tx = x;
    _ty = y;
    return held != null;
  }

  void lead(double x, double y) {
    _tx = x;
    _ty = y;
  }

  void letGo() => held = null;

  /// Splits the drop under a tap in two. False if it is a single unit.
  bool split(double x, double y) {
    final d = _nearest(x, y);
    if (d == null || d.size < 2) return false;
    final half = d.size ~/ 2;
    final r = dropRadius(half) + dropRadius(d.size - half) + 4;
    final right = d.x + r < kGlassRight - 8;
    d.size -= half;
    drops.add(RainDrop(right ? d.x + r : d.x - r, d.y, half));
    return true;
  }

  RainEvent update(double dt) {
    var event = RainEvent.none;
    final h = held;
    if (h != null) {
      final k = math.min<double>(1, dt * 11);
      h
        ..x += (_tx - h.x) * k
        ..y += (_ty - h.y) * k;
    }
    for (final d in drops) {
      if (d == h || d.ring != null) continue;
      // Drops inside a ring rest there, others slide slowly to the sill.
      final inRing = rings.any((r) => _inside(d, r));
      if (!inRing) d.y += slideSpeed * d.size * dt * (0.4 + 0.6 * math.sin(d.x + d.y * 0.2).abs());
    }
    for (final d in drops) {
      if (d.ring != null) continue;
      d
        ..x = d.x.clamp(kGlassLeft + d.radius, kGlassRight - d.radius)
        ..y = d.y.clamp(kGlassTop + d.radius, kGlassBottom - d.radius);
    }
    // Only the led drop gathers others, so nothing merges behind your back.
    if (h != null) {
      for (final d in drops) {
        if (d == h || d.ring != null) continue;
        final reach = d.radius + h.radius - 2;
        if ((d.x - h.x) * (d.x - h.x) + (d.y - h.y) * (d.y - h.y) < reach * reach) {
          h.size += d.size;
          drops.remove(d);
          merges++;
          event = RainEvent.merged;
          break;
        }
      }
    }
    for (final r in rings) {
      if (r.full) continue;
      for (final d in drops) {
        if (d.ring != null || d == held || d.size != r.size || !_inside(d, r)) continue;
        d
          ..ring = r
          ..x = r.x
          ..y = r.y;
        r.full = true;
        event = complete ? RainEvent.complete : RainEvent.filled;
        break;
      }
    }
    return event;
  }

  static bool _inside(RainDrop d, RainRing r) =>
      (d.x - r.x) * (d.x - r.x) + (d.y - r.y) * (d.y - r.y) < (r.radius + 3) * (r.radius + 3);
}
