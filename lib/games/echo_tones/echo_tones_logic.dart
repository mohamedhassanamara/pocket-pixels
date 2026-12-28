import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class EchoLevel {
  const EchoLevel({
    required this.sequence,
    required this.startLength,
    required this.noteOn,
    required this.noteGap,
    this.lives = 3,
    this.backwards = false,
  });

  /// Whether every round has to be tapped from its last note to its first.
  final bool backwards;

  /// Pad index (0..3) per step. Its length is the target length.
  final List<int> sequence;

  /// Length of the first round; each cleared round adds one step.
  final int startLength;

  /// Seconds a pad stays lit during playback.
  final double noteOn;

  /// Seconds of silence between notes during playback.
  final double noteGap;
  final int lives;

  int get target => sequence.length;
}

/// Kinds of melody.
enum EchoTune {
  /// Any pad may follow any other.
  free,

  /// Steps from one pad to the next.
  steps,

  /// A short phrase that comes back, now and then with another ending.
  refrain,

  /// Runs there and the same way back.
  mirror,

  /// Two pads talk, then two others.
  duet;

  List<int> write(SeededRng rng, int length) {
    const pads = EchoGenerator.pads;
    final out = <int>[];
    switch (this) {
      case free:
        out.addAll([for (var i = 0; i < length; i++) rng.nextInt(pads)]);
      case steps:
        out.add(rng.nextInt(pads));
        while (out.length < length) {
          out.add((out.last + (rng.chance(0.5) ? 1 : pads - 1)) % pads);
        }
      case refrain:
        final phrase = [for (var i = rng.range(3, 4); i > 0; i--) rng.nextInt(pads)];
        while (out.length < length) {
          out
            ..addAll(phrase.take(phrase.length - 1))
            ..add(rng.chance(0.6) ? phrase.last : rng.nextInt(pads));
        }
      case mirror:
        final half = [for (var i = 0; i < (length + 1) ~/ 2; i++) rng.nextInt(pads)];
        out
          ..addAll(half)
          ..addAll(half.reversed.skip(length.isOdd ? 1 : 0));
      case duet:
        while (out.length < length) {
          final two = rng.sample([for (var i = 0; i < pads; i++) i], 2);
          out.addAll([for (var i = rng.range(3, 5); i > 0; i--) rng.pick(two)]);
        }
    }
    final seq = out.take(length).toList();
    // Three of the same pad in a row read as a glitch.
    for (var i = 2; i < length; i++) {
      if (seq[i] == seq[i - 1] && seq[i] == seq[i - 2]) seq[i] = (seq[i] + 1 + rng.nextInt(pads - 1)) % pads;
    }
    return seq;
  }
}

abstract final class EchoGenerator {
  static const pads = 4;

  /// Target length 3 → 14 over the 30 levels.
  static int targetFor(LevelConfig c) {
    final n = c.lerpInt(3, 14);
    return c.has(LevelModifier.reverse) ? math.max(3, (n * 0.75).round()) : n;
  }

  static EchoLevel generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final target = targetFor(config);
    final seq = config.vary(EchoTune.values).write(rng, target);
    return EchoLevel(
      sequence: seq,
      startLength: math.max(2, target - (config.longer ? 10 : 7)),
      noteOn: config.lerp(0.55, 0.3) * config.pace,
      noteGap: config.lerp(0.2, 0.1) * config.pace,
      backwards: config.has(LevelModifier.reverse),
    );
  }
}

enum EchoPhase { watch, input, pause, done, failed }

enum EchoEvent { none, playPad, startInput, startWatch }

enum PressOutcome { ignored, correct, roundClear, levelClear, mistake, failed }

/// Pure rules and timing for Echo Tones, advanced by [tick].
class EchoLogic {
  EchoLogic(this.level) : length = level.startLength, lives = level.lives;

  static const leadIn = 0.6;
  static const pauseTime = 0.8;

  final EchoLevel level;

  /// Steps in the current round.
  int length;
  int lives;
  int mistakes = 0;

  /// Longest round repeated correctly so far.
  int best = 0;
  int inputIndex = 0;
  EchoPhase phase = EchoPhase.watch;
  double _t = 0;
  int _lastPlayed = -1;

  /// Pad lit by playback (not by the player), or null.
  int? playbackLit;

  /// Pad the last [tick] event refers to.
  int eventPad = -1;

  double get _step => level.noteOn + level.noteGap;
  bool get finished => phase == EchoPhase.done || phase == EchoPhase.failed;

  /// Advances timers. Returns at most one event per call.
  EchoEvent tick(double dt) {
    _t += dt;
    switch (phase) {
      case EchoPhase.watch:
        final t = _t - leadIn;
        if (t < 0) {
          playbackLit = null;
          return EchoEvent.none;
        }
        final idx = (t / _step).floor();
        if (idx >= length) {
          playbackLit = null;
          phase = EchoPhase.input;
          inputIndex = 0;
          _t = 0;
          return EchoEvent.startInput;
        }
        final on = t - idx * _step < level.noteOn;
        playbackLit = on ? level.sequence[idx] : null;
        if (on && idx != _lastPlayed) {
          _lastPlayed = idx;
          eventPad = level.sequence[idx];
          return EchoEvent.playPad;
        }
        return EchoEvent.none;
      case EchoPhase.pause:
        if (_t >= pauseTime) {
          _startWatch();
          return EchoEvent.startWatch;
        }
        return EchoEvent.none;
      case EchoPhase.input:
      case EchoPhase.done:
      case EchoPhase.failed:
        return EchoEvent.none;
    }
  }

  void _startWatch() {
    phase = EchoPhase.watch;
    _t = 0;
    _lastPlayed = -1;
    playbackLit = null;
  }

  /// The pad to tap next.
  int get wanted => level.sequence[level.backwards ? length - 1 - inputIndex : inputIndex];

  PressOutcome press(int pad) {
    if (phase != EchoPhase.input || pad < 0 || pad >= EchoGenerator.pads) return PressOutcome.ignored;
    if (wanted != pad) {
      mistakes++;
      lives--;
      _t = 0;
      if (lives <= 0) {
        phase = EchoPhase.failed;
        return PressOutcome.failed;
      }
      phase = EchoPhase.pause; // then replay the same round
      return PressOutcome.mistake;
    }
    inputIndex++;
    if (inputIndex < length) return PressOutcome.correct;
    best = math.max(best, length);
    _t = 0;
    if (length >= level.target) {
      phase = EchoPhase.done;
      return PressOutcome.levelClear;
    }
    length++;
    phase = EchoPhase.pause;
    return PressOutcome.roundClear;
  }

  /// 0 mistakes → 3, 1 → 2, 2 → 1. Running out of lives fails the level.
  static int stars(int mistakes) => starsLowerBetter(mistakes, 0, 1);

  static int score(int best, int mistakes, Duration time) =>
      (best * 60 - mistakes * 40 - time.inSeconds ~/ 2).clamp(10, 99999);
}
