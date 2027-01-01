import 'dart:collection';
import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// A corridor on a coarse grid. [path] is the ordered list of open cells from
/// START (first) to END (last); every other cell is wall.
class SteadyLevel {
  SteadyLevel({required this.cols, required this.rows, required this.cell, required this.path})
    : _index = {for (final (i, p) in path.indexed) p.$2 * cols + p.$1: i};

  final int cols;
  final int rows;

  /// Cell size in art pixels (corridor width).
  final int cell;
  final List<(int c, int r)> path;
  final Map<int, int> _index;

  static const areaTop = 32;
  static const areaHeight = 284;

  int get originX => (180 - cols * cell) ~/ 2;
  int get originY => areaTop + (areaHeight - rows * cell) ~/ 2;

  bool isOpen(int c, int r) => _index.containsKey(r * cols + c);

  /// Path index of cell ([c],[r]), or -1 for wall / outside.
  int indexOf(int c, int r) {
    if (c < 0 || r < 0 || c >= cols || r >= rows) return -1;
    return _index[r * cols + c] ?? -1;
  }

  /// Path index under a canvas point, or -1 for wall.
  int indexAt(double x, double y) => indexOf(((x - originX) / cell).floor(), ((y - originY) / cell).floor());
}

/// How the corridor runs.
enum SteadyStyle {
  wander,

  /// From side to side as far as it goes.
  sweep,

  /// Down to one side, then to the other, like stairs.
  stairs,

  /// Short bends left and right.
  zigzag,

  /// Wide at the top, narrow at the bottom.
  funnel,
}

abstract final class SteadyGenerator {
  /// Corridor width: 20 px at level 1 down to 13 px at level 30.
  static int cellFor(double difficulty) => math.max(12, 20 - 7 * difficulty).round();

  static SteadyLevel generate(LevelConfig config) {
    final d = config.difficulty;
    final rng = SeededRng(config.seed);
    final cell = cellFor(d);
    final cols = 180 ~/ cell;
    final rows = SteadyLevel.areaHeight ~/ cell;
    final minDown = d < 0.5 ? 3 : 2;
    final maxDown = (5 - 3 * d).round().clamp(minDown, 5);
    final reach = math.min(1, d);
    final minRun = (1 + 2 * d).round();
    final maxRun = math.max(minRun, (3 + (cols - 4) * reach).round());

    var c = rng.nextInt(cols);
    var r = 0;
    final style = config.vary(SteadyStyle.values);
    var way = rng.chance(0.5) ? 1 : -1;
    final path = <(int, int)>[(c, r)];
    // Waypoint walk that always progresses downward. Vertical steps of >= 2
    // rows keep horizontal runs apart, so the corridor never touches itself.
    while (true) {
      final target = math.min(rows - 1, r + rng.range(minDown, maxDown));
      while (r < target) {
        path.add((c, ++r));
      }
      if (r == rows - 1) break;
      final options = [
        for (var tc = 0; tc < cols; tc++)
          if ((tc - c).abs() >= minRun && (tc - c).abs() <= maxRun) tc,
      ];
      final tc = options.isEmpty ? (c < cols / 2 ? cols - 1 : 0) : _pick(rng, style, options, c, way, r / rows, cols);
      // Stairs keep their way until they reach the side.
      if (style != SteadyStyle.stairs || (tc - c) * way < 0 || tc == 0 || tc == cols - 1) way = tc > c ? -1 : 1;
      final step = tc > c ? 1 : -1;
      while (c != tc) {
        c += step;
        path.add((c, r));
      }
    }
    return SteadyLevel(cols: cols, rows: rows, cell: cell, path: path);
  }

  /// The next column out of [options], going [way] if the style asks for it.
  /// [down] runs from 0 at the top to 1 at the bottom.
  static int _pick(SeededRng rng, SteadyStyle style, List<int> options, int c, int way, double down, int cols) {
    if (style == SteadyStyle.wander) return rng.pick(options);
    final ahead = [
      for (final o in options)
        if ((o - c) * way > 0) o,
    ];
    final fit = (ahead.isEmpty ? options : ahead)..sort((a, b) => (a - c).abs() - (b - c).abs());
    // One bend in four goes its own way, or corridors would soon repeat.
    if (rng.chance(0.25)) return rng.pick(fit);
    return switch (style) {
      SteadyStyle.wander => rng.pick(options),
      SteadyStyle.sweep => fit[fit.length - 1 - rng.nextInt(math.min(3, fit.length))],
      SteadyStyle.stairs || SteadyStyle.zigzag => fit[rng.nextInt(math.min(3, fit.length))],
      SteadyStyle.funnel => fit[((fit.length - 1) * (1 - down) + rng.range(-1, 1)).round().clamp(0, fit.length - 1)],
    };
  }
}

/// BFS over open cells; true if END is reachable from START.
bool steadyConnected(SteadyLevel level) {
  final start = level.path.first;
  final end = level.path.last;
  final seen = <(int, int)>{start};
  final queue = Queue<(int, int)>()..add(start);
  while (queue.isNotEmpty) {
    final (c, r) = queue.removeFirst();
    if ((c, r) == end) return true;
    for (final (dc, dr) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final n = (c + dc, r + dr);
      if (level.indexOf(n.$1, n.$2) >= 0 && seen.add(n)) queue.add(n);
    }
  }
  return false;
}

enum SteadyState { waiting, tracing, lifted, done }

enum SteadyEvent { none, started, moved, wall, resumed, finished }

/// Pure tracing rules. Coordinates are canvas pixels.
class SteadyLogic {
  SteadyLogic(this.level);

  final SteadyLevel level;
  SteadyState state = SteadyState.waiting;
  int touches = 0;
  int reached = 0;
  double x = 0;
  double y = 0;

  /// Index of the wall-hit cell for feedback, or null.
  (int c, int r)? lastWall;

  double get progress => reached / (level.path.length - 1);

  SteadyEvent down(double px, double py) {
    switch (state) {
      case SteadyState.waiting:
        if (level.indexAt(px, py) != 0) return SteadyEvent.none;
        _moveTo(px, py);
        state = SteadyState.tracing;
        return SteadyEvent.started;
      case SteadyState.lifted:
        // Resume only near where the finger left, without crossing a wall.
        if (math.sqrt(math.pow(px - x, 2) + math.pow(py - y, 2)) > level.cell) return SteadyEvent.none;
        if (_firstWall(px, py) != null) return SteadyEvent.none;
        state = SteadyState.tracing;
        return move(px, py) == SteadyEvent.finished ? SteadyEvent.finished : SteadyEvent.resumed;
      case SteadyState.tracing || SteadyState.done:
        return SteadyEvent.none;
    }
  }

  SteadyEvent move(double px, double py) {
    if (state != SteadyState.tracing) return SteadyEvent.none;
    final wall = _firstWall(px, py);
    if (wall != null) {
      touches++;
      lastWall = wall;
      state = SteadyState.waiting;
      reached = 0;
      return SteadyEvent.wall;
    }
    // Track the furthest cell along the segment.
    final steps = _steps(px, py);
    for (var i = 1; i <= steps; i++) {
      final t = i / steps;
      reached = math.max(reached, level.indexAt(x + (px - x) * t, y + (py - y) * t));
    }
    _moveTo(px, py);
    if (reached == level.path.length - 1) {
      state = SteadyState.done;
      return SteadyEvent.finished;
    }
    return SteadyEvent.moved;
  }

  SteadyEvent up() {
    if (state == SteadyState.tracing) state = SteadyState.lifted;
    return SteadyEvent.none;
  }

  void _moveTo(double px, double py) {
    x = px;
    y = py;
  }

  int _steps(double px, double py) => math.max(1, (math.max((px - x).abs(), (py - y).abs()) / 2).ceil());

  /// First wall cell crossed going from the current point to ([px],[py]).
  (int, int)? _firstWall(double px, double py) {
    final steps = _steps(px, py);
    for (var i = 1; i <= steps; i++) {
      final t = i / steps;
      final sx = x + (px - x) * t;
      final sy = y + (py - y) * t;
      if (level.indexAt(sx, sy) < 0) {
        return (((sx - level.originX) / level.cell).floor(), ((sy - level.originY) / level.cell).floor());
      }
    }
    return null;
  }

  /// Seconds for 3 stars: 0.45 s per corridor cell plus 3 s.
  static double parSeconds(int pathCells) => 3 + pathCells * 0.45;

  /// 3★: no wall touches and within par; 2★: at most 2 touches; else 1★.
  /// [tight] shortens the par.
  static int stars(int touches, Duration time, int pathCells, {double tight = 1}) {
    if (touches == 0 && time.inMilliseconds / 1000 <= parSeconds(pathCells) * tight) return 3;
    return touches <= 2 ? 2 : 1;
  }

  static int score(int touches, Duration time, int pathCells) =>
      math.max(10, pathCells * 20 - touches * 60 - time.inSeconds * 2);
}
