import 'dart:collection';

import 'package:pocket_pixels/games/crate_push/crate_push_levels.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// A parsed, immutable Crate Push map.
class CrateLevel {
  CrateLevel._(
    this.width,
    this.height,
    this.walls,
    this.goals,
    this.crates,
    this.player,
    this.optimalPushes,
    this.optimalMoves,
  );

  factory CrateLevel.parse(List<String> rows, {int optimalPushes = 0, int optimalMoves = 0}) {
    final h = rows.length;
    final w = rows.fold(0, (m, r) => r.length > m ? r.length : m);
    final walls = List.filled(w * h, false);
    final goals = <int>{};
    final crates = <int>[];
    var player = -1;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final c = x < rows[y].length ? rows[y][x] : ' ';
        final i = y * w + x;
        if (c == '#') walls[i] = true;
        if (c == '.' || c == 'O' || c == '+') goals.add(i);
        if (c == 'o' || c == 'O') crates.add(i);
        if (c == '@' || c == '+') player = i;
      }
    }
    return CrateLevel._(w, h, walls, goals, crates, player, optimalPushes, optimalMoves);
  }

  factory CrateLevel.fromData(CrateLevelData d) =>
      CrateLevel.parse(d.rows, optimalPushes: d.pushes, optimalMoves: d.moves);

  final int width;
  final int height;
  final List<bool> walls;
  final Set<int> goals;
  final List<int> crates;
  final int player;
  final int optimalPushes;
  final int optimalMoves;

  int get cells => width * height;

  /// Cells the player can ever stand on (flood fill ignoring crates).
  late final Set<int> region = _flood(player, const {});

  /// True when the playable region never touches the map edge.
  bool get enclosed => region.every((i) {
    final x = i % width;
    final y = i ~/ width;
    return x > 0 && y > 0 && x < width - 1 && y < height - 1;
  });

  int step(int i, int dir) => switch (dir) {
    0 => i - width,
    1 => i + 1,
    2 => i + width,
    _ => i - 1,
  };

  bool _inside(int i, int dir) {
    final x = i % width;
    final y = i ~/ width;
    return switch (dir) {
      0 => y > 0,
      1 => x < width - 1,
      2 => y < height - 1,
      _ => x > 0,
    };
  }

  /// Neighbour of [i] in [dir], or -1 if it is off the map or a wall.
  int open(int i, int dir) {
    if (!_inside(i, dir)) return -1;
    final j = step(i, dir);
    return walls[j] ? -1 : j;
  }

  Set<int> _flood(int from, Set<int> blocked) {
    final seen = <int>{from};
    final stack = <int>[from];
    while (stack.isNotEmpty) {
      final p = stack.removeLast();
      for (var d = 0; d < 4; d++) {
        final q = open(p, d);
        if (q >= 0 && !blocked.contains(q) && seen.add(q)) stack.add(q);
      }
    }
    return seen;
  }

  Set<int> reach(int from, Set<int> crates) => _flood(from, crates);
}

/// Breadth-first solvers used by tests to validate every level.
abstract final class CrateSolver {
  /// Cells from which a lone crate could still be pushed onto some goal.
  static Set<int> liveCells(CrateLevel l) {
    final live = <int>{...l.goals};
    final queue = Queue<int>.of(l.goals);
    while (queue.isNotEmpty) {
      final q = queue.removeFirst();
      for (var d = 0; d < 4; d++) {
        // Crate arrived at q moving in direction d from p, pushed from p-d.
        final back = (d + 2) % 4;
        final p = l.open(q, back);
        if (p < 0) continue;
        final behind = l.open(p, back);
        if (behind >= 0 && live.add(p)) queue.add(p);
      }
    }
    return live;
  }

  static int _key(int player, List<int> sortedCrates, int cells) {
    var k = player;
    var m = cells;
    for (final c in sortedCrates) {
      k += c * m;
      m *= cells;
    }
    return k;
  }

  static int _minOf(Set<int> s) => s.reduce((a, b) => a < b ? a : b);

  /// Minimum number of pushes, or null if unsolvable.
  static int? minPushes(CrateLevel l) {
    final live = liveCells(l);
    final start = [...l.crates]..sort();
    if (start.every(l.goals.contains)) return 0;
    final startPlayer = _minOf(l.reach(l.player, start.toSet()));
    final seen = HashSet<int>()..add(_key(startPlayer, start, l.cells));
    var frontier = <(int, List<int>)>[(startPlayer, start)];
    for (var depth = 1; frontier.isNotEmpty; depth++) {
      final next = <(int, List<int>)>[];
      for (final (player, crates) in frontier) {
        final cset = crates.toSet();
        final reach = l.reach(player, cset);
        for (var ci = 0; ci < crates.length; ci++) {
          final c = crates[ci];
          for (var d = 0; d < 4; d++) {
            final from = l.open(c, (d + 2) % 4);
            final to = l.open(c, d);
            if (from < 0 || to < 0 || !reach.contains(from) || !live.contains(to) || cset.contains(to)) continue;
            final moved = [...crates]
              ..[ci] = to
              ..sort();
            final np = _minOf(l.reach(c, moved.toSet()));
            if (!seen.add(_key(np, moved, l.cells))) continue;
            if (moved.every(l.goals.contains)) return depth;
            next.add((np, moved));
          }
        }
      }
      frontier = next;
    }
    return null;
  }

  /// Minimum number of player steps, or null if unsolvable.
  static int? minMoves(CrateLevel l) {
    final live = liveCells(l);
    final start = [...l.crates]..sort();
    if (start.every(l.goals.contains)) return 0;
    final seen = HashSet<int>()..add(_key(l.player, start, l.cells));
    var frontier = <(int, List<int>)>[(l.player, start)];
    for (var depth = 1; frontier.isNotEmpty; depth++) {
      final next = <(int, List<int>)>[];
      for (final (player, crates) in frontier) {
        for (var d = 0; d < 4; d++) {
          final q = l.open(player, d);
          if (q < 0) continue;
          var moved = crates;
          final ci = crates.indexOf(q);
          if (ci >= 0) {
            final to = l.open(q, d);
            if (to < 0 || !live.contains(to) || crates.contains(to)) continue;
            moved = [...crates]
              ..[ci] = to
              ..sort();
          }
          if (!seen.add(_key(q, moved, l.cells))) continue;
          if (ci >= 0 && moved.every(l.goals.contains)) return depth;
          next.add((q, moved));
        }
      }
      frontier = next;
    }
    return null;
  }
}

enum StepOutcome { blocked, walk, push, solved }

/// Mutable play state with undo.
class CratePushLogic {
  CratePushLogic(this.level) : player = level.player, crates = [...level.crates];

  final CrateLevel level;
  int player;
  final List<int> crates;
  int moves = 0;
  int pushes = 0;
  int facing = 2;
  final List<(int player, int crate, int crateFrom, int facing)> _history = [];

  bool get solved => crates.every(level.goals.contains);
  bool get canUndo => _history.isNotEmpty;
  int get cratesOnGoals => crates.where(level.goals.contains).length;

  /// Moves the player one cell in [dir] (0 up, 1 right, 2 down, 3 left).
  StepOutcome step(int dir) {
    if (solved) return StepOutcome.blocked;
    facing = dir;
    final q = level.open(player, dir);
    if (q < 0) return StepOutcome.blocked;
    final ci = crates.indexOf(q);
    if (ci >= 0) {
      final to = level.open(q, dir);
      if (to < 0 || crates.contains(to)) return StepOutcome.blocked;
      _history.add((player, ci, q, dir));
      crates[ci] = to;
      pushes++;
    } else {
      _history.add((player, -1, -1, dir));
    }
    player = q;
    moves++;
    if (solved) return StepOutcome.solved;
    return ci >= 0 ? StepOutcome.push : StepOutcome.walk;
  }

  bool undo() {
    if (_history.isEmpty || solved) return false;
    final (p, ci, from, dir) = _history.removeLast();
    player = p;
    facing = dir;
    if (ci >= 0) {
      crates[ci] = from;
      pushes--;
    }
    moves--;
    return true;
  }

  void restart() {
    player = level.player;
    crates
      ..clear()
      ..addAll(level.crates);
    moves = 0;
    pushes = 0;
    facing = 2;
    _history.clear();
  }

  /// 3 stars within a small margin of the optimal move count, 2 within double.
  static int stars(int moves, int optimal, {int? slack}) =>
      starsLowerBetter(moves, optimal + (slack ?? slackFor(optimal)), optimal * 2 + 10);

  static int slackFor(int optimal) => optimal ~/ 5 < 4 ? 4 : optimal ~/ 5;

  static int score(int moves, int optimal, Duration time) =>
      (optimal * 30 + 200 - (moves - optimal) * 5 - time.inSeconds).clamp(10, 99999);
}
