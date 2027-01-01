import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Palette indices used for distractor tiles and digits (saturated accents).
const List<int> kHuntTileColors = [6, 11, 5, 7, 8, 13, 12, 10];

class NumberHuntLevel {
  const NumberHuntLevel({
    required this.size,
    required this.numbers,
    required this.tileColors,
    required this.textColors,
    this.first = 1,
    this.down = false,
    this.step = 1,
  });

  /// Distance from one number to the next.
  final int step;

  /// Grid is [size] x [size].
  final int size;

  /// Number (1..N) per cell, row-major. A permutation of 1..N.
  final List<int> numbers;

  /// Palette index per cell for the tile, or -1 for the plain tile.
  final List<int> tileColors;

  /// Palette index per cell for the digit, or -1 for plain white.
  final List<int> textColors;

  /// Smallest number on the board, and whether the hunt runs downwards.
  final int first;
  final bool down;

  /// What a cell with the [n]th number to find (1..N) shows.
  int label(int n) => first + (down ? count - n : n - 1) * step;

  int get count => size * size;
  bool get hasDistractors => tileColors.any((c) => c >= 0);
}

/// How the coloured tiles lie on the board.
enum HuntPaint {
  confetti,
  rows,
  columns,
  checker,
  frames,
  two;

  /// Place in the colour list for a cell, or null for any.
  int? group(int i, int size) {
    final (x, y) = (i % size, i ~/ size);
    return switch (this) {
      confetti => null,
      rows => y,
      columns => x,
      checker => (x + y) % 2,
      frames => [x, y, size - 1 - x, size - 1 - y].reduce(math.min),
      two => x * 2 < size ? 0 : 1,
    };
  }
}

abstract final class NumberHuntGenerator {
  /// 3x3 up to 6x6 across the 30 levels.
  static int sizeFor(int level) {
    if (level < 5) return 3;
    if (level < 12) return 4;
    if (level < 20) return 5;
    return 6;
  }

  /// Share of cells that get a coloured distractor tile (0 before level 8).
  static double distractorShareFor(int level) => level < 8 ? 0 : math.min(1, 0.3 + (level - 8) * 0.05);

  /// From this tier on the numbers no longer start at 1.
  static const offsetFrom = 13;

  /// Boards that count in steps turn up from here on.
  static const stepsFrom = 1;

  static int _stepFor(LevelConfig config, int n) {
    if (config.tier < stepsFrom) return 1;
    var step = config.vary(const [1, 2, 1, 3, 5]);
    while (step > 1 && step * n > 90) {
      step--;
    }
    return step;
  }

  static NumberHuntLevel generate(LevelConfig config) {
    final level = config.tier;
    final size = sizeFor(level);
    final n = size * size;
    final rng = SeededRng(config.seed);
    final numbers = List.generate(n, (i) => i + 1);
    rng.shuffle(numbers);
    final share = config.has(LevelModifier.decoys) ? 1.0 : distractorShareFor(level);
    final tiles = List.filled(n, -1);
    final texts = List.filled(n, -1);
    final paint = config.vary(HuntPaint.values, salt: 1);
    final colors = [...kHuntTileColors];
    rng.shuffle(colors);
    final step = _stepFor(config, n);
    if (share > 0) {
      for (var i = 0; i < n; i++) {
        final group = paint.group(i, size);
        if (rng.chance(share)) tiles[i] = group == null ? rng.pick(kHuntTileColors) : colors[group];
        // Later levels also tint digits so colour never hints at order.
        if (level >= 16 && rng.chance(0.5)) texts[i] = rng.pick(kHuntTileColors);
        if (texts[i] == tiles[i] && texts[i] >= 0) texts[i] = -1;
      }
    }
    return NumberHuntLevel(
      size: size,
      numbers: numbers,
      tileColors: tiles,
      textColors: texts,
      first: level < offsetFrom ? step : rng.range(2, 99 - n * step),
      step: step,
      down: config.has(LevelModifier.reverse),
    );
  }
}

enum HuntTap { ignored, correct, wrong, done }

/// Pure rules: tap 1..N in order.
class NumberHuntLogic {
  NumberHuntLogic(this.level) : found = List.filled(level.count, false);

  final NumberHuntLevel level;
  final List<bool> found;
  int next = 1;
  int mistakes = 0;

  bool get done => next > level.count;
  double get progress => (next - 1) / level.count;

  HuntTap tap(int cell) {
    if (done || cell < 0 || cell >= level.count || found[cell]) return HuntTap.ignored;
    if (level.numbers[cell] != next) {
      mistakes++;
      return HuntTap.wrong;
    }
    found[cell] = true;
    next++;
    return done ? HuntTap.done : HuntTap.correct;
  }

  /// Seconds added to the clock per wrong tap.
  static const penaltySeconds = 2.0;

  /// Time for stars: play time plus penalties, in seconds.
  static double scoredSeconds(Duration time, int mistakes) => time.inMilliseconds / 1000 + mistakes * penaltySeconds;

  /// 3 stars under ~1.2 s per number (+3 s), 2 stars under ~2 s per number (+6 s).
  static (double three, double two) thresholds(int count) => (3 + count * 1.2, 6 + count * 2.0);

  /// [tight] shortens both limits.
  static int stars(Duration time, int mistakes, int count, {double tight = 1}) {
    final (three, two) = thresholds(count);
    return starsLowerBetter(scoredSeconds(time, mistakes), three * tight, two * tight);
  }

  static int score(Duration time, int mistakes, int count) =>
      (count * 40 - (scoredSeconds(time, mistakes) * 5).round()).clamp(10, 99999);
}

/// Grid geometry in logical pixels (180x320 canvas).
class NumberHuntLayout {
  NumberHuntLayout(this.size, {double width = 180, double height = 320, double top = 48}) {
    cell = math.min(48, math.min((width - 8) ~/ size, (height - top - 16) ~/ size)).toDouble();
    left = ((width - size * cell) / 2).floorToDouble();
    this.top = (top + (height - top - size * cell) / 2).floorToDouble();
  }

  final int size;
  late final double cell;
  late final double left;
  late final double top;

  (double x, double y) origin(int i) => (left + (i % size) * cell, top + (i ~/ size) * cell);

  (double x, double y) center(int i) {
    final (x, y) = origin(i);
    return (x + cell / 2, y + cell / 2);
  }

  int? hit(double x, double y) {
    final c = ((x - left) / cell).floor();
    final r = ((y - top) / cell).floor();
    if (c < 0 || r < 0 || c >= size || r >= size) return null;
    return r * size + c;
  }
}
