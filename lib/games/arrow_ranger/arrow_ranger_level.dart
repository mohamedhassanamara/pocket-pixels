import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Things that would like to be on the other side of the gate.
enum FoeKind {
  slime(hp: 10, speed: 15, bite: 1, radius: 7),
  bat(hp: 6, speed: 21, bite: 1, radius: 7),
  boar(hp: 15, speed: 28, bite: 2, radius: 7),
  turtle(hp: 32, speed: 11, bite: 2, radius: 8),
  jelly(hp: 13, speed: 14, bite: 1, radius: 8),
  jellyBit(hp: 5, speed: 19, bite: 1, radius: 5),
  ogre(hp: 120, speed: 9, bite: 4, radius: 14);

  FoeKind({required this.hp, required this.speed, required this.bite, required this.radius});

  /// Hit points before the level and wave scaling.
  final double hp;

  /// Art pixels per second.
  final double speed;

  /// Gate hit points lost when it gets there.
  final int bite;
  final double radius;
}

class Spawn {
  const Spawn(this.at, this.kind, this.x);

  /// Seconds into the wave.
  final double at;
  final FoeKind kind;
  final double x;
}

class Wave {
  const Wave(this.spawns, this.hpScale);

  final List<Spawn> spawns;
  final double hpScale;

  double get totalHp => spawns.fold(0, (s, e) => s + e.kind.hp * hpScale);
}

class RangerLevel {
  const RangerLevel({required this.waves, required this.gate, required this.fixedGate});

  final List<Wave> waves;

  /// Gate hit points before the hero's bonus.
  final int gate;

  /// True when a mission set the gate, so hero stats do not change it.
  final bool fixedGate;
}

abstract final class ArrowRangerGenerator {
  static const minX = 16.0;
  static const maxX = 164.0;
  static const defaultGate = 10;

  static RangerLevel generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final d = config.difficulty;
    final count = (config.mission?['waves'] ?? 3 + (d * 2.6).floor()).clamp(1, 8);
    final gate = config.mission?['gate'];
    final ogre = !config.isEndless && (config.levelIndex + 1) % 5 == 0;
    return RangerLevel(
      waves: [for (var w = 0; w < count; w++) _wave(rng, d, w, ogre: ogre && w == count - 1)],
      gate: math.max(1, gate ?? defaultGate),
      fixedGate: gate != null,
    );
  }

  static Wave _wave(SeededRng rng, double d, int w, {required bool ogre}) {
    // New kinds join as levels get harder.
    final kinds = <FoeKind>[
      FoeKind.slime,
      FoeKind.slime,
      if (d > 0.05 || w > 0) FoeKind.bat,
      if (d > 0.15) FoeKind.boar,
      if (d > 0.3) FoeKind.turtle,
      if (d > 0.45) FoeKind.jelly,
    ];
    final n = 8 + w + (d * 3).round();
    final interval = 1.6 - d * 0.34 - w * 0.03;
    final spawns = <Spawn>[];
    var at = 0.4;
    var x = rng.range(minX.toInt(), maxX.toInt()).toDouble();
    for (var i = 0; i < n; i++) {
      final kind = rng.pick(kinds);
      spawns.add(Spawn(at, kind, x));
      at += interval * (0.75 + rng.nextDouble() * 0.5);
      // Heavy foes give a little more time before the next one.
      if (kind == FoeKind.turtle || kind == FoeKind.jelly) at += 0.5;
      // Jump around, but not always across the whole field.
      x = minX + (x - minX + 30 + rng.nextDouble() * 90) % (maxX - minX);
    }
    if (ogre) spawns.add(Spawn(at + 1, FoeKind.ogre, 90));
    return Wave(spawns, 1.05 + d * 0.48 + w * 0.1);
  }
}
