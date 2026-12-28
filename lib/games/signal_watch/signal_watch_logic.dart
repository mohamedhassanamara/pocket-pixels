import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// What the sweep picks up. Every kind has its own outline, so colour is
/// never needed to tell the target apart.
enum BlipKind { target, square, triangle, cross, ring }

class Blip {
  const Blip(this.kind, this.at, this.angle, this.radius, {BlipKind wanted = BlipKind.target})
    : isTarget = kind == wanted;

  final BlipKind kind;

  /// Seconds after the start when it lights up.
  final double at;

  /// Where on the scope, in turns (0..1, clockwise from the top) and pixels.
  final double angle;
  final double radius;

  /// Whether it is the shape to tap for.
  final bool isTarget;
}

class SignalLevel {
  const SignalLevel({
    required this.blips,
    required this.window,
    required this.turn,
    required this.length,
    this.wanted = BlipKind.target,
  });

  /// The shape to tap for.
  final BlipKind wanted;

  final List<Blip> blips;

  /// Seconds a blip can be answered.
  final double window;

  /// Seconds per turn of the sweep hand.
  final double turn;
  final double length;

  int get targets => blips.where((b) => b.isTarget).length;
}

/// How far from the middle the blips turn up.
enum SignalTrack {
  anywhere,
  spiral,
  rings,
  wave,
  close;

  double radius(SeededRng rng, int i) => switch (this) {
    anywhere => rng.range(24, 66),
    spiral => 24 + i * 5 % 43,
    rings => const [26, 46, 66][rng.nextInt(3)],
    wave => 45 + math.sin(i * 0.7) * 20,
    close => rng.range(24, 42),
  }.toDouble();
}

abstract final class SignalWatchGenerator {
  /// Tier from which the wanted shape changes from level to level.
  static const wantedFrom = 10;

  static SignalLevel generate(LevelConfig c) {
    final rng = SeededRng(c.seed);
    final d = c.difficulty;
    final length = math.min(90, c.lerp(30, 85)).toDouble();
    final window = math.max(0.8, c.lerp(1.5, 0.85)) * c.pace;
    final step = window + c.lerp(0.35, 0.2);
    final turn = c.lerp(5.5, 4);
    final count = ((length - 3) / step).floor();
    // 34% of the blips at level 1, 9% at level 30.
    final targets = math.max(4, (count * math.max(0.08, c.lerp(0.34, 0.09))).round());
    // One target in each equal stretch keeps them rare but never absent.
    final slots = <int>{};
    for (var i = 0; i < targets; i++) {
      final from = i * count ~/ targets;
      final to = (i + 1) * count ~/ targets - 1;
      var s = rng.range(from, to);
      if (slots.contains(s - 1) && s < to) s++;
      slots.add(s);
    }
    // Later any shape can be the wanted one, so yesterday's target is a decoy.
    final wanted = c.tier < wantedFrom ? BlipKind.target : c.vary(BlipKind.values, salt: 1);
    final others = [
      for (final k in BlipKind.values)
        if (k != wanted) k,
    ];
    // Other decoys from level to level, too.
    if (c.tier >= 3) rng.shuffle(others);
    final track = c.vary(SignalTrack.values);
    final decoys = others.take(c.has(LevelModifier.decoys) ? 4 : (1 + (d * 3.9).floor()).clamp(1, 4)).toList();
    return SignalLevel(
      window: window,
      turn: turn,
      length: count * step + 2.4,
      wanted: wanted,
      blips: [
        for (var i = 0; i < count; i++)
          Blip(
            slots.contains(i) ? wanted : rng.pick(decoys),
            1.4 + i * step,
            ((1.4 + i * step) / turn) % 1,
            track.radius(rng, i),
            wanted: wanted,
          ),
      ],
    );
  }
}

enum SignalEvent { none, blip, hit, falseAlarm, miss, finished }

class SignalWatch {
  SignalWatch(this.level);

  final SignalLevel level;
  double time = 0;

  /// The latest blip that has appeared, -1 before the first.
  int index = -1;
  bool _answered = false;
  int hits = 0;
  int misses = 0;
  int falseAlarms = 0;
  double _reaction = 0;
  bool _done = false;

  Blip? get current {
    if (index < 0) return null;
    final b = level.blips[index];
    return time - b.at <= level.window && !_answered ? b : null;
  }

  double get progress => (time / level.length).clamp(0, 1);
  double get sweep => (time / level.turn) % 1;
  int? get reactionMs => hits == 0 ? null : (_reaction / hits * 1000).round();

  SignalEvent update(double dt) {
    if (_done) return SignalEvent.none;
    time += dt;
    final b = index < 0 ? null : level.blips[index];
    if (b != null && !_answered && time - b.at > level.window) {
      _answered = true;
      if (b.isTarget) {
        misses++;
        return SignalEvent.miss;
      }
    }
    if (index + 1 < level.blips.length && time >= level.blips[index + 1].at) {
      index++;
      _answered = false;
      return SignalEvent.blip;
    }
    if (time >= level.length) {
      _done = true;
      return SignalEvent.finished;
    }
    return SignalEvent.none;
  }

  SignalEvent tap() {
    final b = current;
    if (_done || time < 0.5) return SignalEvent.none;
    if (b != null && b.isTarget) {
      _answered = true;
      hits++;
      _reaction += time - b.at;
      return SignalEvent.hit;
    }
    // A second tap right after an answer is a slip of the finger, not an error.
    if (index >= 0 && _answered && time - level.blips[index].at <= level.window) return SignalEvent.none;
    if (b != null) _answered = true;
    falseAlarms++;
    return SignalEvent.falseAlarm;
  }

  /// Hits minus false alarms, as a share of the targets.
  double get accuracy => ((hits - falseAlarms * 0.5) / level.targets).clamp(0, 1);

  /// 3 stars from 95%, 2 from 80%, 1 from 55%.
  int get stars => starsHigherBetter(accuracy, 0.95, 0.8, 0.55);

  int get score => math.max(0, hits * 100 - falseAlarms * 40 + (hits == 0 ? 0 : (900 - reactionMs!) ~/ 5));
}
