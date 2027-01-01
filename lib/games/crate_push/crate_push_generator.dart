import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Floor plans.
enum CratePlan {
  /// Loose blocks anywhere.
  rubble,

  /// The same blocks left and right.
  hall,

  /// Single pillars with aisles between them.
  pillars,

  /// Two rooms and a doorway.
  doorway,

  /// Corners bitten off, open in the middle.
  round,

  /// One solid block to walk around.
  island,
}

/// Where the targets lie.
enum CrateGoals { anywhere, store, line, apart }

/// Builds Crate Push levels backwards: a random room with every crate already
/// on its goal, then a breadth-first search over everything that can come
/// *before* that (walking back, and pulling crates off).
///
/// Each step back is one step forward later, so the search is also the solver:
/// the depth at which it meets a position is exactly the smallest number of
/// moves that solves it.
abstract final class CratePushGenerator {
  /// Room size without its outer walls.
  static (int w, int h) roomFor(int tier) => switch (tier) {
    < 4 => (4, 4),
    < 10 => (5, 4),
    < 18 => (5, 5),
    < 26 => (6, 5),
    < 32 => (6, 6),
    _ => (7, 6),
  };

  static int cratesFor(int tier) => tier < 4 ? 1 : (tier < 14 ? 2 : (tier < 27 ? 3 : 4));

  /// Moves the best solution should take.
  static int movesFor(LevelConfig c) => c.lerpInt(6, 58).clamp(6, 70);

  /// Positions looked at per room, and rooms tried per level.
  static const budget = 26000;
  static const rooms = 6;

  static CrateLevel generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final tier = config.tier;
    // Every other room stands upright.
    final (long, short) = roomFor(tier);
    final (w, h) = config.vary(const [true, false], salt: 2) ? (long, short) : (short, long);
    final plan = config.vary(CratePlan.values);
    final goals = config.vary(CrateGoals.values, salt: 1);
    final want = movesFor(config);
    _Search? best;
    bool enough(int i) => best!.score >= want || i >= rooms && (best.score >= want * 0.7 || i >= 40);
    for (var i = 0; best == null || !enough(i); i++) {
      // A plan that turns out too easy gives way to loose blocks.
      final room = _Room.random(rng, w, h, cratesFor(tier), i < rooms ? plan : CratePlan.rubble, goals);
      if (room == null) continue;
      final search = _Search(room, want)..run();
      if (search.pick(rng) && (best == null || search.score > best.score)) best = search;
    }
    return best.toLevel();
  }
}

/// A walled room; cells are numbered without the outer wall.
class _Room {
  _Room(this.w, this.h, this.walls, this.goals);

  final int w;
  final int h;
  final List<bool> walls;

  /// In rising order.
  final List<int> goals;

  static _Room? random(SeededRng rng, int w, int h, int crates, CratePlan plan, CrateGoals style) {
    final cells = w * h;
    final walls = List.filled(cells, false);
    _build(rng, walls, w, h, plan);
    // Keep the largest connected floor, wall up the rest.
    var floor = <int>{};
    final seen = <int>{};
    for (var s = 0; s < cells; s++) {
      if (walls[s] || seen.contains(s)) continue;
      final part = <int>{s};
      final stack = [s];
      while (stack.isNotEmpty) {
        final p = stack.removeLast();
        for (var d = 0; d < 4; d++) {
          final q = _next(p, d, w, h);
          if (q >= 0 && !walls[q] && part.add(q)) stack.add(q);
        }
      }
      seen.addAll(part);
      if (part.length > floor.length) floor = part;
    }
    if (floor.length < cells * 0.6) return null;
    for (var i = 0; i < cells; i++) {
      if (!floor.contains(i)) walls[i] = true;
    }
    // A goal needs a side from which its crate can be pulled away.
    final spots = [
      for (final i in floor)
        if ([0, 1, 2, 3].any((d) {
          final a = _next(i, d, w, h);
          final b = a < 0 ? -1 : _next(a, d, w, h);
          return b >= 0 && !walls[a] && !walls[b];
        }))
          i,
    ];
    if (spots.length < crates + 2) return null;
    rng.shuffle(spots);
    final c = spots.first;
    final (cx, cy) = (c % w, c ~/ w);
    int far(int i) => (i % w - cx).abs() + (i ~/ w - cy).abs();
    switch (style) {
      case CrateGoals.anywhere:
        break;
      case CrateGoals.store:
        spots.sort((a, b) => far(a) - far(b));
      case CrateGoals.line:
        // Off the line counts for more than far along it.
        final upright = rng.chance(0.5);
        int off(int i) => far(i) + 9 * (upright ? (i % w - cx).abs() : (i ~/ w - cy).abs());
        spots.sort((a, b) => off(a) - off(b));
      case CrateGoals.apart:
        for (var n = 1; n < crates; n++) {
          int near(int i) =>
              [for (final g in spots.take(n)) (i % w - g % w).abs() + (i ~/ w - g ~/ w).abs()].reduce(math.min);
          final next = spots.skip(n).reduce((a, b) => near(b) > near(a) ? b : a);
          spots
            ..remove(next)
            ..insert(n, next);
        }
    }
    return _Room(w, h, walls, spots.take(crates).toList()..sort());
  }

  static void _build(SeededRng rng, List<bool> walls, int w, int h, CratePlan plan) {
    final cells = w * h;
    void put(int x, int y) {
      if (x >= 0 && y >= 0 && x < w && y < h) walls[y * w + x] = true;
    }

    // Blocks of one or two cells give corners to work around.
    void rubble(int wanted, {bool twin = false}) {
      void block(int i) {
        walls[i] = true;
        if (twin) put(w - 1 - i % w, i ~/ w);
      }

      for (var n = 0; n < wanted;) {
        final i = rng.nextInt(cells);
        block(i);
        n++;
        if (n < wanted && rng.chance(0.45)) {
          block(rng.chance(0.5) ? (i % w < w - 1 ? i + 1 : i - 1) : (i + w < cells ? i + w : i - w));
          n++;
        }
      }
    }

    switch (plan) {
      case CratePlan.rubble:
        rubble((cells * 0.16).round() + rng.nextInt(3));
      case CratePlan.hall:
        rubble((cells * 0.09).round() + rng.nextInt(2), twin: true);
      case CratePlan.pillars:
        final (ox, oy) = (rng.nextInt(2), rng.nextInt(2));
        for (var y = oy; y < h; y += 2) {
          for (var x = ox; x < w; x += 2) {
            if (rng.chance(0.6)) put(x, y);
          }
        }
      case CratePlan.doorway:
        final upright = w > h || w == h && rng.chance(0.5);
        final length = upright ? h : w;
        final at = (upright ? w : h) ~/ 2 - rng.nextInt(2);
        final door = rng.nextInt(length - 1);
        for (var n = 0; n < length; n++) {
          // Two cells wide, so crates can be steered through it.
          if (n == door || n == door + 1) continue;
          upright ? put(at, n) : put(n, at);
        }
        rubble(rng.nextInt(2));
      case CratePlan.round:
        for (final (x, y) in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]) {
          put(x, y);
          if (cells > 20 && rng.chance(0.4)) put(x == 0 ? 1 : x - 1, y);
        }
        rubble(rng.nextInt(3));
      case CratePlan.island:
        final x = rng.range(1, w - 3 < 1 ? 1 : w - 3);
        final y = rng.range(1, h - 3 < 1 ? 1 : h - 3);
        put(x, y);
        put(x + 1, y);
        if (cells > 20) put(rng.chance(0.5) ? x : x + 1, y + 1);
        rubble(rng.nextInt(3));
    }
  }

  static int _next(int i, int d, int w, int h) => switch (d) {
    0 => i >= w ? i - w : -1,
    1 => i % w < w - 1 ? i + 1 : -1,
    2 => i + w < w * h ? i + w : -1,
    _ => i % w > 0 ? i - 1 : -1,
  };
}

/// The search backwards from the finished room. A position is one int: six
/// bits per crate, rising, then the player.
class _Search {
  _Search(this.room, this.want) : cells = room.w * room.h, crates = room.goals.length {
    for (var i = 0; i < cells; i++) {
      for (var d = 0; d < 4; d++) {
        final j = _Room._next(i, d, room.w, room.h);
        _open[i * 4 + d] = j < 0 || room.walls[j] || room.walls[i] ? -1 : j;
      }
    }
    _seen.fillRange(0, _seen.length, -1);
  }

  final _Room room;
  final int want;
  final int cells;
  final int crates;
  final Int32List _open = Int32List(64 * 4);

  static const int _slots = 1 << 16;
  final Int64List _seen = Int64List(_slots);
  final Int64List _queue = Int64List(CratePushGenerator.budget + 8);
  int _tail = 0;

  /// Where each depth starts in the queue.
  final List<int> _layers = [0];

  /// The chosen position and its fewest moves.
  int _start = 0;
  int moves = 0;

  /// How good the choice is: its moves, less for every crate left at home.
  int score = -1;
  int _spread = -1;

  bool _add(int state) {
    var h = (state * 0x9E3779B1) >>> 12 & (_slots - 1);
    while (_seen[h] != -1) {
      if (_seen[h] == state) return false;
      h = (h + 1) & (_slots - 1);
    }
    if (_tail >= CratePushGenerator.budget) return false;
    _seen[h] = state;
    _queue[_tail++] = state;
    return true;
  }

  /// Looks at positions layer by layer until [want] moves or the budget.
  void run() {
    var goals = 0;
    for (final (n, g) in room.goals.indexed) {
      goals |= g << (6 * n);
    }
    final playerShift = 6 * crates;
    final homes = room.goals.toSet();
    for (var p = 0; p < cells; p++) {
      if (!room.walls[p] && !homes.contains(p)) _add(goals | p << playerShift);
    }
    var head = 0;
    while (head < _tail && _layers.length <= want) {
      final end = _tail;
      _layers.add(end);
      for (; head < end; head++) {
        final s = _queue[head];
        final player = s >> playerShift;
        for (var d = 0; d < 4; d++) {
          // The step that led here went in direction d, from p to player.
          final p = _open[player * 4 + (d + 2) % 4];
          if (p < 0 || _crateAt(s, p) >= 0) continue;
          final walls = s & ((1 << playerShift) - 1);
          _add(walls | p << playerShift);
          final ahead = _open[player * 4 + d];
          if (ahead < 0) continue;
          final n = _crateAt(s, ahead);
          if (n >= 0) _add(_moved(walls, n, player) | p << playerShift);
        }
      }
      if (_tail >= CratePushGenerator.budget) break;
    }
  }

  int _crateAt(int s, int cell) {
    for (var n = 0; n < crates; n++) {
      if (s >> (6 * n) & 63 == cell) return n;
    }
    return -1;
  }

  /// [s] with crate [n] on [cell], sorted again.
  int _moved(int s, int n, int cell) {
    var out = 0;
    var k = 0;
    var placed = false;
    for (var m = 0; m < crates; m++) {
      if (m == n) continue;
      final c = s >> (6 * m) & 63;
      if (!placed && cell < c) {
        out |= cell << (6 * k++);
        placed = true;
      }
      out |= c << (6 * k++);
    }
    return placed ? out : out | cell << (6 * k);
  }

  /// How far the crates are from their nearest goals: more to push.
  int _distance(int s) {
    var sum = 0;
    for (var m = 0; m < crates; m++) {
      final c = s >> (6 * m) & 63;
      sum += [for (final g in room.goals) (g % room.w - c % room.w).abs() + (g ~/ room.w - c ~/ room.w).abs()]
          .reduce(math.min);
    }
    return sum;
  }

  int _home(int s) {
    var n = 0;
    for (var m = 0; m < crates; m++) {
      if (room.goals.contains(s >> (6 * m) & 63)) n++;
    }
    return n;
  }

  /// Chooses the start: as deep as wanted, with as many crates away from the
  /// goals as possible. The last, unfinished layer is still exact.
  bool pick(SeededRng rng) {
    for (var depth = math.min(want, _layers.length - 1); depth > 0; depth--) {
      final from = _layers[depth];
      final to = depth + 1 < _layers.length ? _layers[depth + 1] : _tail;
      if (to <= from) continue;
      for (var i = 0; i < 60; i++) {
        final s = _queue[from + rng.nextInt(to - from)];
        final value = depth - _home(s) * 5;
        final spread = _distance(s);
        if (value > score || value == score && spread > _spread) {
          _spread = spread;
          score = value;
          moves = depth;
          _start = s;
        }
      }
      if (depth <= score) break;
    }
    return score > 0;
  }

  CrateLevel toLevel() {
    final at = {for (var n = 0; n < crates; n++) _start >> (6 * n) & 63};
    final player = _start >> (6 * crates);
    final rows = [
      '#' * (room.w + 2),
      for (var y = 0; y < room.h; y++)
        '#${[for (var x = 0; x < room.w; x++) () {
            final i = y * room.w + x;
            final goal = room.goals.contains(i);
            if (room.walls[i]) return '#';
            if (at.contains(i)) return goal ? 'O' : 'o';
            if (i == player) return goal ? '+' : '@';
            return goal ? '.' : ' ';
          }()].join()}#',
      '#' * (room.w + 2),
    ];
    return CrateLevel.parse(rows, optimalMoves: moves);
  }
}
