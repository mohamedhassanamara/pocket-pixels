import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/depth/rhythm.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Directions: 0 left, 1 right, 2 up, 3 down.
enum FlankerType { congruent, incongruent, neutral }

class FlankerTrial {
  const FlankerTrial({
    required this.target,
    required this.flanker,
    required this.type,
    this.offsetX = 0,
    this.offsetY = 0,
  });

  final int target;

  /// Flanker direction, or -1 for neutral bars.
  final int flanker;
  final FlankerType type;

  /// Horizontal jitter of the whole row in art pixels.
  final int offsetX;

  /// The same up and down, in later Worlds.
  final int offsetY;
}

class FlankerLevel {
  const FlankerLevel({required this.directions, required this.window, required this.trials, this.reverse = false});

  /// Whether the opposite of the middle arrow is asked for.
  final bool reverse;

  int answerOf(FlankerTrial t) => reverse ? t.target ^ 1 : t.target;

  /// 2 (left/right) or 4 (plus up/down).
  final int directions;
  final double window;
  final List<FlankerTrial> trials;

  double share(FlankerType t) => trials.where((x) => x.type == t).length / trials.length;
}

/// How the row moves from trial to trial.
enum FlankerDrift {
  jump,

  /// From one side to the other and back.
  march,

  /// Left and right in turns.
  swing,
  still;

  int at(SeededRng rng, int i, int most) => switch (this) {
    jump => rng.range(-most, most),
    march => (((i % 8) - 4).abs() - 2) * most ~/ 2,
    swing => i.isEven ? -most : most,
    still => 0,
  };
}

abstract final class FlankerGenerator {
  static int directionsFor(int level) => level < 15 ? 2 : 4;

  /// From this tier on (World 6) the row also moves up and down.
  static const liftFrom = 17;

  static FlankerLevel generate(LevelConfig config) {
    final level = config.tier;
    final d = config.difficulty;
    final rng = SeededRng(config.seed);
    final dirs = directionsFor(level);
    final count = (14 + 8 * d).round() + (config.longer ? 8 : 0);
    final inc = (count * (config.has(LevelModifier.decoys) ? 0.9 : math.min(0.85, 0.3 + 0.45 * d))).round();
    final neutral = math.min(count - inc, (count * math.max(0, 0.25 - 0.5 * d)).round());
    final types = config.vary(Rhythm.values).arrange(rng, [
      for (var i = inc + neutral; i < count; i++) FlankerType.congruent,
      for (var i = 0; i < neutral; i++) FlankerType.neutral,
      for (var i = 0; i < inc; i++) FlankerType.incongruent,
    ]);
    final drift = config.vary(FlankerDrift.values, salt: 1);
    // Some levels like one direction better than the others.
    final bias = config.vary(const [0.0, 0.35], salt: 2);
    final liked = rng.nextInt(dirs);
    final jitter = level < 10 ? 0 : (6 + (level - 10) ~/ 2).clamp(0, 16);
    final trials = [
      for (final (i, type) in types.indexed)
        () {
          final target = rng.chance(bias) ? liked : rng.nextInt(dirs);
          final flanker = switch (type) {
            FlankerType.congruent => target,
            FlankerType.neutral => -1,
            // Mostly the opposite direction, sometimes perpendicular with 4 dirs.
            FlankerType.incongruent =>
              dirs == 4 && rng.chance(0.3) ? (target < 2 ? 2 + rng.nextInt(2) : rng.nextInt(2)) : target ^ 1,
          };
          return FlankerTrial(
            target: target,
            flanker: flanker,
            type: type,
            offsetX: jitter == 0 ? 0 : drift.at(rng, i, jitter),
            offsetY: level < liftFrom ? 0 : rng.range(-20, 8),
          );
        }(),
    ];
    return FlankerLevel(
      directions: dirs,
      window: math.max(0.95, 2.5 - 1.4 * d) * config.pace,
      trials: trials,
      reverse: config.has(LevelModifier.reverse),
    );
  }
}

enum FlankerPhase { ready, trial, feedback, done }

enum FlankerEvent { none, trialStart, correct, wrong, timeout, finished }

/// Pure trial runner driven by [update] (seconds) and [answer].
class FlankerLogic {
  FlankerLogic(this.level);

  final FlankerLevel level;
  static const readyTime = 0.8;
  static const feedbackTime = 0.3;

  FlankerPhase phase = FlankerPhase.ready;
  FlankerEvent lastResult = FlankerEvent.none;
  int index = 0;
  double t = 0;
  int correct = 0;
  int wrong = 0;
  int missed = 0;
  final Map<FlankerType, (int count, int totalMs)> _rt = {};

  int get total => level.trials.length;
  FlankerTrial get trial => level.trials[math.min(index, total - 1)];
  double get progress => index / total;
  double get timeLeft => phase == FlankerPhase.trial ? (1 - t / level.window).clamp(0.0, 1.0) : 0;
  double get accuracy => correct / total;

  int? get avgReactionMs {
    var n = 0;
    var ms = 0;
    for (final (c, m) in _rt.values) {
      n += c;
      ms += m;
    }
    return n == 0 ? null : (ms / n).round();
  }

  int? avgFor(FlankerType type) {
    final v = _rt[type];
    return v == null ? null : (v.$2 / v.$1).round();
  }

  /// Incongruent minus congruent average reaction, when both exist.
  int? get flankerCostMs {
    final i = avgFor(FlankerType.incongruent);
    final c = avgFor(FlankerType.congruent);
    return i == null || c == null ? null : i - c;
  }

  FlankerEvent update(double dt) {
    t += dt;
    switch (phase) {
      case FlankerPhase.ready:
        if (t >= readyTime) return _start();
      case FlankerPhase.trial:
        if (t >= level.window) {
          missed++;
          return _feedback(FlankerEvent.timeout);
        }
      case FlankerPhase.feedback:
        if (t >= feedbackTime) {
          index++;
          if (index >= total) {
            phase = FlankerPhase.done;
            return FlankerEvent.finished;
          }
          return _start();
        }
      case FlankerPhase.done:
        break;
    }
    return FlankerEvent.none;
  }

  FlankerEvent answer(int dir) {
    if (phase != FlankerPhase.trial) return FlankerEvent.none;
    if (dir == level.answerOf(trial)) {
      correct++;
      final (c, m) = _rt[trial.type] ?? (0, 0);
      _rt[trial.type] = (c + 1, m + (t * 1000).round());
      return _feedback(FlankerEvent.correct);
    }
    wrong++;
    return _feedback(FlankerEvent.wrong);
  }

  FlankerEvent _start() {
    phase = FlankerPhase.trial;
    t = 0;
    return FlankerEvent.trialStart;
  }

  FlankerEvent _feedback(FlankerEvent e) {
    phase = FlankerPhase.feedback;
    t = 0;
    lastResult = e;
    return e;
  }

  /// Avg reaction for 3 stars: 1000 ms (level 1) down to 750 ms (level 30).
  static int fastMs(double difficulty) => math.max(700, 1000 - 250 * difficulty).round();

  /// 3★: ≥90% and fast; 2★: ≥75%; 1★: ≥50%; else 0 (not cleared).
  static int stars(double accuracy, int? avgMs, double difficulty) {
    if (accuracy >= 0.9 && avgMs != null && avgMs <= fastMs(difficulty)) return 3;
    if (accuracy >= 0.75) return 2;
    return accuracy >= 0.5 ? 1 : 0;
  }

  static int score(int correct, int? avgMs) => math.max(0, correct * 50 - ((avgMs ?? 2500) ~/ 20));
}

/// Answer buttons in the 180x320 canvas: two wide buttons, or a d-pad.
abstract final class FlankerLayout {
  static const rowY = 100.0;

  static (double x, double y, double w, double h) button(int dir, int directions) {
    if (directions == 2) return (dir == 0 ? 8.0 : 94.0, 220.0, 78.0, 72.0);
    return switch (dir) {
      0 => (14.0, 232.0, 50.0, 40.0),
      1 => (116.0, 232.0, 50.0, 40.0),
      2 => (65.0, 188.0, 50.0, 40.0),
      _ => (65.0, 276.0, 50.0, 40.0),
    };
  }

  static int? hit(double x, double y, int directions) {
    for (var d = 0; d < directions; d++) {
      final (bx, by, w, h) = button(d, directions);
      if (x >= bx && x < bx + w && y >= by && y < by + h) return d;
    }
    return null;
  }
}
