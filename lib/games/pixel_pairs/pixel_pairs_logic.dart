import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class PixelPairsLevel {
  const PixelPairsLevel({
    required this.cols,
    required this.rows,
    required this.cards,
    this.swapEvery = 0,
    this.seed = 0,
  });

  final int cols;
  final int rows;

  /// Symbol id per cell, row-major. Each id appears exactly twice; -1 is a
  /// place without a card.
  final List<int> cards;

  /// After this many mismatches two closed cards trade places; 0 is never.
  final int swapEvery;
  final int seed;

  int get pairs => cards.where((c) => c >= 0).length ~/ 2;
}

/// Shapes of the table. The number of cards never depends on the shape.
enum PairsTable {
  block,
  flipped,
  corners,
  window,
  both;

  /// Columns, rows and empty places for [cards] cards whose plain grid is
  /// [plain], or null where the shape does not work out.
  (int cols, int rows, Set<int> gaps)? fit(int cards, (int, int) plain) {
    final (pc, pr) = plain;
    if (this == block) return (pc, pr, const {});
    if (this == flipped) return pc == pr || pr > 6 ? null : (pr, pc, const {});
    (int, int, Set<int>)? best;
    for (var cols = 3; cols <= 6; cols++) {
      for (var rows = cols; rows <= 8; rows++) {
        final gaps = {
          if (this != window) ...{0, cols - 1, (rows - 1) * cols, rows * cols - 1},
          if (this != corners)
            for (final r in {(rows - 1) ~/ 2, rows ~/ 2})
              for (final c in {(cols - 1) ~/ 2, cols ~/ 2}) r * cols + c,
        };
        if (cols * rows - gaps.length != cards) continue;
        if (best == null || rows - cols < best.$2 - best.$1) best = (cols, rows, gaps);
      }
    }
    return best;
  }
}

abstract final class PixelPairsGenerator {
  /// Grid sizes from 2x3 up to 6x6 by [tier] (see [LevelConfig.tier]).
  static (int cols, int rows) sizeFor(int tier) => switch (tier) {
    < 2 => (2, 3),
    < 4 => (2, 4),
    < 8 => (3, 4),
    < 13 => (4, 4),
    < 18 => (4, 5),
    < 22 => (4, 6),
    < 27 => (5, 6),
    _ => (6, 6),
  };

  /// Restless cards from World 6 on: rarely at first, then more often.
  static int swapEveryFor(int tier) => tier < 15 ? 0 : math.max(3, 8 - (tier - 15) ~/ 4);

  static PixelPairsLevel generate(LevelConfig config, {int symbolCount = 18}) {
    final plain = sizeFor(config.tier);
    final count = plain.$1 * plain.$2;
    final tables = [for (final t in PairsTable.values) ?t.fit(count, plain)];
    final (cols, rows, gaps) = config.vary(tables);
    final rng = SeededRng(config.seed);
    final pairs = count ~/ 2;
    final symbols = rng.sample(List.generate(symbolCount, (i) => i), pairs);
    final cards = [...symbols, ...symbols];
    rng.shuffle(cards);
    for (final g in gaps.toList()..sort()) {
      cards.insert(g, -1);
    }
    return PixelPairsLevel(
      cols: cols,
      rows: rows,
      cards: cards,
      swapEvery: swapEveryFor(config.tier),
      seed: config.seed,
    );
  }
}

enum FlipOutcome { ignored, first, match, mismatch }

/// Pure rules for the card-matching game.
class PixelPairsLogic {
  PixelPairsLogic(this.level)
    : cards = [...level.cards],
      matched = [for (final c in level.cards) c < 0],
      _rng = SeededRng(level.seed ^ 0x51AB);

  final PixelPairsLevel level;

  /// Where the symbols are now.
  final List<int> cards;
  final List<bool> matched;
  final SeededRng _rng;
  int? first;
  int? second;
  int mismatches = 0;
  int flips = 0;

  bool isFaceUp(int i) => matched[i] || i == first || i == second;
  bool get waitingToHide => second != null;
  int get matchedPairs => level.pairs - matched.where((m) => !m).length ~/ 2;
  bool get done => matchedPairs == level.pairs;

  FlipOutcome flip(int i) {
    if (i < 0 || i >= matched.length || waitingToHide || isFaceUp(i)) return FlipOutcome.ignored;
    flips++;
    if (first == null) {
      first = i;
      return FlipOutcome.first;
    }
    if (cards[first!] == cards[i]) {
      matched[first!] = true;
      matched[i] = true;
      first = null;
      return FlipOutcome.match;
    }
    second = i;
    mismatches++;
    return FlipOutcome.mismatch;
  }

  /// Turns a mismatched pair back over. Returns the two cards that traded
  /// places afterwards, if any did.
  (int, int)? hideMismatch() {
    first = null;
    second = null;
    if (level.swapEvery == 0 || mismatches % level.swapEvery != 0) return null;
    final closed = [
      for (var i = 0; i < cards.length; i++)
        if (!matched[i]) i,
    ];
    final a = closed.removeAt(_rng.nextInt(closed.length));
    final b = _rng.pick(closed);
    final t = cards[a];
    cards[a] = cards[b];
    cards[b] = t;
    return (a, b);
  }

  /// 3 stars for at most one mismatch per pair, 2 for two per pair.
  /// [tight] lowers both limits in later Worlds.
  static int stars(int mismatches, int pairs, {double tight = 1}) =>
      starsLowerBetter(mismatches, pairs * tight, pairs * 2 * tight);

  static int score(int mismatches, int pairs, Duration time) =>
      (pairs * 100 - mismatches * 25 - time.inSeconds).clamp(10, 99999);
}
