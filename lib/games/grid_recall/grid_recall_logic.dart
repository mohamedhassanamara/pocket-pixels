import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class GridRecallLevel {
  const GridRecallLevel({required this.size, required this.patterns, required this.flashTime});

  /// Grid is [size] x [size].
  final int size;

  /// Lit cell indices (row-major) per round.
  final List<Set<int>> patterns;

  /// Seconds the pattern stays visible.
  final double flashTime;

  int get rounds => patterns.length;
}

abstract final class GridRecallGenerator {
  static const rounds = 3;

  /// 3x3 → 4x4 → 5x5 → 6x6 across the 30 levels.
  static int sizeFor(int level) {
    if (level < 5) return 3;
    if (level < 12) return 4;
    if (level < 21) return 5;
    return 6;
  }

  static GridRecallLevel generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final size = sizeFor(config.isEndless ? 15 : config.levelIndex);
    final cells = List.generate(size * size, (i) => i);
    final lit = config.lerpInt(3, 10).clamp(3, cells.length ~/ 2);
    final patterns = <Set<int>>[];
    while (patterns.length < rounds) {
      final p = rng.sample(cells, lit).toSet();
      if (patterns.isNotEmpty && patterns.last.containsAll(p)) continue;
      patterns.add(p);
    }
    return GridRecallLevel(size: size, patterns: patterns, flashTime: config.lerp(1.8, 1.2) + lit * 0.08);
  }
}

enum RecallPhase { watch, input, reveal, done }

enum RecallTap { ignored, hit, miss, roundClear, roundLost, levelDone }

/// Pure rules and timing for Grid Recall, advanced by [tick].
class GridRecallLogic {
  GridRecallLogic(this.level);

  static const leadIn = 0.5;
  static const revealTime = 0.9;

  /// Misses in one round before the answer is shown and play moves on.
  static const missesPerRound = 3;

  final GridRecallLevel level;
  int round = 0;
  RecallPhase phase = RecallPhase.watch;
  final Set<int> found = {};
  final Set<int> wrong = {};
  int errors = 0;
  int roundsPerfect = 0;
  double _t = 0;

  Set<int> get pattern => level.patterns[round];

  /// True while the pattern is on screen.
  bool get showingPattern => phase == RecallPhase.watch && _t >= leadIn;

  /// True when the last round ended without finding every cell.
  bool get roundWasLost => phase == RecallPhase.reveal && found.length < pattern.length;

  /// Advances timers. Returns true when the phase changed.
  bool tick(double dt) {
    _t += dt;
    switch (phase) {
      case RecallPhase.watch:
        if (_t >= leadIn + level.flashTime) {
          phase = RecallPhase.input;
          _t = 0;
          return true;
        }
        return false;
      case RecallPhase.reveal:
        if (_t < revealTime) return false;
        if (round + 1 >= level.rounds) {
          phase = RecallPhase.done;
        } else {
          round++;
          found.clear();
          wrong.clear();
          phase = RecallPhase.watch;
        }
        _t = 0;
        return true;
      case RecallPhase.input:
      case RecallPhase.done:
        return false;
    }
  }

  RecallTap tap(int cell) {
    if (phase != RecallPhase.input || cell < 0 || cell >= level.size * level.size) return RecallTap.ignored;
    if (found.contains(cell) || wrong.contains(cell)) return RecallTap.ignored;
    if (pattern.contains(cell)) {
      found.add(cell);
      if (found.length < pattern.length) return RecallTap.hit;
      if (wrong.isEmpty) roundsPerfect++;
      return _endRound(RecallTap.roundClear);
    }
    wrong.add(cell);
    errors++;
    if (wrong.length >= missesPerRound) return _endRound(RecallTap.roundLost);
    return RecallTap.miss;
  }

  RecallTap _endRound(RecallTap outcome) {
    phase = RecallPhase.reveal;
    _t = 0;
    final last = round + 1 >= level.rounds;
    return last && outcome == RecallTap.roundClear ? RecallTap.levelDone : outcome;
  }

  /// 0 errors → 3, at most one per round → 2, otherwise 1.
  static int stars(int errors, int rounds) => starsLowerBetter(errors, 0, rounds);

  static int score(GridRecallLevel level, int errors, Duration time) =>
      (level.patterns.fold<int>(0, (s, p) => s + p.length) * 40 - errors * 30 - time.inSeconds ~/ 2).clamp(10, 99999);
}
