import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Sand grid in cells (each cell is [SandGardenGenerator.cell] px).
const int kSandCols = 43;
const int kSandRows = 60;

class SandLevel {
  const SandLevel({required this.strokes, required this.stones, required this.threshold, this.endless = false});

  /// Connected cell paths to trace (8-connected, inside the grid).
  final List<List<(int, int)>> strokes;

  /// Pre-placed stones (cell coords of their centre) that rings wrap around.
  final List<(int, int)> stones;

  /// Coverage (0..1) needed before DONE appears.
  final double threshold;
  final bool endless;
}

abstract final class SandGardenGenerator {
  static const cell = 4;
  static const margin = 3;
  static const maxStones = 6;
  static const endlessSeconds = 300.0;

  static SandLevel generate(LevelConfig config) {
    if (config.isEndless) return const SandLevel(strokes: [], stones: [], threshold: 0, endless: true);
    final rng = SeededRng(config.seed);
    final l = config.levelIndex;
    final strokes = <List<(int, int)>>[];
    final stones = <(int, int)>[];
    final band = l ~/ 5;
    switch (band) {
      case 0:
        _lines(rng, strokes, 2 + l % 3, wave: false);
      case 1:
        _lines(rng, strokes, 2 + l % 3, wave: true);
      case 2:
        _ringsAroundStones(rng, strokes, stones, 1 + l % 2, rings: 2);
      case 3:
        _lines(rng, strokes, 2, wave: false, top: 4, bottom: 18);
        _ringsAroundStones(rng, strokes, stones, 1, rings: 2, top: 30);
      case 4:
        strokes.add(_spiral(rng, turns: 2 + (l % 5) * 0.25));
      default:
        _lines(rng, strokes, 2, wave: true, top: 4, bottom: 16);
        _ringsAroundStones(rng, strokes, stones, 2, rings: 2, top: 26);
    }
    return SandLevel(strokes: strokes, stones: stones, threshold: config.lerp(0.7, 0.85));
  }

  static void _lines(
    SeededRng rng,
    List<List<(int, int)>> out,
    int n, {
    required bool wave,
    int top = 6,
    int bottom = kSandRows - 7,
  }) {
    // Inset by the wave height so crests never leave the band.
    final amp = wave ? 2.0 + rng.nextDouble() * 2 : 0.0;
    final gap = (bottom - top - 2 * amp) / math.max(1, n - 1);
    final freq = 0.15 + rng.nextDouble() * 0.1;
    final phase = rng.nextDouble() * math.pi * 2;
    for (var i = 0; i < n; i++) {
      final y = top + amp + gap * i;
      out.add(
        _polyline([
          for (var x = margin; x <= kSandCols - 1 - margin; x += 2)
            (x.toDouble(), y + math.sin(x * freq + phase + i * 0.6) * amp),
        ]),
      );
    }
  }

  static void _ringsAroundStones(
    SeededRng rng,
    List<List<(int, int)>> out,
    List<(int, int)> stones,
    int count, {
    required int rings,
    int top = margin,
  }) {
    const outer = 7.5; // radius of the outer ring (rings are 4 and 7.5)
    const r0 = outer + margin;
    for (var s = 0; s < count; s++) {
      final cy = (top + r0 + (kSandRows - 2 * r0 - top) * (count == 1 ? 0.5 : s / (count - 1))).round();
      final cx = count == 1 ? kSandCols ~/ 2 : (s.isEven ? r0 + 2 : kSandCols - r0 - 3).round() + rng.range(-1, 1);
      stones.add((cx, cy));
      for (var r = 0; r < rings; r++) {
        final radius = 4.0 + 3.5 * r;
        out.add(
          _polyline([
            for (var a = 0; a <= 32; a++)
              (cx + math.cos(a * math.pi / 16) * radius, cy + math.sin(a * math.pi / 16) * radius),
          ]),
        );
      }
    }
  }

  static List<(int, int)> _spiral(SeededRng rng, {required double turns}) {
    const cx = kSandCols / 2;
    const cy = kSandRows / 2;
    const maxR = kSandCols / 2 - margin - 1;
    final dir = rng.chance(0.5) ? 1 : -1;
    final steps = (turns * 48).round();
    return _polyline([
      for (var i = 0; i <= steps; i++)
        (
          cx + math.cos(dir * i / 48 * 2 * math.pi) * (2 + (maxR - 2) * i / steps),
          cy + math.sin(dir * i / 48 * 2 * math.pi) * (2 + (maxR - 2) * i / steps),
        ),
    ]);
  }

  /// Rasterises points into an 8-connected cell path clamped to the grid.
  static List<(int, int)> _polyline(List<(double, double)> pts) {
    final out = <(int, int)>[];
    void add(int x, int y) {
      final c = (x.clamp(0, kSandCols - 1), y.clamp(0, kSandRows - 1));
      if (out.isEmpty || out.last != c) out.add(c);
    }

    for (var i = 0; i < pts.length; i++) {
      final x1 = pts[i].$1.round();
      final y1 = pts[i].$2.round();
      if (out.isEmpty) {
        add(x1, y1);
        continue;
      }
      var (x0, y0) = out.last;
      final dx = (x1 - x0).abs();
      final dy = -(y1 - y0).abs();
      final sx = x0 < x1 ? 1 : -1;
      final sy = y0 < y1 ? 1 : -1;
      var err = dx + dy;
      while (x0 != x1 || y0 != y1) {
        final e2 = 2 * err;
        if (e2 >= dy) {
          err += dy;
          x0 += sx;
        }
        if (e2 <= dx) {
          err += dx;
          y0 += sy;
        }
        add(x0, y0);
      }
    }
    return out;
  }

  /// Calm game: finishing is always 3 stars.
  static int stars() => 3;

  static int score(double coverage, int stones) => (coverage * 100).round() + stones * 5;
}

/// Pure raking state: grooves, stones and forgiving pattern coverage.
class SandLogic {
  SandLogic(this.level)
    : raked = List.filled(kSandCols * kSandRows, -1),
      pattern = List.filled(kSandCols * kSandRows, false),
      covered = List.filled(kSandCols * kSandRows, false) {
    for (final s in level.strokes) {
      for (final (x, y) in s) {
        pattern[y * kSandCols + x] = true;
      }
    }
    patternCount = pattern.where((p) => p).length;
    stones.addAll(level.stones);
  }

  final SandLevel level;

  /// Groove direction per cell: -1 smooth, 0 horizontal, 1 vertical, 2 diagonal, 3 anti-diagonal.
  final List<int> raked;
  final List<bool> pattern;
  final List<bool> covered;
  final List<(int, int)> stones = [];
  late final int patternCount;
  int coveredCount = 0;
  int rakedCount = 0;

  /// Pattern cells count once any groove passes within this many cells.
  static const tolerance = 1;

  double get coverage => patternCount == 0 ? 1 : coveredCount / patternCount;
  bool get canFinish => level.endless || coverage >= level.threshold;
  int get placedStones => stones.length - level.stones.length;

  static int dirOf(double dx, double dy) {
    final ax = dx.abs();
    final ay = dy.abs();
    if (ax > ay * 2) return 0;
    if (ay > ax * 2) return 1;
    return (dx > 0) == (dy > 0) ? 2 : 3;
  }

  /// Rakes a straight segment in cell units; returns newly covered pattern cells.
  int rake(double x0, double y0, double x1, double y1) {
    final dir = dirOf(x1 - x0, y1 - y0);
    final steps = math.max(1, (math.max((x1 - x0).abs(), (y1 - y0).abs()) * 2).ceil());
    final before = coveredCount;
    for (var k = 0; k <= steps; k++) {
      final t = k / steps;
      _groove((x0 + (x1 - x0) * t).floor(), (y0 + (y1 - y0) * t).floor(), dir);
    }
    return coveredCount - before;
  }

  void _groove(int x, int y, int dir) {
    if (x < 0 || y < 0 || x >= kSandCols || y >= kSandRows) return;
    final i = y * kSandCols + x;
    if (raked[i] < 0) rakedCount++;
    raked[i] = dir;
    for (var dy = -tolerance; dy <= tolerance; dy++) {
      for (var dx = -tolerance; dx <= tolerance; dx++) {
        final nx = x + dx;
        final ny = y + dy;
        if (nx < 0 || ny < 0 || nx >= kSandCols || ny >= kSandRows) continue;
        final j = ny * kSandCols + nx;
        if (pattern[j] && !covered[j]) {
          covered[j] = true;
          coveredCount++;
        }
      }
    }
  }

  /// Toggles a player stone at a cell: removes one nearby, or places one.
  /// Returns true if a stone was placed.
  bool toggleStone(int x, int y) {
    for (var i = level.stones.length; i < stones.length; i++) {
      final s = stones[i];
      if ((s.$1 - x).abs() <= 2 && (s.$2 - y).abs() <= 2) {
        stones.removeAt(i);
        return false;
      }
    }
    if (placedStones >= SandGardenGenerator.maxStones) return false;
    if (x < 1 || y < 1 || x >= kSandCols - 1 || y >= kSandRows - 1) return false;
    stones.add((x, y));
    return true;
  }
}
