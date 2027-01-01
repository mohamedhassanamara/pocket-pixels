import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Koi colours as palette indices, most distinct first.
const List<int> kKoiColors = [5, 7, 4, 12, 11, 6]; // red, yellow, white, lilac, blue, orange

/// Symbol per koi colour for shape mode (see `Symbols.masks`).
const List<int> kKoiSymbols = [0, 1, 2, 4, 14, 17]; // heart, star, moon, drop, diamond, flower

/// Water area in game pixels; the header sits above it.
const double kPondTop = 28;
const double kPondBottom = 320;
const double kPondWidth = 180;

class PondSpot {
  const PondSpot(this.x, this.y);

  final double x;
  final double y;

  double distanceTo(double px, double py) => math.sqrt((px - x) * (px - x) + (py - y) * (py - y));
}

class KoiPondLevel {
  const KoiPondLevel({
    required this.koiStarts,
    required this.lilies,
    required this.rocks,
    required this.notice,
    required this.seed,
    this.endless = false,
  });

  /// Koi i has colour i and belongs to lily i. In the endless pond lilies and
  /// koi are not paired.
  final List<PondSpot> koiStarts;
  final List<PondSpot> lilies;
  final List<PondSpot> rocks;

  /// How far away a koi notices food.
  final double notice;
  final int seed;
  final bool endless;
}

/// Where the lilies grow.
enum PondShape {
  anywhere,
  ring,
  banks,
  shores,
  stream;

  bool has(PondSpot s) {
    final (x, y) = ((s.x - 90) / 70, (s.y - 174) / 122); // -1..1 from the middle
    return switch (this) {
      anywhere => true,
      ring => math.max(x.abs(), y.abs()) > 0.66,
      banks => x.abs() > 0.5,
      shores => y.abs() > 0.45,
      stream => (x - y).abs() < 0.6,
    };
  }
}

abstract final class KoiPondGenerator {
  /// The free pond closes by itself after this long.
  static const endlessSeconds = 300.0;

  static int koiFor(int tier) {
    if (tier < 5) return 2;
    if (tier < 12) return 3;
    if (tier < 19) return 4;
    if (tier < 25) return 5;
    return 6;
  }

  static int rocksFor(int tier) => tier < 7 ? 0 : math.min(4, 1 + (tier - 7) ~/ 6);

  static KoiPondLevel generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final count = config.isEndless ? 5 : koiFor(config.tier);
    final rocks = config.isEndless ? 2 : rocksFor(config.tier);
    final travel = config.isEndless ? 0.0 : math.min(130, config.lerp(80, 120));
    final shape = config.isEndless ? PondShape.anywhere : config.vary(PondShape.values);
    for (var n = 0; ; n++) {
      final things = <PondSpot>[];
      // The lilies keep to the shape as long as they find room in it.
      if (!_scatter(rng, things, count, 44, n < 40 ? shape : PondShape.anywhere)) continue;
      if (!_scatter(rng, things, count + rocks, 44, PondShape.anywhere)) continue;
      final lilies = things.sublist(0, count);
      final koi = <PondSpot>[];
      for (final lily in lilies) {
        for (var i = 0; i < 40; i++) {
          final s = _spot(rng);
          final clear =
              things.every((o) => o.distanceTo(s.x, s.y) > 24) && koi.every((o) => o.distanceTo(s.x, s.y) > 24);
          if (clear && lily.distanceTo(s.x, s.y) >= travel) {
            koi.add(s);
            break;
          }
        }
      }
      if (koi.length < count) continue;
      return KoiPondLevel(
        koiStarts: koi,
        lilies: lilies,
        rocks: things.sublist(count),
        notice: config.isEndless ? 90 : math.max(46, config.lerp(80, 52)),
        seed: config.seed,
        endless: config.isEndless,
      );
    }
  }

  static PondSpot _spot(SeededRng rng) =>
      PondSpot(rng.range(20, 160).toDouble(), rng.range(52, kPondBottom.toInt() - 24).toDouble());

  static bool _scatter(SeededRng rng, List<PondSpot> out, int count, double gap, PondShape shape) {
    for (var tries = 0; tries < 200 && out.length < count; tries++) {
      final s = _spot(rng);
      if (shape.has(s) && out.every((o) => o.distanceTo(s.x, s.y) >= gap)) out.add(s);
    }
    return out.length == count;
  }

  /// Calm game: finishing is always worth 3 stars.
  static int stars() => 3;

  static int score({required int home, required int fed}) => home * 50 + fed * 5;
}

class Koi {
  Koi(this.color, this.x, this.y, this.heading, this.phase);

  /// Index into [kKoiColors].
  final int color;
  double x;
  double y;

  /// Radians, clockwise from east (y points down).
  double heading;
  double speed = 6;
  double phase;
  bool home = false;
  int fed = 0;
}

class PondFood {
  bool active = false;
  double x = 0;
  double y = 0;
  double age = 0;
}

class PondRipple {
  bool active = false;
  double x = 0;
  double y = 0;
  double age = 0;
}

enum PondEvent { none, ate, home }

/// Pure simulation of the pond. Everything is pooled: [update] never allocates.
class KoiPond {
  KoiPond(this.level) : bloom = List.filled(level.lilies.length, 0) {
    final rng = SeededRng(level.seed ^ 0x401);
    for (final (i, s) in level.koiStarts.indexed) {
      koi.add(Koi(i, s.x, s.y, rng.nextDouble() * math.pi * 2, rng.nextDouble() * 10));
    }
  }

  static const eatRange = 8.0;
  static const homeRange = 14.0;

  /// A koi this close to its own lily swims there by itself.
  static const homePull = 30.0;
  static const rockRadius = 9.0;
  static const foodLife = 12.0;
  static const rippleLife = 0.9;
  static const _cruise = 7.0;
  static const _dash = 34.0;

  final KoiPondLevel level;
  final List<Koi> koi = [];
  final List<PondFood> food = List.generate(5, (_) => PondFood());
  final List<PondRipple> ripples = List.generate(6, (_) => PondRipple());

  /// Bloom stage 0..3 per lily.
  final List<int> bloom;
  double time = 0;
  int fed = 0;
  int homeCount = 0;
  double _closeIn = _openTime;

  static const _openTime = 20.0;

  bool get done => level.endless ? time >= KoiPondGenerator.endlessSeconds : homeCount == koi.length;
  double get progress => level.endless ? 0 : homeCount / koi.length;

  /// Drops food and starts a ripple at the tapped spot.
  bool tap(double px, double py) {
    if (py < kPondTop || done) return false;
    var x = px.clamp(8.0, kPondWidth - 8);
    var y = py.clamp(kPondTop + 8, kPondBottom - 8);
    for (final r in level.rocks) {
      final d = r.distanceTo(x, y);
      const edge = rockRadius + 6;
      if (d >= edge) continue;
      // Food rolls off a rock into the water, always towards the pond's middle
      // when the exact centre was tapped.
      final dx = d < 1 ? (r.x < 90 ? 1.0 : -1.0) : (x - r.x) / d;
      final dy = d < 1 ? 0.0 : (y - r.y) / d;
      x = r.x + dx * edge;
      y = r.y + dy * edge;
    }
    var slot = food.first;
    for (final f in food) {
      if (!f.active) {
        slot = f;
        break;
      }
      if (f.age > slot.age) slot = f;
    }
    slot
      ..active = true
      ..x = x
      ..y = y
      ..age = 0;
    _ripple(x, y);
    return true;
  }

  void _ripple(double x, double y) {
    var slot = ripples.first;
    for (final r in ripples) {
      if (!r.active) {
        slot = r;
        break;
      }
      if (r.age > slot.age) slot = r;
    }
    slot
      ..active = true
      ..x = x
      ..y = y
      ..age = 0;
  }

  PondEvent update(double dt) {
    time += dt;
    for (final f in food) {
      if (!f.active) continue;
      f.age += dt;
      if (f.age > foodLife) f.active = false;
    }
    for (final r in ripples) {
      if (!r.active) continue;
      r.age += dt;
      if (r.age > rippleLife) r.active = false;
    }
    var event = PondEvent.none;
    for (final k in koi) {
      final e = _swim(k, dt);
      if (e.index > event.index) event = e;
    }
    if (level.endless) _tendLilies(dt);
    return event;
  }

  PondEvent _swim(Koi k, double dt) {
    k.phase += dt;
    if (k.home) {
      _circle(k, dt);
      return PondEvent.none;
    }
    final lily = level.lilies[k.color];
    var goalX = 0.0;
    var goalY = 0.0;
    var pace = _cruise;
    PondFood? snack;
    if (!level.endless && lily.distanceTo(k.x, k.y) < homePull) {
      goalX = lily.x;
      goalY = lily.y;
      pace = _dash * 0.7;
    } else {
      var best = level.notice;
      for (final f in food) {
        if (!f.active) continue;
        final d = _distance(f.x, f.y, k.x, k.y);
        if (d < best) {
          best = d;
          snack = f;
        }
      }
      if (snack != null) {
        goalX = snack.x;
        goalY = snack.y;
        pace = _dash;
      }
    }
    if (pace > _cruise) {
      _steer(k, math.atan2(goalY - k.y, goalX - k.x), 4 * dt);
      // Slow down in tight turns so a koi never orbits its goal.
      final off = math.cos(math.atan2(goalY - k.y, goalX - k.x) - k.heading);
      pace *= math.max(0.2, off);
    } else {
      _wander(k, dt);
    }
    k.speed += (pace - k.speed) * math.min(1, dt * 4);
    k
      ..x += math.cos(k.heading) * k.speed * dt
      ..y += math.sin(k.heading) * k.speed * dt;
    _slideOffRocks(k, dt);
    k
      ..x = k.x.clamp(10, kPondWidth - 10)
      ..y = k.y.clamp(kPondTop + 10, kPondBottom - 10);

    if (snack != null && snack.active && _distance(snack.x, snack.y, k.x, k.y) < eatRange) {
      snack.active = false;
      fed++;
      k.fed++;
      if (level.endless) {
        _bloomNearest(k);
      } else {
        bloom[k.color] = math.min(2, k.fed);
      }
      return PondEvent.ate;
    }
    if (!level.endless && lily.distanceTo(k.x, k.y) < homeRange) {
      k.home = true;
      homeCount++;
      bloom[k.color] = 3;
      _ripple(lily.x, lily.y);
      return PondEvent.home;
    }
    return PondEvent.none;
  }

  static double _distance(double ax, double ay, double bx, double by) =>
      math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));

  static void _steer(Koi k, double wanted, double maxTurn) {
    final diff = math.atan2(math.sin(wanted - k.heading), math.cos(wanted - k.heading));
    k.heading += diff.clamp(-maxTurn, maxTurn);
  }

  void _wander(Koi k, double dt) {
    final nearEdge = k.x < 24 || k.x > kPondWidth - 24 || k.y < kPondTop + 24 || k.y > kPondBottom - 24;
    if (nearEdge) {
      _steer(k, math.atan2(170 - k.y, 90 - k.x), 1.5 * dt);
    } else {
      k.heading += math.sin(k.phase * 0.7 + k.color) * 0.6 * dt;
    }
  }

  void _slideOffRocks(Koi k, double dt) {
    for (final r in level.rocks) {
      final d = r.distanceTo(k.x, k.y);
      const edge = rockRadius + 4;
      if (d >= edge || d == 0) continue;
      final nx = (k.x - r.x) / d;
      final ny = (k.y - r.y) / d;
      // Push out, then along the side the koi is already leaning to.
      final side = math.cos(k.heading) * -ny + math.sin(k.heading) * nx >= 0 ? 1.0 : -1.0;
      k
        ..x = r.x + nx * edge - ny * side * 24 * dt
        ..y = r.y + ny * edge + nx * side * 24 * dt;
    }
  }

  /// A koi that is home swims slow laps around its lily.
  void _circle(Koi k, double dt) {
    final lily = level.lilies[k.color];
    final angle = math.atan2(k.y - lily.y, k.x - lily.x) + 0.6 * dt;
    final d = lily.distanceTo(k.x, k.y);
    final radius = d + (17 - d) * math.min(1, dt * 2);
    k
      ..x = (lily.x + math.cos(angle) * radius).clamp(10, kPondWidth - 10)
      ..y = (lily.y + math.sin(angle) * radius).clamp(kPondTop + 10, kPondBottom - 10);
    _steer(k, angle + math.pi / 2, 4 * dt);
  }

  void _bloomNearest(Koi k) {
    var best = -1;
    var bestDistance = double.infinity;
    for (var i = 0; i < bloom.length; i++) {
      final d = level.lilies[i].distanceTo(k.x, k.y);
      if (bloom[i] < 3 && d < bestDistance) {
        best = i;
        bestDistance = d;
      }
    }
    if (best >= 0) bloom[best]++;
  }

  /// In the free pond, open lilies close again one at a time.
  void _tendLilies(double dt) {
    _closeIn -= dt;
    if (_closeIn > 0) return;
    _closeIn = _openTime;
    final i = bloom.indexOf(3);
    if (i >= 0) bloom[i] = 0;
  }
}
