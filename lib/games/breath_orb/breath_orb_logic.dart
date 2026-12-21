import 'package:pocket_pixels/games/game_contract.dart';

enum BreathPhase {
  inhale('INHALE'),
  hold('HOLD'),
  exhale('EXHALE'),
  rest('HOLD');

  BreathPhase(this.label);

  final String label;
}

class BreathPattern {
  const BreathPattern(this.name, this.steps);

  final String name;

  /// (phase, seconds) for one cycle.
  final List<(BreathPhase, int)> steps;

  int get cycleSeconds => steps.fold(0, (a, s) => a + s.$2);

  static const box = BreathPattern('BOX 4-4-4-4', [
    (BreathPhase.inhale, 4),
    (BreathPhase.hold, 4),
    (BreathPhase.exhale, 4),
    (BreathPhase.rest, 4),
  ]);
  static const relax = BreathPattern('4-7-8', [
    (BreathPhase.inhale, 4),
    (BreathPhase.hold, 7),
    (BreathPhase.exhale, 8),
  ]);
  static const coherent = BreathPattern('EVEN 5-5', [(BreathPhase.inhale, 5), (BreathPhase.exhale, 5)]);

  static const List<BreathPattern> all = [box, coherent, relax];
}

class BreathMission {
  const BreathMission(this.pattern, this.cycles);

  final BreathPattern pattern;
  final int cycles;

  int get totalSeconds => pattern.cycleSeconds * cycles;
}

abstract final class BreathOrbGenerator {
  /// Seconds of "get ready" before the first inhale.
  static const leadIn = 3.0;

  /// Patterns rotate box → coherent → 4-7-8; cycles rise gently per pattern.
  static BreathMission generate(LevelConfig config) {
    final i = config.isEndless ? 0 : config.levelIndex;
    final pattern = BreathPattern.all[i % 3];
    final c = switch (i % 3) {
      0 => config.lerpInt(3, 10),
      1 => config.lerpInt(4, 14),
      _ => config.lerpInt(2, 6),
    };
    return BreathMission(pattern, c);
  }

  /// Breathing is never graded: finishing is always 3 stars.
  static int stars() => 3;

  static int score(int cycles) => cycles * 10;
}

/// Pure timeline of a breathing mission.
class BreathSession {
  BreathSession(this.mission);

  final BreathMission mission;
  double time = -BreathOrbGenerator.leadIn;

  bool get started => time >= 0;
  bool get done => time >= mission.totalSeconds;

  int get cyclesDone => started ? (time ~/ mission.pattern.cycleSeconds).clamp(0, mission.cycles) : 0;

  double get progress => started ? (time / mission.totalSeconds).clamp(0.0, 1.0) : 0;

  /// Index of the current step within the cycle (-1 during lead-in).
  int get stepIndex {
    if (!started) return -1;
    if (done) return mission.pattern.steps.length - 1;
    var t = time % mission.pattern.cycleSeconds;
    for (var i = 0; i < mission.pattern.steps.length; i++) {
      final d = mission.pattern.steps[i].$2;
      if (t < d) return i;
      t -= d;
    }
    return mission.pattern.steps.length - 1;
  }

  BreathPhase? get phase => stepIndex < 0 ? null : mission.pattern.steps[stepIndex].$1;

  /// 0..1 through the current step (or the lead-in).
  double get stepProgress {
    if (!started) return (time + BreathOrbGenerator.leadIn) / BreathOrbGenerator.leadIn;
    if (done) return 1;
    var t = time % mission.pattern.cycleSeconds;
    for (final s in mission.pattern.steps) {
      if (t < s.$2) return t / s.$2;
      t -= s.$2;
    }
    return 1;
  }

  /// Whole seconds left in the current step (or lead-in), counting down.
  int get countdown {
    if (!started) return (-time).ceil();
    if (done) return 0;
    final d = mission.pattern.steps[stepIndex].$2;
    return (d - stepProgress * d).ceil().clamp(1, d);
  }

  /// Orb size 0 (smallest) .. 1 (largest), eased.
  double get size {
    final t = stepProgress;
    final e = t * t * (3 - 2 * t);
    return switch (phase) {
      null => 0,
      BreathPhase.inhale => e,
      BreathPhase.hold => 1,
      BreathPhase.exhale => 1 - e,
      BreathPhase.rest => 0,
    };
  }

  /// Advances time; returns true when a new phase (or the end) begins.
  bool update(double dt) {
    final before = done ? -2 : stepIndex;
    final cycleBefore = cyclesDone;
    time += dt;
    final after = done ? -2 : stepIndex;
    return before != after || cycleBefore != cyclesDone;
  }
}
