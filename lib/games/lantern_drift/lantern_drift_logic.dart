import 'dart:math' as math;

import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_generator.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_shapes.dart';

const double kSkyTop = 24;
const double kSkyBottom = 236;

/// A star waiting for a lantern.
class SkySpot {
  SkySpot(this.x, this.y);

  final double x;
  final double y;
  bool lit = false;
}

class Lantern {
  Lantern(this.x, this.y, this.phase);

  double x;
  double y;
  final double phase;

  /// Push from the player's breeze, fading away.
  double pushX = 0;
  double pushY = 0;

  /// The spot it is settling into, if any.
  SkySpot? spot;
  bool resting = false;
}

class LanternLevel {
  const LanternLevel({required this.shape, required this.wind, required this.gust, required this.catchRadius});

  factory LanternLevel.of(LevelConfig c) => LanternLevel(
    shape: c.isEndless
        ? null
        : c.mode == LevelMode.classic
        ? kSkyShapes[c.levelIndex.clamp(0, kSkyShapes.length - 1)]
        : SkyShapeGenerator.generate(c),
    wind: math.min(15, c.lerp(4, 13)),
    gust: math.min(0.7, c.lerp(0.25, 0.6)),
    catchRadius: math.max(7, c.lerp(13, 8)),
  );

  /// Null in the free sky.
  final SkyShape? shape;

  /// Strongest sideways drift in pixels per second.
  final double wind;

  /// How fast the wind changes.
  final double gust;

  /// A lantern this close to a free star settles into it.
  final double catchRadius;
}

enum SkyEvent { none, settled, complete }

/// Lanterns rising on a soft wind. Nothing can go wrong: a lantern that
/// leaves the sky just drifts away and another can be released.
class LanternSky {
  LanternSky(this.level)
    : spots = [
        for (final (x, y) in level.shape?.points ?? const <(int, int)>[])
          SkySpot(16 + x * 1.48, kSkyTop + 14 + y * 1.7),
      ];

  final LanternLevel level;
  final List<SkySpot> spots;
  final List<Lantern> lanterns = [];
  double time = 0;
  int released = 0;

  static const riseSpeed = 15.0;
  static const reach = 34.0;
  static const maxAloft = 4;
  static const maxFree = 24;

  int get lit => spots.where((s) => s.lit).length;
  bool get complete => spots.isNotEmpty && lit == spots.length;
  bool get endless => level.shape == null;
  int get aloft => lanterns.where((l) => !l.resting).length;

  double windAt(double y) => level.wind * math.sin(time * level.gust + y * 0.02);

  /// Lets a lantern go at [x] on the ground. False when enough are aloft.
  bool release(double x) {
    if (complete || aloft >= (endless ? maxFree : maxAloft)) return false;
    lanterns.add(Lantern(x.clamp(8, 172), kSkyBottom, released * 1.7));
    released++;
    return true;
  }

  /// A breath of air from a finger at ([x], [y]) moving by ([dx], [dy]).
  void breeze(double x, double y, double dx, double dy) {
    for (final l in lanterns) {
      if (l.resting || l.spot != null) continue;
      final d = math.sqrt((l.x - x) * (l.x - x) + (l.y - y) * (l.y - y));
      if (d > reach) continue;
      final f = (1 - d / reach) * 4 + 1.5;
      l
        ..pushX = (l.pushX + dx * f).clamp(-70, 70)
        ..pushY = (l.pushY + dy * f).clamp(-50, 50);
    }
  }

  SkyEvent update(double dt) {
    time += dt;
    var event = SkyEvent.none;
    for (final l in lanterns) {
      if (l.resting) continue;
      final spot = l.spot;
      if (spot != null) {
        final k = math.min(1, dt * 3.5);
        l
          ..x += (spot.x - l.x) * k
          ..y += (spot.y - l.y) * k;
        if ((spot.x - l.x).abs() + (spot.y - l.y).abs() < 0.6) {
          l
            ..x = spot.x
            ..y = spot.y
            ..resting = true;
        }
        continue;
      }
      final fade = math.exp(-dt * 1.6);
      l
        ..x += (windAt(l.y) + l.pushX) * dt
        ..y += (l.pushY - riseSpeed) * dt
        ..pushX *= fade
        ..pushY *= fade;
      // The sky's edges push back gently.
      if (l.x < 8) l.x = 8;
      if (l.x > 172) l.x = 172;
      if (l.y > kSkyBottom) l.y = kSkyBottom;
      for (final s in spots) {
        if (s.lit) continue;
        final dx = s.x - l.x;
        final dy = s.y - l.y;
        if (dx * dx + dy * dy <= level.catchRadius * level.catchRadius) {
          s.lit = true;
          l.spot = s;
          event = complete ? SkyEvent.complete : SkyEvent.settled;
          break;
        }
      }
    }
    lanterns.removeWhere((l) => l.y < kSkyTop - 30);
    return event;
  }

  /// Calm games always give three stars. The score favours few lanterns a
  /// little, but nobody is told off for using more.
  int get score => endless ? released * 5 : math.max(100, spots.length * 50 - (released - spots.length) * 5);
}
