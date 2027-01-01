import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class NBackLevel {
  const NBackLevel({required this.n, required this.positions, required this.interval, this.ghosts = const []});

  /// Cell of the hollow block that lights up along with each step, or empty.
  final List<int> ghosts;

  /// How many steps back to compare.
  final int n;

  /// Cell (0..8 in a 3x3 grid) per step.
  final List<int> positions;

  /// Seconds per step.
  final double interval;

  int get length => positions.length;

  /// Steps that can be scored (the first [n] have nothing to compare to).
  int get scoredSteps => length - n;

  bool isMatch(int step) => step >= n && positions[step] == positions[step - n];

  int get matchCount => [for (var i = n; i < length; i++) i].where(isMatch).length;
}

/// Which cells of the grid the blocks use, and how they travel.
enum NBackField {
  all([0, 1, 2, 3, 4, 5, 6, 7, 8]),
  ring([0, 1, 2, 3, 5, 6, 7, 8]),
  cross([1, 3, 4, 5, 7]),
  corners([0, 2, 4, 6, 8]),

  /// Everywhere, but only one step at a time.
  walk([0, 1, 2, 3, 4, 5, 6, 7, 8]);

  NBackField(this.cells);

  final List<int> cells;

  bool allows(int from, int to) =>
      cells.contains(to) && (this != walk || (from % 3 - to % 3).abs() + (from ~/ 3 - to ~/ 3).abs() == 1);
}

abstract final class NBackGenerator {
  static const cells = 9;
  static const matchRatio = 0.3;
  static const minMatches = 3;

  /// 1-back for levels 1–10, 2-back for 11–20, 3-back for 21–30.
  static int nFor(int level) => level < 10 ? 1 : (level < 20 ? 2 : 3);

  /// Share of the other steps that repeat a cell from almost the right distance.
  static double lureShare(int tier) => ((tier - 12) * 0.02).clamp(0.0, 0.45);

  static NBackLevel generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final level = config.tier;
    final n = nFor(level);
    // 0..1 within the N band; past the last World a little more.
    final band = (level - (n - 1) * 10) / 9;
    final scored = (12 + band * 6).round() + n * 2 + (config.longer ? 8 : 0); // 14..18 / 16..20 / 18..24
    final interval = (2.0 + n * 0.2 - band * 0.4) * (config.has(LevelModifier.swift) ? 0.85 : 1);
    final length = scored + n;
    final targets = (scored * matchRatio).round().clamp(minMatches, scored);
    final matchSteps = rng.sample([for (var i = n; i < length; i++) i], targets).toSet();
    final field = config.vary(NBackField.values);
    final pos = <int>[];
    for (var i = 0; i < length; i++) {
      if (matchSteps.contains(i)) {
        pos.add(pos[i - n]);
        continue;
      }
      // Lures: the cell one step off the right distance.
      final lure = i > n && n > 1 && rng.chance(lureShare(level)) ? pos[i - n + (rng.chance(0.5) ? 1 : -1)] : -1;
      if (lure >= 0 && lure != pos[i - n] && lure != pos[i - 1]) {
        pos.add(lure);
        continue;
      }
      // A non-target must differ from the cell n back, and avoid an
      // immediate repeat so every step visibly moves.
      final open = [
        for (final p in field.cells)
          if ((i < n || p != pos[i - n]) && (i == 0 || p != pos[i - 1])) p,
      ];
      final near = [
        for (final p in open)
          if (i == 0 || field.allows(pos[i - 1], p)) p,
      ];
      pos.add(rng.pick(near.isEmpty ? open : near));
    }
    return NBackLevel(
      n: n,
      positions: pos,
      interval: interval,
      ghosts: [
        if (config.has(LevelModifier.decoys))
          for (final p in pos) (p + 1 + rng.nextInt(cells - 1)) % cells,
      ],
    );
  }
}

enum NBackEvent { none, newStep, finished }

enum NBackPress { ignored, hit, falseAlarm }

/// Pure rules and timing for N-Back Blocks, advanced by [tick].
class NBackLogic {
  NBackLogic(this.level);

  static const leadIn = 0.8;

  /// Fraction of each step during which the block is visible.
  static const showFraction = 0.7;

  final NBackLevel level;

  /// Current step, or -1 during the lead-in.
  int step = -1;
  double _t = -leadIn;
  bool pressedThisStep = false;
  bool finished = false;
  int hits = 0;
  int misses = 0;
  int falseAlarms = 0;
  int correctRejections = 0;

  /// True for one step after a target went unanswered.
  bool lastWasMiss = false;

  bool get blockVisible => step >= 0 && !finished && _t < level.interval * showFraction;
  int? get visibleCell => blockVisible ? level.positions[step] : null;
  int? get visibleGhost => blockVisible && level.ghosts.isNotEmpty ? level.ghosts[step] : null;
  bool get scoring => step >= level.n;

  NBackEvent tick(double dt) {
    if (finished) return NBackEvent.none;
    _t += dt;
    if (step < 0) {
      if (_t < 0) return NBackEvent.none;
      step = 0;
      return NBackEvent.newStep;
    }
    if (_t < level.interval) return NBackEvent.none;
    _t -= level.interval;
    _judge();
    step++;
    pressedThisStep = false;
    if (step >= level.length) {
      finished = true;
      return NBackEvent.finished;
    }
    return NBackEvent.newStep;
  }

  void _judge() {
    lastWasMiss = false;
    if (step < level.n) return;
    final match = level.isMatch(step);
    if (pressedThisStep) return; // judged on press
    if (match) {
      misses++;
      lastWasMiss = true;
    } else {
      correctRejections++;
    }
  }

  NBackPress press() {
    if (finished || step < level.n || pressedThisStep) return NBackPress.ignored;
    pressedThisStep = true;
    if (level.isMatch(step)) {
      hits++;
      return NBackPress.hit;
    }
    falseAlarms++;
    return NBackPress.falseAlarm;
  }

  int get judged => hits + misses + falseAlarms + correctRejections;

  /// Hits and correct rejections over all scored steps, 0..100.
  int get accuracy => judged == 0 ? 0 : ((hits + correctRejections) * 100 / judged).round();

  /// ≥ 90 % → 3, ≥ 75 % → 2, ≥ 60 % → 1, otherwise not cleared.
  static int stars(int accuracy) => starsHigherBetter(accuracy, 90, 75, 60);

  static int score(NBackLevel level, int accuracy) =>
      (accuracy * level.n * 10 + level.scoredSteps * 5).clamp(10, 99999);
}
