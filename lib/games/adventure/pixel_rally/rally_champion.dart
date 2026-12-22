import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_car.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sim.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_track.dart';

/// What champions can do. Everything they put on the road blinks first and
/// leaves a gap to drive through.
enum Trick {
  /// Two slicks and a gap.
  slick,

  /// Two shells side by side and a gap.
  shells,

  /// A sudden burst of speed.
  dash,

  /// A cloud over most of the road that slows down.
  smoke,

  /// Cones across the road with one gap.
  cones,

  /// Ice: hardly any grip.
  ice,

  /// Bolts that strike marked places, one after another.
  bolts,
}

class ChampionPlan {
  const ChampionPlan(this.name, this.first, this.second);

  final String name;
  final List<Trick> first;

  /// From the last lap on.
  final List<Trick> second;
}

const List<ChampionPlan> kChampions = [
  ChampionPlan('Farmer Fig', [Trick.cones, Trick.dash], [Trick.cones, Trick.slick, Trick.dash]),
  ChampionPlan('Captain Coral', [Trick.slick, Trick.shells], [Trick.shells, Trick.smoke, Trick.slick]),
  ChampionPlan('Dusty Dill', [Trick.smoke, Trick.cones], [Trick.smoke, Trick.dash, Trick.cones, Trick.shells]),
  ChampionPlan('Princess Pine', [Trick.ice, Trick.shells], [Trick.ice, Trick.cones, Trick.shells, Trick.dash]),
  ChampionPlan('DJ Volt', [Trick.bolts, Trick.slick], [Trick.bolts, Trick.smoke, Trick.dash, Trick.slick]),
  ChampionPlan(
    'Baron Bolt',
    [Trick.bolts, Trick.cones, Trick.shells],
    [Trick.bolts, Trick.ice, Trick.dash, Trick.smoke, Trick.shells],
  ),
];

/// The brain behind the tricks of a champion; the driving is ordinary.
class Champion {
  Champion(this.sim, this.car, int world) : plan = kChampions[world];

  final RallySim sim;
  final Car car;
  final ChampionPlan plan;
  Trick trick = Trick.dash;

  /// Steps left of the warning; 0 is no warning.
  int tell = 0;
  int _wait = 200;
  int _turn = 0;

  /// Test hook: uses only this trick.
  Trick? only;

  static const int tellSteps = 50;
  bool get second => car.lap >= kLaps - 1;

  void step() {
    if (car.finished != null) {
      tell = 0;
      return;
    }
    if (tell > 0) {
      tell--;
      if (tell == 0) {
        _do();
        _wait = second ? 260 : 340;
      }
      return;
    }
    if (_wait > 0) {
      _wait--;
      return;
    }
    // Not much fun when nobody is near.
    if ((car.travel - sim.player.travel).abs() > 150) return;
    final list = second ? plan.second : plan.first;
    trick = only ?? list[_turn++ % list.length];
    tell = tellSteps;
    sim.cue(Sfx.chime1, haptic: Haptic.light);
  }

  /// Test hook: starts a trick now.
  void now(Trick t) {
    trick = t;
    tell = tellSteps;
  }

  /// The next place in the middle of a straight: rows inside a bend would come
  /// as a surprise.
  int _straight(int at) {
    final t = car.track;
    for (final room in const [13, 9, 5]) {
      for (var k = 0; k < 120; k++) {
        if ([for (var i = 0; i <= room; i++) t.point(at + k - i).bend].every((b) => b == 0)) return at + k;
      }
    }
    return at;
  }

  void _do() {
    final p = sim.player;
    final n = car.track.length;
    final lead = car.travel - p.travel;
    // Behind the champion if that is in front of the player, else well ahead.
    final at = _straight(lead > 26 && lead < 120 ? car.at - 3 : p.at + 46) % n;
    final gap = (sim.rng.nextInt(3) - 1) * 20.0;
    void row(HazardKind kind, int where, double free) {
      for (final s in const [-20.0, 0.0, 20.0]) {
        if (s != free) sim.hazards.add(Hazard(kind, car.track, where % n, s, owner: car));
      }
    }

    switch (trick) {
      case Trick.slick:
        row(HazardKind.oil, at, gap);
      case Trick.cones:
        row(HazardKind.cone, at, gap);
        if (second) row(HazardKind.cone, _straight(at + 24), gap == 0 ? 20 : 0);
      case Trick.smoke:
        for (var i = 0; i < 4; i++) {
          row(HazardKind.smoke, at + i * 3, gap);
        }
      case Trick.ice:
        for (var i = 0; i < 6; i++) {
          row(HazardKind.ice, at + i * 3, gap);
        }
      case Trick.bolts:
        // The gap moves by one lane at most from row to row.
        var free = gap;
        var where = at;
        for (var i = 0; i < (second ? 4 : 3); i++) {
          row(HazardKind.bolt, where, free);
          where = _straight(where + 22);
          free = free == 0 ? (sim.rng.nextInt(2) == 0 ? -20 : 20) : 0;
        }
      case Trick.shells:
        for (final s in const [-20.0, 0.0, 20.0]) {
          // A little further apart than the cones: these come from behind.
          if (s != gap) sim.shells.add(Shell(car, at: car.at, side: s * 1.2, back: lead > 0));
        }
      case Trick.dash:
        car.push(110);
    }
    sim.cue(Sfx.whoosh, shake: 1);
  }
}

enum HazardKind { oil, cone, smoke, ice, bolt }

/// Something on the road for a while.
class Hazard {
  Hazard(this.kind, RallyTrack track, this.at, this.side, {required this.owner}) {
    final p = track.point(at);
    final (px, py) = p.beside(side);
    x = px;
    y = py;
  }

  final HazardKind kind;
  final int at;
  final double side;
  final Car owner;
  late final double x;
  late final double y;
  int age = 0;
  bool gone = false;

  /// Half its width.
  double get wide => kind == HazardKind.smoke || kind == HazardKind.ice ? 8 : 6;

  /// Blinks before it counts.
  bool get armed => age > 24;

  /// Bolts strike once, when somebody comes near.
  int struck = 0;
  int get life => kind == HazardKind.oil ? 1500 : 620;
}

/// A shell rolls along the road and bounces off the fences.
class Shell {
  Shell(this.owner, {required int at, required this.side, this.back = false, this.swing = 0}) : place = at.toDouble();

  final Car owner;
  final bool back;
  double place;
  double side;
  double swing;
  int age = 0;
  bool gone = false;

  int get at => place.floor();

  void step(RallyTrack track) {
    age++;
    place = (place + (back ? -1 : 1) * (back ? 70 : 205) * (1 / 60) / kGap) % track.length;
    side += swing / 60;
    if (side.abs() > kRoad + 8) {
      side = (kRoad + 8) * side.sign;
      swing = -swing;
    }
    if (age > 300) gone = true;
  }

  (double, double) where(RallyTrack track) {
    final p = track.point(at);
    final f = (place - at) * kGap;
    final (x, y) = p.beside(side);
    return (x + math.cos(p.angle) * f, y + math.sin(p.angle) * f);
  }
}
