import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class Slide15Level {
  const Slide15Level({
    required this.size,
    required this.tiles,
    required this.scrambleLength,
    this.picture,
    this.descending = false,
  });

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

  /// The last few levels of each band show a picture instead of numbers.
  static bool isPictureLevel(int level) => (level >= 5 && level < 8) || level >= 14 && level < 20 || level >= 25;

  static List<int> solved(int size, {bool descending = false}) => [
    for (var i = 1; i < size * size; i++)
      if (descending) size * size - i else i,
    0,
  ];

  static Slide15Level generate(LevelConfig config) {
    final level = config.tier;
    final descending = config.has(LevelModifier.reverse);
    final size = sizeFor(level);
    final length = scrambleFor(level);
    final rng = SeededRng(config.seed);
    final goal = solved(size, descending: descending);
    final tiles = [...goal];
    var blank = tiles.length - 1;
    var lastDir = -1;
    var applied = 0;
    while (applied < length || Slide15Logic.isSolved(tiles, descending: descending)) {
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
      picture: isPictureLevel(level) && !descending ? rng.nextInt(pictureCount) : null,
      descending: descending,
    );
  }
}

/// Pure sliding-puzzle rules.
class Slide15Logic {
  Slide15Logic(this.level) : tiles = [...level.tiles];

  final Slide15Level level;
  final List<int> tiles;
  int moves = 0;

  int get size => level.size;
  int get blank => tiles.indexOf(0);
  bool get solved => isSolved(tiles, descending: level.descending);

  int get correctCount {
    var n = 0;
    for (var i = 0; i < tiles.length - 1; i++) {
      if (tiles[i] == (level.descending ? tiles.length - 1 - i : i + 1)) n++;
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

  static bool isSolved(List<int> tiles, {bool descending = false}) {
    for (var i = 0; i < tiles.length - 1; i++) {
      if (tiles[i] != (descending ? tiles.length - 1 - i : i + 1)) return false;
    }
    return tiles.last == 0;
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
