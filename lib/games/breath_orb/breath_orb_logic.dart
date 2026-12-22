import 'dart:math' as math;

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

  /// A pattern of its own, named after its seconds.
  factory BreathPattern.of(int inhale, int hold, int exhale, int rest) {
    for (final known in all) {
      if (known._is(inhale, hold, exhale, rest)) return known;
    }
    return BreathPattern([inhale, if (hold + rest > 0) hold, exhale, if (rest > 0) rest].join('-'), [
      (BreathPhase.inhale, inhale),
      if (hold > 0) (BreathPhase.hold, hold),
      (BreathPhase.exhale, exhale),
      if (rest > 0) (BreathPhase.rest, rest),
    ]);
  }

  int _seconds(BreathPhase phase) => steps.where((s) => s.$1 == phase).fold(0, (a, s) => a + s.$2);

  bool _is(int inhale, int hold, int exhale, int rest) =>
      _seconds(BreathPhase.inhale) == inhale &&
      _seconds(BreathPhase.hold) == hold &&
      _seconds(BreathPhase.exhale) == exhale &&
      _seconds(BreathPhase.rest) == rest;

  static const List<BreathPattern> all = [box, coherent, relax];

  /// Every comfortable rhythm: breathing out takes as long as breathing in or
  /// up to twice as long, pauses are never longer than the breath around them.
  static final List<BreathPattern> gentle = [..._rhythms(8, 20), relax];

  /// Slower ones for Hard Mode.
  static final List<BreathPattern> deep = _rhythms(21, 25);

  static List<BreathPattern> _rhythms(int from, int to) => [
    for (var inhale = 3; inhale <= 6; inhale++)
      for (var exhale = inhale; exhale <= inhale * 2; exhale++)
        for (var hold = 0; hold <= inhale; hold++)
          for (var rest = 0; rest <= math.min(inhale, 4); rest++)
            if (inhale + exhale + hold + rest case final all when all >= from && all <= to)
              BreathPattern.of(inhale, hold, exhale, rest),
  ];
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

  /// The first World goes through the three classics, later ones pick any
  /// [BreathPattern.gentle] rhythm; every Gate returns to a classic.
  /// The session grows from about 45 seconds to three and a half minutes.
  static BreathMission generate(LevelConfig config) {
    final i = config.levelIndex;
    final classic = config.isEndless || (config.mode == LevelMode.normal && (i < 3 || i % 20 == 19));
    final pattern = classic ? BreathPattern.all[config.isEndless ? 0 : i % 3] : _ownRhythm(config);
    final seconds = config.lerp(45, 200).clamp(40, 225);
    return BreathMission(pattern, math.max(2, (seconds / pattern.cycleSeconds).round()));
  }

  /// Walks through all rhythms before one comes back.
  static BreathPattern _ownRhythm(LevelConfig config) {
    final all = [
      for (final p in BreathPattern.gentle)
        if (!BreathPattern.all.contains(p)) p,
    ];
    if (config.mode == LevelMode.hard) {
      return BreathPattern.deep[config.levelIndex * 61 % BreathPattern.deep.length];
    }
    if (config.mode != LevelMode.normal) return all[config.seed % all.length];
    return all[config.levelIndex * 61 % all.length];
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
