import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class TrailLevel {
  const TrailLevel({required this.size, required this.trails, required this.step, this.backwards = false});

  /// Whether the trail has to be walked from its end back to the start.
  final bool backwards;

  /// Cells per side.
  final int size;

  /// Three trails (five in a marathon) of cell numbers, each one step from the last.
  final List<List<int>> trails;

  /// Seconds per step while the trail is shown.
  final double step;
}

/// How a trail likes to run.
enum TrailStyle {
  wander,

  /// Long straight stretches.
  sweep,

  /// A bend at almost every step.
  twist,

  /// Along the edge of the field.
  edge,
}

abstract final class TrailRecallGenerator {
  /// Trails may cross their own path from this level on (0-based).
  static const crossingsFrom = 12;

  static TrailLevel generate(LevelConfig c) {
    final rng = SeededRng(c.seed);
    final size = c.tier < 6
        ? 4
        : c.tier < 18
        ? 5
        : 6;
    final length = c.lerpInt(4, 12);
    final style = c.vary(TrailStyle.values);
    final crossings = c.tier < crossingsFrom ? 0 : 1 + (c.tier - crossingsFrom) ~/ 11;
    return TrailLevel(
      size: size,
      step: c.lerp(0.55, 0.38) * c.pace,
      backwards: c.has(LevelModifier.reverse),
      trails: [
        for (var i = 0; i < (c.longer ? 5 : 3); i++)
          trail(rng, size, length + (c.longer ? i - 1 : i), crossings, style),
      ],
    );
  }

  /// A walk of [length] cells that crosses itself exactly [crossings] times.
  /// A crossing goes straight over an earlier straight piece, so the path
  /// always reads clearly. Some lengths leave no room for the crossings; after
  /// enough tries the walk gets a step longer.
  static List<int> trail(SeededRng rng, int size, int length, int crossings, [TrailStyle style = TrailStyle.wander]) {
    for (var extra = 0; ; extra++) {
      for (var i = 0; i < 1500; i++) {
        final path = _walk(rng, size, length + extra, crossings, style);
        if (path != null) return path;
      }
    }
  }

  static List<int>? _walk(SeededRng rng, int size, int length, int crossings, TrailStyle style) {
    final path = [rng.nextInt(size * size)];
    var left = crossings;
    int? forced; // direction to keep while on a crossing
    int? last;
    while (path.length < length) {
      final here = path.last;
      final options = <int>[];
      for (var d = 0; d < 4; d++) {
        if (last != null && d == (last + 2) % 4) continue;
        if (forced != null && d != forced) continue;
        final next = _step(here, d, size);
        if (next == null) continue;
        if (!path.contains(next)) {
          final liked = switch (style) {
            TrailStyle.wander => false,
            TrailStyle.sweep => d == last,
            TrailStyle.twist => last != null && d != last,
            TrailStyle.edge => next < size || next >= size * (size - 1) || next % size == 0 || next % size == size - 1,
          };
          options.addAll([for (var n = liked ? 4 : 1; n > 0; n--) d]);
        } else if (left > 0 && _straightAcross(path, next, d) && path.length + 1 < length) {
          options.addAll([d, d, d]);
        }
      }
      if (options.isEmpty) return null;
      final d = rng.pick(options);
      final next = _step(here, d, size)!;
      if (path.contains(next)) {
        left--;
        forced = d;
      } else {
        forced = null;
      }
      path.add(next);
      last = d;
    }
    return left == 0 && forced == null ? path : null;
  }

  /// Directions: up, right, down, left.
  static int? _step(int cell, int d, int size) {
    final x = cell % size + const [0, 1, 0, -1][d];
    final y = cell ~/ size + const [-1, 0, 1, 0][d];
    return x < 0 || y < 0 || x >= size || y >= size ? null : y * size + x;
  }

  /// Whether [cell] was passed once, straight, at a right angle to [d].
  static bool _straightAcross(List<int> path, int cell, int d) {
    final i = path.indexOf(cell);
    if (path.lastIndexOf(cell) != i || i == 0 || i == path.length - 1) return false;
    final before = path[i] - path[i - 1];
    if (before != path[i + 1] - path[i]) return false;
    final wasUpright = before.abs() != 1;
    return wasUpright == d.isOdd;
  }
}

enum TrailPhase { show, trace, cheer, done }

enum TrailEvent { none, step, ready, right, wrong, trailDone, finished }

class TrailRecall {
  TrailRecall(this.level);

  final TrailLevel level;
  TrailPhase phase = TrailPhase.show;
  int round = 0;

  /// Cells shown so far, or found so far while tracing.
  int shown = 0;
  int found = 0;
  int mistakes = 0;
  int? wrongCell;
  double _t = 0;

  static const cheerTime = 0.9;

  /// The trail as it is shown, and in the order it has to be walked.
  List<int> get shownTrail => level.trails[round];
  List<int> get trail => level.backwards ? shownTrail.reversed.toList() : shownTrail;
  double get progress => phase == TrailPhase.done ? 1 : (round + found / trail.length) / level.trails.length;

  TrailEvent update(double dt) {
    _t += dt;
    switch (phase) {
      case TrailPhase.show:
        if (shown < trail.length) {
          if (_t >= level.step) {
            _t = 0;
            shown++;
            return TrailEvent.step;
          }
        } else if (_t >= 0.8) {
          _t = 0;
          phase = TrailPhase.trace;
          wrongCell = null;
          return TrailEvent.ready;
        }
      case TrailPhase.cheer:
        if (_t >= cheerTime) {
          _t = 0;
          if (round + 1 == level.trails.length) {
            phase = TrailPhase.done;
            return TrailEvent.finished;
          }
          round++;
          shown = 0;
          found = 0;
          phase = TrailPhase.show;
        }
      case TrailPhase.trace || TrailPhase.done:
        break;
    }
    return TrailEvent.none;
  }

  /// The finger reached [cell]. After a mistake the trail is shown again
  /// from the start, and what was already found stays found.
  TrailEvent touch(int cell) {
    if (phase != TrailPhase.trace) return TrailEvent.none;
    if (found > 0 && cell == trail[found - 1]) return TrailEvent.none;
    if (cell != trail[found]) {
      mistakes++;
      wrongCell = cell;
      phase = TrailPhase.show;
      shown = 0;
      _t = -0.5;
      return TrailEvent.wrong;
    }
    found++;
    if (found == trail.length) {
      phase = TrailPhase.cheer;
      _t = 0;
      return TrailEvent.trailDone;
    }
    return TrailEvent.right;
  }

  /// 3 stars without a mistake, 2 with up to two, then 1.
  int get stars => starsLowerBetter(mistakes, 0, 2);
  int get score {
    final steps = level.trails.fold(0, (a, t) => a + t.length);
    return (steps * 20 - mistakes * 40).clamp(20, 9999);
  }
}
