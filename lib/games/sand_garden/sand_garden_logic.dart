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

/// What the rake can draw, simplest first.
enum SandFigure { lines, waves, rings, zigzag, spiral, diamonds, scallops, flower, columns, eyes, star }

abstract final class SandGardenGenerator {
  static const cell = 4;
  static const margin = 3;
  static const maxStones = 6;
  static const endlessSeconds = 300.0;

  static SandLevel generate(LevelConfig config) {
    if (config.isEndless) return const SandLevel(strokes: [], stones: [], threshold: 0, endless: true);
    final rng = SeededRng(config.seed);
    final tier = config.tier;
    final strokes = <List<(int, int)>>[];
    final stones = <(int, int)>[];
    // One figure at first, later two or three below each other.
    final bands = tier < 8 ? 1 : (tier < 20 ? 2 : 3);
    final known = SandFigure.values.sublist(0, math.min(SandFigure.values.length, 2 + tier ~/ 2));
    final figures = rng.sample(known, bands);
    const top = margin + 1.0;
    const height = kSandRows - 2 * top - 1;
    final detail = config.difficulty.clamp(0.0, 1.0);
    for (var i = 0; i < bands; i++) {
      final from = top + height * i / bands;
      _draw(figures[i], rng, strokes, stones, from, from + height / bands - (i < bands - 1 ? 3 : 0), detail);
    }
    return SandLevel(strokes: strokes, stones: stones, threshold: math.min(0.88, config.lerp(0.7, 0.85)));
  }

  /// Draws one figure between the rows [top] and [bottom]; [detail] (0..1)
  /// adds lines, rings and turns.
  static void _draw(
    SandFigure figure,
    SeededRng rng,
    List<List<(int, int)>> out,
    List<(int, int)> stones,
    double top,
    double bottom,
    double detail,
  ) {
    const left = margin + 0.0;
    const right = kSandCols - 1.0 - margin;
    final height = bottom - top;
    final rows = (2 + detail * 3 + rng.nextInt(2)).round().clamp(2, math.max(2, height ~/ 6));

    // Rows of one curve; [f] gives the height -1..1 at a column.
    void curves(double amp, double Function(double x, int row) f) {
      final from = height * 0.15 * rng.nextDouble();
      final to = height * (1 - 0.15 * rng.nextDouble());
      final gap = (to - from - 2 * amp) / math.max(1, rows - 1);
      for (var i = 0; i < rows; i++) {
        final y = top + from + amp + gap * i;
        out.add(_polyline([for (var x = left; x <= right; x++) (x, y + f(x, i) * amp)]));
      }
    }

    // Round figures: one, or two side by side if the band is low.
    final pair = height < 26;
    final double radius = math.min(pair ? 8 : 12 + rng.nextDouble() * 4.5, height / 2);
    final middle = top + height / 2 + (pair ? 0 : (rng.nextDouble() - 0.5) * (height - 2 * radius));
    final centres = [
      for (final x in pair ? const [11.5, 30.5] : [kSandCols / 2 - 0.5 + rng.range(-1, 1)]) (x, middle),
    ];
    void round(double Function(double angle) f, {double turns = 1}) {
      for (final (cx, cy) in centres) {
        final steps = (turns * 64).round();
        out.add(
          _polyline([
            for (var i = 0; i <= steps; i++)
              (
                cx + math.cos(i * math.pi / 32) * f(i * math.pi / 32),
                cy + math.sin(i * math.pi / 32) * f(i * math.pi / 32),
              ),
          ]),
        );
      }
    }

    final phase = rng.nextDouble() * math.pi * 2;
    final rings = pair ? 2 : (2 + detail * 2 + rng.nextInt(2)).round().clamp(2, 4);
    final hollow = 0.4 + rng.nextDouble() * 0.8;
    double ring(int i) => radius * (i + 1 + hollow) / (rings + hollow);
    switch (figure) {
      case SandFigure.lines:
        final tilt = rng.nextDouble() * 2 - 1;
        curves(3, (x, i) => tilt * (x - kSandCols / 2) / (kSandCols / 2));
      case SandFigure.waves:
        final freq = 0.15 + rng.nextDouble() * 0.12;
        curves(2 + rng.nextDouble() * 1.5, (x, i) => math.sin(x * freq + phase + i * 0.6));
      case SandFigure.rings:
        for (var i = 0; i < rings; i++) {
          round((_) => ring(i));
        }
        stones.addAll([for (final (x, y) in centres) (x.round(), y.round())]);
      case SandFigure.zigzag:
        final tooth = rng.range(5, 9);
        final shift = rng.nextInt(tooth);
        curves(2.5, (x, i) => ((x + shift) % (tooth * 2.0) - tooth).abs() / tooth * 2 - 1);
      case SandFigure.spiral:
        final turns = pair ? 1.75 : 2 + detail + rng.nextDouble() * 0.5;
        final way = rng.chance(0.5) ? 1 : -1;
        for (final (cx, cy) in centres) {
          final steps = (turns * 48).round();
          out.add(
            _polyline([
              for (var i = 0; i <= steps; i++)
                (
                  cx + math.cos(way * i * math.pi / 24 + phase) * (1.5 + (radius - 1.5) * i / steps),
                  cy + math.sin(way * i * math.pi / 24 + phase) * (1.5 + (radius - 1.5) * i / steps),
                ),
            ]),
          );
        }
      case SandFigure.diamonds:
        for (var i = 0; i < rings; i++) {
          round((a) => ring(i) / (math.cos(a).abs() + math.sin(a).abs()));
        }
      case SandFigure.scallops:
        final width = rng.range(6, 10);
        curves(2, (x, i) => 1 - 2 * math.sin(((x + (i.isOdd ? width / 2 : 0.0)) % width) / width * math.pi));
      case SandFigure.flower:
        final petals = rng.range(4, pair ? 5 : 8);
        round((a) => radius * (0.72 + 0.28 * math.cos(a * petals + phase)));
        round((_) => radius * 0.28);
      case SandFigure.columns:
        final count = (3 + detail * 3 + rng.nextInt(2)).round();
        final bend = rng.nextDouble() * 2;
        for (var i = 0; i < count; i++) {
          final x = left + 2 + (right - left - 4) * i / (count - 1);
          out.add(_polyline([for (var y = top; y <= bottom; y++) (x + math.sin(y * 0.25 + phase) * bend, y)]));
        }
      case SandFigure.eyes:
        final squash = 0.45 + rng.nextDouble() * 0.2;
        for (var i = 0; i < rings; i++) {
          for (final (cx, cy) in centres) {
            out.add(
              _polyline([
                for (var a = 0; a <= 64; a++)
                  (cx + math.cos(a * math.pi / 32) * ring(i), cy + math.sin(a * math.pi / 32) * ring(i) * squash),
              ]),
            );
          }
        }
        stones.addAll([for (final (x, y) in centres) (x.round(), y.round())]);
      case SandFigure.star:
        final points = rng.range(5, 7);
        double edge(double a, double r) {
          final t = ((a + phase) / (2 * math.pi) * points) % 1.0;
          return r * (0.5 + (t - 0.5).abs());
        }

        round((a) => edge(a, radius));
        if (!pair) round((a) => edge(a, radius * 0.5));
    }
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
