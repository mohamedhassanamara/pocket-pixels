import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class GridRecallLevel {
  const GridRecallLevel({
    required this.size,
    required this.patterns,
    required this.flashTime,
    this.decoys = const [],
    this.turned = false,
  });

  /// Grid is [size] x [size].
  final int size;

  /// Lit cell indices (row-major) per round.
  final List<Set<int>> patterns;

  /// Hollow cells per round that flash along but must not be tapped.
  final List<Set<int>> decoys;

  /// Whether the board is upside down when it is the player's turn.
  final bool turned;

  Set<int> decoysOf(int round) => decoys.isEmpty ? const {} : decoys[round];

  /// Where a cell of the flash is found when tapping.
  int targetOf(int cell) => turned ? size * size - 1 - cell : cell;

  /// Seconds the pattern stays visible.
  final double flashTime;

  int get rounds => patterns.length;
}

/// Shapes of the lit cells.
enum RecallShape {
  /// Anywhere.
  loose,

  /// The same left and right.
  mirrored,

  /// The same after half a turn.
  spun,

  /// One connected patch.
  patch,

  /// Whole rows, columns and diagonals.
  lines,

  /// Along the edge.
  frame;

  /// [lit] cells of a board of [size]. What a shape leaves open is filled up
  /// at random.
  Set<int> draw(SeededRng rng, int size, int lit) {
    final all = [for (var i = 0; i < size * size; i++) i];
    rng.shuffle(all);
    final out = <int>{};
    void add(int i) {
      if (out.length < lit) out.add(i);
    }

    switch (this) {
      case loose:
        break;
      case mirrored || spun:
        for (final i in all) {
          final twin = this == spun ? size * size - 1 - i : i ~/ size * size + size - 1 - i % size;
          // The last free cell goes to one that is its own twin.
          if (i != twin && out.length + 2 > lit) continue;
          add(i);
          add(twin);
        }
      case patch:
        add(all.first);
        while (out.length < lit) {
          final next = [
            for (final i in all)
              if (!out.contains(i) && out.any((o) => (o % size - i % size).abs() + (o ~/ size - i ~/ size).abs() == 1))
                i,
          ];
          add(rng.pick(next));
        }
      case lines:
        final ways = [for (var n = 0; n < size * 2 + 2; n++) n];
        rng.shuffle(ways);
        for (final n in ways) {
          for (var m = 0; m < size; m++) {
            add(switch (n) {
              _ when n < size => n * size + m,
              _ when n < size * 2 => m * size + n - size,
              _ when n == size * 2 => m * size + m,
              _ => m * size + size - 1 - m,
            });
          }
        }
      case frame:
        bool edge(int i) => i < size || i >= size * (size - 1) || i % size == 0 || i % size == size - 1;
        all.where(edge).forEach(add);
    }
    all.forEach(add);
    return out;
  }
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

  /// Hollow cells join in from World 6 on.
  static int decoysFor(int tier) => tier < 17 ? 0 : 1 + (tier - 17) ~/ 5;

  static GridRecallLevel generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final size = sizeFor(config.tier);
    final cells = List.generate(size * size, (i) => i);
    final lit = config.lerpInt(3, 10).clamp(3, cells.length ~/ 2);
    final shape = config.vary(RecallShape.values);
    final patterns = <Set<int>>[];
    while (patterns.length < (config.longer ? rounds + 2 : rounds)) {
      final p = shape.draw(rng, size, lit);
      if (patterns.isNotEmpty && patterns.last.containsAll(p)) continue;
      patterns.add(p);
    }
    final hollow = decoysFor(config.tier) + (config.has(LevelModifier.decoys) ? 2 : 0);
    return GridRecallLevel(
      size: size,
      patterns: patterns,
      flashTime: (config.lerp(1.8, 1.2) + lit * 0.08) * config.pace,
      decoys: [
        if (hollow > 0)
          for (final p in patterns)
            rng.sample([
              for (final c in cells)
                if (!p.contains(c)) c,
            ], hollow).toSet(),
      ],
      turned: config.has(LevelModifier.reverse),
    );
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

  /// The cells to tap.
  late Set<int> pattern = _pattern();
  Set<int> _pattern() => {for (final c in level.patterns[round]) level.targetOf(c)};

  /// What the flash shows: solid cells and hollow ones.
  Set<int> get flashed => level.patterns[round];
  Set<int> get hollow => level.decoysOf(round);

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
          pattern = _pattern();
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
