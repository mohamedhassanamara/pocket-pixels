import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class PixelPairsLevel {
  const PixelPairsLevel({required this.cols, required this.rows, required this.cards});

  final int cols;
  final int rows;

  /// Symbol id per cell, row-major. Each id appears exactly twice.
  final List<int> cards;

  int get pairs => cards.length ~/ 2;
}

abstract final class PixelPairsGenerator {
  /// Grid sizes from 2x3 up to 6x6 across the 30 levels.
  static (int cols, int rows) sizeFor(int level) {
    if (level < 3) return (2, 3);
    if (level < 8) return (3, 4);
    if (level < 14) return (4, 4);
    if (level < 20) return (4, 5);
    if (level < 26) return (5, 6);
    return (6, 6);
  }

  static PixelPairsLevel generate(LevelConfig config, {int symbolCount = 18}) {
    final (cols, rows) = sizeFor(config.isEndless ? 15 : config.levelIndex);
    final rng = SeededRng(config.seed);
    final pairs = cols * rows ~/ 2;
    final symbols = rng.sample(List.generate(symbolCount, (i) => i), pairs);
    final cards = [...symbols, ...symbols];
    rng.shuffle(cards);
    return PixelPairsLevel(cols: cols, rows: rows, cards: cards);
  }
}

enum FlipOutcome { ignored, first, match, mismatch }

/// Pure rules for the card-matching game.
class PixelPairsLogic {
  PixelPairsLogic(this.level) : matched = List.filled(level.cards.length, false);

  final PixelPairsLevel level;
  final List<bool> matched;
  int? first;
  int? second;
  int mismatches = 0;
  int flips = 0;

  bool isFaceUp(int i) => matched[i] || i == first || i == second;
  bool get waitingToHide => second != null;
  int get matchedPairs => matched.where((m) => m).length ~/ 2;
  bool get done => matchedPairs == level.pairs;

  FlipOutcome flip(int i) {
    if (i < 0 || i >= matched.length || waitingToHide || isFaceUp(i)) return FlipOutcome.ignored;
    flips++;
    if (first == null) {
      first = i;
      return FlipOutcome.first;
    }
    if (level.cards[first!] == level.cards[i]) {
      matched[first!] = true;
      matched[i] = true;
      first = null;
      return FlipOutcome.match;
    }
    second = i;
    mismatches++;
    return FlipOutcome.mismatch;
  }

  /// Turns a mismatched pair back over.
  void hideMismatch() {
    first = null;
    second = null;
  }

  /// 3 stars for at most one mismatch per pair, 2 for two per pair.
  static int stars(int mismatches, int pairs) => starsLowerBetter(mismatches, pairs, pairs * 2);

  static int score(int mismatches, int pairs, Duration time) =>
      (pairs * 100 - mismatches * 25 - time.inSeconds).clamp(10, 99999);
}
