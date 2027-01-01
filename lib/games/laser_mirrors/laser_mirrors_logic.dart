import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

enum LaserKind {
  empty,

  /// Turns the beam. Tap to rotate.
  mirror,

  /// Turns half of the beam and lets the other half through. Tap to rotate.
  splitter,

  /// A place for a loose mirror from the tray.
  socket,

  /// Lights up when the beam passes through.
  crystal,
  block,
}

/// A piece of light: the beam crosses a cell coming in along one direction and
/// leaving along another (null when it ends there).
typedef LaserStep = ({int cell, int inDir, int? outDir});

class LaserLevel {
  const LaserLevel({
    required this.cols,
    required this.rows,
    required this.source,
    required this.kinds,
    required this.start,
    required this.tray,
    required this.solution,
    required this.best,
  });

  final int cols;
  final int rows;

  /// Row in which the beam enters from the left.
  final int source;
  final List<LaserKind> kinds;

  /// Leaning per cell: 0 is `/`, 1 is `\`, -1 is an empty socket.
  final List<int> start;

  /// Loose mirrors at hand.
  final int tray;

  /// The arrangement the level was built from.
  final List<int> solution;

  /// Fewest taps that light every crystal.
  final int best;

  int get crystals => kinds.where((k) => k == LaserKind.crystal).length;
}

abstract final class LaserRules {
  // Directions: 0 up, 1 right, 2 down, 3 left.
  static const _dx = [0, 1, 0, -1];
  static const _dy = [-1, 0, 1, 0];

  static int turn(int dir, int lean) => lean == 0 ? dir ^ 1 : 3 - dir;

  static int? next(int cell, int dir, int cols, int rows) {
    final x = cell % cols + _dx[dir];
    final y = cell ~/ cols + _dy[dir];
    return x < 0 || y < 0 || x >= cols || y >= rows ? null : y * cols + x;
  }

  /// Follows the beam and everything split off from it.
  static List<LaserStep> trace(int cols, int rows, int source, List<LaserKind> kinds, List<int> lean) {
    final out = <LaserStep>[];
    final seen = <int>{};
    final todo = [(source * cols, 1)];
    while (todo.isNotEmpty) {
      var (cell, dir) = todo.removeLast();
      while (seen.add(cell * 4 + dir)) {
        final k = kinds[cell];
        if (k == LaserKind.block) {
          out.add((cell: cell, inDir: dir, outDir: null));
          break;
        }
        var to = dir;
        if (lean[cell] >= 0 && (k == LaserKind.mirror || k == LaserKind.socket || k == LaserKind.splitter)) {
          to = turn(dir, lean[cell]);
          if (k == LaserKind.splitter) {
            out.add((cell: cell, inDir: dir, outDir: dir));
            final through = next(cell, dir, cols, rows);
            if (through != null) todo.add((through, dir));
          }
        }
        out.add((cell: cell, inDir: dir, outDir: to));
        final n = next(cell, to, cols, rows);
        if (n == null) break;
        cell = n;
        dir = to;
      }
    }
    return out;
  }

  static bool solves(int cols, int rows, int source, List<LaserKind> kinds, List<int> lean) {
    final lit = {for (final s in trace(cols, rows, source, kinds, lean)) s.cell};
    for (var i = 0; i < kinds.length; i++) {
      if (kinds[i] == LaserKind.crystal && !lit.contains(i)) return false;
    }
    return true;
  }

  /// Taps to get one cell from lean [a] to [b]. A socket goes empty, `/`, `\`.
  static int taps(LaserKind kind, int a, int b) => kind == LaserKind.socket ? (b - a + 3) % 3 : (a == b ? 0 : 1);

  /// Tries every arrangement and returns the fewest taps to solve, or null.
  static int? fewestTaps(int cols, int rows, int source, List<LaserKind> kinds, List<int> start, int tray) {
    final cells = [
      for (var i = 0; i < kinds.length; i++)
        if (kinds[i] == LaserKind.mirror || kinds[i] == LaserKind.splitter || kinds[i] == LaserKind.socket) i,
    ];
    final lean = List.of(start);
    int? best;
    void go(int n, int used, int cost) {
      if (best != null && cost >= best!) return;
      if (n == cells.length) {
        if (solves(cols, rows, source, kinds, lean)) best = cost;
        return;
      }
      final i = cells[n];
      final socket = kinds[i] == LaserKind.socket;
      // The present lean first, so cheap answers are found early.
      for (final v in {start[i], if (socket) -1, 0, 1}) {
        if (socket && v >= 0 && used >= tray) continue;
        lean[i] = v;
        go(n + 1, used + (socket && v >= 0 ? 1 : 0), cost + taps(kinds[i], start[i], v));
      }
      lean[i] = start[i];
    }

    go(0, 0, 0);
    return best;
  }
}

/// Where the bricks stand.
enum LaserWalls {
  scattered,
  edge,
  middle,
  row,
  column;

  /// Lower comes first; ties are drawn.
  int order(int x, int y, int cols, int rows, int line) => switch (this) {
    scattered => 0,
    edge => [x, y, cols - 1 - x, rows - 1 - y].reduce(math.min),
    middle => (x - cols ~/ 2).abs() + (y - rows ~/ 2).abs(),
    row => (y - line % rows).abs(),
    column => (x - line % cols).abs(),
  };
}

/// What a level is mostly made of.
enum LaserMix { mirrors, sockets, bricks, crystals }

abstract final class LaserGenerator {
  static LaserLevel generate(LevelConfig c) {
    final rng = SeededRng(c.seed);
    final tier = c.tier;
    final cols = tier < 5
        ? 5
        : tier < 14
        ? 6
        : 7;
    // Tall, square and flat fields.
    final rows = cols + c.vary<int>(const [1, 0, 2], salt: 1);
    final walls = c.vary(LaserWalls.values);
    final mix = c.vary(LaserMix.values, salt: 2);
    final mirrors = c.lerpInt(2, 6).clamp(2, 7);
    final splitters = tier < 8 ? 0 : (tier < 20 ? 1 : 2);
    final sockets = tier < 12 ? 0 : (tier < 22 ? 1 : 2) + (mix == LaserMix.sockets ? 1 : 0);
    final crystals = 1 + splitters + (tier >= 3 ? 1 : 0) + (tier >= 16 ? 1 : 0) + (mix == LaserMix.crystals ? 1 : 0);
    // Wanted taps drop slowly, so the search always ends.
    for (var n = 0; ; n++) {
      final want = ((mirrors + splitters) * 0.6 + sockets).round() - n ~/ 400;
      final l = _try(
        rng,
        cols,
        rows,
        mirrors: mirrors,
        splitters: splitters,
        sockets: sockets,
        crystals: crystals,
        decoys: c.lerpInt(0, 2),
        blocks: c.lerpInt(1, 5) + (mix == LaserMix.bricks ? 3 : 0),
        walls: walls,
        want: want < 1 ? 1 : want,
      );
      if (l != null) return l;
    }
  }

  static LaserLevel? _try(
    SeededRng rng,
    int cols,
    int rows, {
    required int mirrors,
    required int splitters,
    required int sockets,
    required int crystals,
    required int decoys,
    required int blocks,
    required LaserWalls walls,
    required int want,
  }) {
    final kinds = List.filled(cols * rows, LaserKind.empty);
    final lean = List.filled(cols * rows, 0);
    final source = rng.range(1, rows - 2);

    // Draw a finished beam first: put pieces in its way one after another.
    final pieces = [
      for (var i = 0; i < mirrors; i++) LaserKind.mirror,
      for (var i = 0; i < splitters; i++) LaserKind.splitter,
    ];
    rng.shuffle(pieces);
    for (final piece in pieces) {
      final path = LaserRules.trace(cols, rows, source, kinds, lean);
      final count = <int, int>{};
      for (final s in path) {
        count[s.cell] = (count[s.cell] ?? 0) + 1;
      }
      // Late cells of the beam make longer, winding paths.
      final free = [
        for (final s in path)
          if (kinds[s.cell] == LaserKind.empty && count[s.cell] == 1 && s.cell % cols > 0) s.cell,
      ];
      if (free.isEmpty) return null;
      final late = free.skip(free.length ~/ 3).toList();
      final cell = rng.pick(late);
      kinds[cell] = piece;
      lean[cell] = rng.nextInt(2);
    }
    final path = LaserRules.trace(cols, rows, source, kinds, lean);
    final lit = {for (final s in path) s.cell};
    for (var i = 0; i < kinds.length; i++) {
      if (kinds[i] != LaserKind.empty && !lit.contains(i)) return null;
    }

    // Crystals sit on the lit path, the last cells of the beam first.
    final spots = {
      for (final s in path.reversed)
        if (kinds[s.cell] == LaserKind.empty) s.cell,
    }.toList();
    if (spots.length < crystals + 3) return null;
    final placed = <int>[];
    for (var i = 0; i < crystals; i++) {
      final from = i == 0 ? 0 : (spots.length * i) ~/ (crystals + 1);
      final cell = spots[from + rng.nextInt(2)];
      if (placed.contains(cell)) return null;
      placed.add(cell);
      kinds[cell] = LaserKind.crystal;
    }

    // Some mirrors become empty sockets, with decoy sockets beside them.
    final own = [
      for (var i = 0; i < kinds.length; i++)
        if (kinds[i] == LaserKind.mirror) i,
    ];
    rng.shuffle(own);
    for (final i in own.take(sockets)) {
      kinds[i] = LaserKind.socket;
    }
    final dark = [
      for (var i = 0; i < kinds.length; i++)
        if (!lit.contains(i)) i,
    ];
    rng.shuffle(dark);
    if (dark.length < sockets + decoys + blocks) return null;
    final solution = List.of(lean);
    for (var i = 0; i < sockets; i++) {
      final d = dark.removeLast();
      kinds[d] = LaserKind.socket;
      solution[d] = -1;
    }
    for (var i = 0; i < decoys; i++) {
      kinds[dark.removeLast()] = LaserKind.mirror;
    }
    final line = rng.nextInt(cols * rows);
    int rank(int i) => walls.order(i % cols, i ~/ cols, cols, rows, line);
    final place = {for (final (n, i) in dark.indexed) i: n};
    dark.sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : place[a]! - place[b]!);
    for (final i in dark.take(blocks)) {
      kinds[i] = LaserKind.block;
    }

    final start = [
      for (final (i, k) in kinds.indexed)
        switch (k) {
          LaserKind.socket => -1,
          LaserKind.mirror || LaserKind.splitter => rng.chance(0.75) ? 1 - solution[i] : solution[i],
          _ => 0,
        },
    ];
    final best = LaserRules.fewestTaps(cols, rows, source, kinds, start, sockets);
    if (best == null || best < want) return null;
    return LaserLevel(
      cols: cols,
      rows: rows,
      source: source,
      kinds: kinds,
      start: start,
      tray: sockets,
      solution: solution,
      best: best,
    );
  }
}

class LaserMirrors {
  LaserMirrors(this.level, {this.tight = 1}) : lean = List.of(level.start) {
    _trace();
  }

  final LaserLevel level;

  /// Lowers the limits for stars in later Worlds.
  final double tight;
  final List<int> lean;
  int taps = 0;
  late List<LaserStep> beam;
  late Set<int> lit;

  int get loose {
    var used = 0;
    for (var i = 0; i < lean.length; i++) {
      if (level.kinds[i] == LaserKind.socket && lean[i] >= 0) used++;
    }
    return level.tray - used;
  }

  bool isLit(int cell) => lit.contains(cell);
  int get litCrystals => [
    for (var i = 0; i < level.kinds.length; i++)
      if (level.kinds[i] == LaserKind.crystal && isLit(i)) i,
  ].length;
  bool get solved => litCrystals == level.crystals;

  void _trace() {
    beam = LaserRules.trace(level.cols, level.rows, level.source, level.kinds, lean);
    lit = {for (final s in beam) s.cell};
  }

  /// Rotates a piece, or steps a socket through empty, `/` and `\`. False when
  /// nothing can turn here or the tray is empty.
  bool tap(int cell) {
    if (solved) return false;
    switch (level.kinds[cell]) {
      case LaserKind.mirror || LaserKind.splitter:
        lean[cell] = 1 - lean[cell];
      case LaserKind.socket:
        if (lean[cell] < 0 && loose == 0) return false;
        lean[cell] = lean[cell] == 1 ? -1 : lean[cell] + 1;
      case LaserKind.empty || LaserKind.crystal || LaserKind.block:
        return false;
    }
    taps++;
    _trace();
    return true;
  }

  int get threeStars => threeStarsFor(level.best, tight);
  int get twoStars => ((level.best * 3 + 4) * tight).ceil();

  /// Never below one tap more than the best solution.
  static int threeStarsFor(int best, double tight) => math.max(best + 1, (((best * 1.6).ceil() + 2) * tight).ceil());
  int get stars => starsLowerBetter(taps, threeStars, twoStars);
  int get score => (400 + level.best * 40 - (taps - level.best) * 10).clamp(100, 9999);
}
