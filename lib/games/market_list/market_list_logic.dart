import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class MarketLevel {
  const MarketLevel({
    required this.list,
    required this.shelf,
    required this.cols,
    required this.ordered,
    required this.memoTime,
    this.backwards = false,
  });

  /// Whether the last food of the list comes first.
  final bool backwards;

  /// Food ids to remember, in listed order.
  final List<int> list;

  /// Food id per shelf slot (row-major). Ids are distinct.
  final List<int> shelf;
  final int cols;

  /// When true the items must be picked in the listed order.
  final bool ordered;

  /// Seconds the list is shown before picking starts automatically.
  final double memoTime;

  /// Place on the list of the [n]th food to pick.
  int wanted(int n) => backwards ? list.length - 1 - n : n;

  int get rows => shelf.length ~/ cols;
}

abstract final class MarketGenerator {
  /// The first lists may be picked in any order. From here on one in three has
  /// to be picked in order, and from [mostlyOrderedFrom] on two in three.
  static const orderedFrom = 2;
  static const mostlyOrderedFrom = 15;

  /// Shelf grids that take turns: about 9, then 12, then 16 places.
  static List<(int cols, int rows)> shelvesFor(int level) {
    if (level < 8) return const [(3, 3), (4, 2), (2, 4)];
    if (level < 18) return const [(4, 3), (3, 4)];
    return const [(4, 4), (3, 5)];
  }

  static MarketLevel generate(LevelConfig config, {required int foodCount}) {
    final rng = SeededRng(config.seed);
    final level = config.tier;
    final (cols, rows) = config.vary(shelvesFor(level), salt: 1);
    final listLen = config.lerpInt(3, 8).clamp(3, 8);
    final backwards = config.has(LevelModifier.reverse);
    final late = level >= mostlyOrderedFrom;
    final ordered =
        backwards || level >= orderedFrom && config.vary(late ? const [true, true, false] : const [true, false, false]);
    // A little more time for the order early on, a little less without it later.
    final time = ordered && !late ? 1.15 : (!ordered && late ? 0.85 : 1.0);
    final shelf = rng.sample(List.generate(foodCount, (i) => i), cols * rows);
    // The first listLen sampled ids form the list; the rest are decoys.
    final list = shelf.take(listLen).toList();
    rng.shuffle(shelf);
    return MarketLevel(
      list: list,
      shelf: shelf,
      cols: cols,
      ordered: ordered,
      backwards: backwards,
      memoTime: (1.5 + listLen * config.lerp(1.6, 1.1) * time) * config.pace,
    );
  }
}

enum MarketPhase { memorize, pick, done, failed }

enum PickOutcome { ignored, correct, wrong, outOfOrder, cleared, failed }

/// Pure rules for Market List.
class MarketLogic {
  MarketLogic(this.level);

  static const lives = 3;

  /// Minimum seconds the list must be shown before it can be skipped.
  static const minMemo = 1.0;

  final MarketLevel level;
  MarketPhase phase = MarketPhase.memorize;
  double memoElapsed = 0;
  final Set<int> picked = {}; // shelf slots
  final Set<int> wrong = {}; // shelf slots holding decoys that were tapped
  int mistakes = 0;

  int get livesLeft => lives - mistakes;
  int get nextIndex => picked.length;
  double get memoLeft => (level.memoTime - memoElapsed).clamp(0, level.memoTime);

  /// Advances the memorise timer. Returns true when picking begins.
  bool tick(double dt) {
    if (phase != MarketPhase.memorize) return false;
    memoElapsed += dt;
    if (memoElapsed >= level.memoTime) {
      phase = MarketPhase.pick;
      return true;
    }
    return false;
  }

  /// Ends the memorise phase early. Returns true if it did.
  bool ready() {
    if (phase != MarketPhase.memorize || memoElapsed < minMemo) return false;
    phase = MarketPhase.pick;
    return true;
  }

  PickOutcome pick(int slot) {
    if (phase != MarketPhase.pick || slot < 0 || slot >= level.shelf.length) return PickOutcome.ignored;
    if (picked.contains(slot) || wrong.contains(slot)) return PickOutcome.ignored;
    final food = level.shelf[slot];
    final listIndex = level.list.indexOf(food);
    PickOutcome miss(PickOutcome o) {
      mistakes++;
      if (mistakes >= lives) {
        phase = MarketPhase.failed;
        return PickOutcome.failed;
      }
      return o;
    }

    if (listIndex < 0) {
      wrong.add(slot);
      return miss(PickOutcome.wrong);
    }
    if (level.ordered && listIndex != level.wanted(nextIndex)) return miss(PickOutcome.outOfOrder);
    picked.add(slot);
    if (picked.length == level.list.length) {
      phase = MarketPhase.done;
      return PickOutcome.cleared;
    }
    return PickOutcome.correct;
  }

  /// 0 mistakes → 3, 1 → 2, 2 → 1; a third mistake fails the level.
  static int stars(int mistakes) => starsLowerBetter(mistakes, 0, 1);

  static int score(MarketLevel level, int mistakes, Duration time) =>
      (level.list.length * (level.ordered ? 80 : 60) - mistakes * 40 - time.inSeconds).clamp(10, 99999);
}
