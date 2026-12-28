import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class Slide15Level {
  const Slide15Level({
    required this.size,
    required this.tiles,
    required this.scrambleLength,
    this.picture,
    this.descending = false,
    this.route = SlideRoute.rows,
  });

  /// The way the numbers run over the solved board.
  final SlideRoute route;

  /// Whether the numbers have to run from high to low.
  final bool descending;

  final int size;

  /// Tile number per cell, row-major; 0 is the blank. Solved: 1..n-1 then 0.
  final List<int> tiles;

  /// Number of random legal moves used to scramble.
  final int scrambleLength;

  /// Index into `SlidePictures.all`, or null for a numbers-only level.
  final int? picture;
}

/// One tile moving from cell [from] to cell [to].
class SlideMove {
  const SlideMove(this.tile, this.from, this.to);

  final int tile;
  final int from;
  final int to;
}

/// Ways through the board that the numbers may follow when it is solved. All
/// of them leave the gap at the end of the way.
enum SlideRoute {
  rows('ROW BY ROW'),
  columns('COLUMN BY COLUMN'),
  snake('FOLLOW THE SNAKE'),
  spiral('AROUND TO THE MIDDLE');

  SlideRoute(this.label);

  final String label;

  /// The cells of a board of [size] in the order the numbers take.
  List<int> cells(int size) => switch (this) {
    rows => [for (var i = 0; i < size * size; i++) i],
    columns => [for (var i = 0; i < size * size; i++) i % size * size + i ~/ size],
    snake => [
      for (var r = 0; r < size; r++)
        for (var c = 0; c < size; c++) r * size + (r.isEven ? c : size - 1 - c),
    ],
    spiral => _spiral(size),
  };

  static List<int> _spiral(int size) {
    final out = <int>[0];
    var (x, y, d) = (0, 0, 1);
    while (out.length < size * size) {
      final (dx, dy) = _dirs[d];
      final (nx, ny) = (x + dx, y + dy);
      if (nx < 0 || ny < 0 || nx >= size || ny >= size || out.contains(ny * size + nx)) {
        d = (d + 1) % 4;
        continue;
      }
      (x, y) = (nx, ny);
      out.add(y * size + x);
    }
    return out;
  }
}

/// What a board looks like: numbers along a route, or a picture.
enum SlideFace { rows, columns, snake, spiral, picture }

const _dirs = [(0, -1), (1, 0), (0, 1), (-1, 0)];

abstract final class Slide15Generator {
  static const pictureCount = 4;

  /// 3x3 (levels 1–8) → 4x4 (9–20) → 5x5 (21–30).
  static int sizeFor(int level) {
    if (level < 8) return 3;
    if (level < 20) return 4;
    return 5;
  }

  static (int, int) _band(int size) => switch (size) {
    3 => (0, 7),
    4 => (8, 19),
    _ => (20, 29),
  };

  /// Scramble length rises within each size band.
  static int scrambleFor(int level) {
    final size = sizeFor(level);
    final (first, last) = _band(size);
    final t = (level - first) / (last - first);
    final (lo, hi) = switch (size) {
      3 => (12, 26),
      4 => (20, 46),
      _ => (28, 56),
    };
    return (lo + (hi - lo) * t).round();
  }

  /// The first two levels keep to plain rows, so the rules are clear.
  static SlideFace faceFor(LevelConfig c) => c.tier < 1 ? SlideFace.rows : c.vary(SlideFace.values);

  static List<int> solved(int size, {bool descending = false, SlideRoute route = SlideRoute.rows}) {
    final n = size * size;
    final out = List.filled(n, 0);
    for (final (i, cell) in route.cells(size).take(n - 1).indexed) {
      out[cell] = descending ? n - 1 - i : i + 1;
    }
    return out;
  }

  static Slide15Level generate(LevelConfig config) {
    final level = config.tier;
    final descending = config.has(LevelModifier.reverse);
    final size = sizeFor(level);
    final length = scrambleFor(level);
    final rng = SeededRng(config.seed);
    final face = faceFor(config);
    final picture = face == SlideFace.picture && !descending
        ? config.vary([for (var i = 0; i < pictureCount; i++) i], salt: 1)
        : null;
    final route = face == SlideFace.picture ? SlideRoute.rows : SlideRoute.values[face.index];
    final goal = solved(size, descending: descending, route: route);
    final tiles = [...goal];
    var blank = tiles.indexOf(0);
    var lastDir = -1;
    var applied = 0;
    while (applied < length || Slide15Logic.isSolved(tiles, descending: descending, route: route)) {
      final options = <int>[];
      for (var d = 0; d < 4; d++) {
        // Never undo the previous move immediately.
        if (lastDir >= 0 && d == (lastDir + 2) % 4) continue;
        final (dx, dy) = _dirs[d];
        final x = blank % size + dx;
        final y = blank ~/ size + dy;
        if (x >= 0 && y >= 0 && x < size && y < size) options.add(d);
      }
      final d = rng.pick(options);
      final (dx, dy) = _dirs[d];
      final next = blank + dy * size + dx;
      tiles[blank] = tiles[next];
      tiles[next] = 0;
      blank = next;
      lastDir = d;
      applied++;
    }
    return Slide15Level(
      size: size,
      tiles: tiles,
      scrambleLength: applied,
      picture: picture,
      descending: descending,
      route: route,
    );
  }
}

/// Pure sliding-puzzle rules.
class Slide15Logic {
  Slide15Logic(this.level) : tiles = [...level.tiles];

  final Slide15Level level;
  final List<int> tiles;

  /// The board as it should be.
  late final List<int> goal = Slide15Generator.solved(level.size, descending: level.descending, route: level.route);
  int moves = 0;

  int get size => level.size;
  int get blank => tiles.indexOf(0);
  bool get solved => isSolved(tiles, descending: level.descending, route: level.route);

  int get correctCount {
    var n = 0;
    for (var i = 0; i < tiles.length; i++) {
      if (tiles[i] != 0 && tiles[i] == goal[i]) n++;
    }
    return n;
  }

  /// Slides every tile between cell [i] and the blank (same row or column)
  /// one step towards the blank. Each tile moved counts as one move.
  List<SlideMove> tapCell(int i) {
    if (solved || i < 0 || i >= tiles.length) return const [];
    final b = blank;
    if (i == b) return const [];
    final bx = b % size;
    final by = b ~/ size;
    final ix = i % size;
    final iy = i ~/ size;
    int step;
    if (iy == by) {
      step = ix < bx ? -1 : 1;
    } else if (ix == bx) {
      step = iy < by ? -size : size;
    } else {
      return const [];
    }
    final result = <SlideMove>[];
    var hole = b;
    while (hole != i) {
      final from = hole + step;
      result.add(SlideMove(tiles[from], from, hole));
      tiles[hole] = tiles[from];
      tiles[from] = 0;
      hole = from;
    }
    moves += result.length;
    return result;
  }

  /// Swipe in direction ([dx], [dy]): the tile on the opposite side of the
  /// blank slides into it.
  List<SlideMove> swipe(int dx, int dy) {
    final b = blank;
    final x = b % size - dx;
    final y = b ~/ size - dy;
    if (x < 0 || y < 0 || x >= size || y >= size) return const [];
    return tapCell(y * size + x);
  }

  static bool isSolved(List<int> tiles, {bool descending = false, SlideRoute route = SlideRoute.rows}) {
    final n = tiles.length;
    var size = 1;
    while (size * size < n) {
      size++;
    }
    final goal = Slide15Generator.solved(size, descending: descending, route: route);
    for (var i = 0; i < n; i++) {
      if (tiles[i] != goal[i]) return false;
    }
    return true;
  }

  /// Standard solvability test (inversions + blank row parity).
  static bool isSolvable(List<int> tiles, int size) {
    var inversions = 0;
    for (var i = 0; i < tiles.length; i++) {
      if (tiles[i] == 0) continue;
      for (var j = i + 1; j < tiles.length; j++) {
        if (tiles[j] != 0 && tiles[j] < tiles[i]) inversions++;
      }
    }
    if (size.isOdd) return inversions.isEven;
    final blankRowFromBottom = size - tiles.indexOf(0) ~/ size;
    return blankRowFromBottom.isOdd ? inversions.isEven : inversions.isOdd;
  }

  /// Generous thresholds: human strategies need more moves than the scramble.
  /// [tight] lowers both in later Worlds.
  static (int three, int two) thresholds(int scramble, {double tight = 1}) =>
      (((scramble * 3 ~/ 2 + 10) * tight).round(), ((scramble * 3 + 20) * tight).round());

  static int stars(int moves, int scramble, {double tight = 1}) {
    final (three, two) = thresholds(scramble, tight: tight);
    return starsLowerBetter(moves, three, two);
  }

  static int score(int moves, int scramble, Duration time) =>
      (scramble * 40 - moves * 5 - time.inSeconds).clamp(10, 99999);
}
