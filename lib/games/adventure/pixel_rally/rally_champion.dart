import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_car.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_extras.dart';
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

  // Only in the Master Quest, one per champion.

  /// Three turnips that roll from side to side.
  turnips,

  /// Water over the whole road that pushes to one side.
  wave,

  /// Boxes that hold a pickle: they cost the item and the turbo.
  pickles,

  /// Snowballs that come rolling and grow.
  snowballs,

  /// Rows of lamps that go on and off, with one lane always dark.
  strobe,

  /// A winding trail of flames.
  jets,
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

  /// Steps of warning in this race.
  int get warning => sim.run.master ? 38 : tellSteps;

  /// What it does now; in the Master Quest one more thing.
  List<Trick> get tricks => [...second ? plan.second : plan.first, if (sim.run.master) kMasterTricks[sim.world]];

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
        _wait = ((second ? 260 : 340) * (sim.run.master ? 0.85 : 1)).round();
      }
      return;
    }
    if (_wait > 0) {
      _wait--;
      return;
    }
    // Not much fun when nobody is near.
    if ((car.travel - sim.player.travel).abs() > 150) return;
    final list = tricks;
    trick = only ?? list[_turn++ % list.length];
    tell = warning;
    sim.cue(Sfx.chime1, haptic: Haptic.light);
  }

  /// Test hook: starts a trick now.
  void now(Trick t) {
    trick = t;
    tell = warning;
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
    void put(Hazard h) {
      sim.hazards.add(h);
      // The cones of a Master track must not stand in the gap.
      for (final i in car.track.items) {
        final d = (i.at - h.at).abs();
        if (i.thing == RoadThing.cone && (d < 14 || d > n - 14)) i.gone = h.life;
      }
    }

    void row(HazardKind kind, int where, double free) {
      for (final s in const [-20.0, 0.0, 20.0]) {
        if (s != free) put(Hazard(kind, car.track, where % n, s, owner: car));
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
      case Trick.turnips:
        for (var i = 0; i < 3; i++) {
          final roll = i.isEven ? 16.0 : -16.0;
          put(Hazard(HazardKind.turnip, car.track, _straight(at + i * 16) % n, -roll, owner: car, roll: roll));
        }
      case Trick.wave:
        final push = sim.rng.nextInt(2) == 0 ? -1.0 : 1.0;
        for (var i = 0; i < (second ? 6 : 4); i++) {
          put(Hazard(HazardKind.water, car.track, (at + i * 4) % n, 0, owner: car, roll: push));
        }
      case Trick.pickles:
        row(HazardKind.pickle, at, gap);
        if (second) row(HazardKind.pickle, _straight(at + 24), gap == 0 ? 20 : 0);
      case Trick.snowballs:
        // Moving things need a wider gap, as shells do.
        for (final s in const [-20.0, 0.0, 20.0]) {
          if (s != gap) put(Hazard(HazardKind.snowball, car.track, at, s * 1.2, owner: car, run: -0.1));
        }
      case Trick.strobe:
        var free = gap;
        var where = at;
        for (var i = 0; i < (second ? 4 : 3); i++) {
          row(HazardKind.lamp, where, free);
          where = _straight(where + 22);
          free = free == 0 ? (sim.rng.nextInt(2) == 0 ? -20 : 20) : 0;
        }
      case Trick.jets:
        // Along the straight, not into the bend behind it.
        final from = (at - 4 - p.at) % n < 24 ? at : at - 4;
        final lane = sim.rng.nextInt(2) == 0 ? -19 : 19;
        for (var i = 0; i < (second ? 9 : 7); i++) {
          put(Hazard(HazardKind.flame, car.track, (from + i * 2) % n, lane + math.sin(i * 0.9) * 5, owner: car));
        }
    }
    sim.cue(Sfx.whoosh, shake: 1);
  }
}

enum HazardKind { oil, cone, smoke, ice, bolt, turnip, water, pickle, snowball, lamp, flame }

/// Something on the road for a while.
class Hazard {
  Hazard(this.kind, this.track, this.at, this.side, {required this.owner, this.roll = 0, this.run = 0})
    : _place = at + 0.0 {
    _stand();
  }

  final HazardKind kind;
  final RallyTrack track;
  int at;
  double side;
  final Car owner;
  double x = 0;
  double y = 0;
  int age = 0;

  /// Pixels it rolls across the road in a second. For water, the side it
  /// pushes to.
  double roll;

  /// Points it moves along the track in a step.
  final double run;
  double _place;

  static const double _edge = kRoad - 7;

  void _stand() {
    final i = _place.floor();
    at = i % track.length;
    final p = track.point(i);
    final (px, py) = p.beside(side);
    final f = (_place - i) * kGap;
    x = px + math.cos(p.angle) * f;
    y = py + math.sin(p.angle) * f;
  }

  bool get _rolls => kind == HazardKind.turnip;

  int _rolled = 0;

  /// Moves what moves, once it counts. What rolls along the track waits until
  /// the player is [near], so that it always meets the car on the straight.
  void move({required bool near}) {
    if (!armed || (!_rolls && run == 0)) return;
    if (run != 0 && _rolled == 0 && !near) return;
    _rolled++;
    if (_rolls) {
      side += roll / 60;
      if (side.abs() > _edge) {
        side = _edge * side.sign;
        roll = -roll;
      }
    }
    _place += run;
    _stand();
  }

  /// Where it will be across the road in [seconds].
  double sideIn(double seconds) {
    if (!_rolls) return side;
    final s = side + roll * seconds;
    return s.abs() > _edge ? s.sign * _edge * 2 - s : s;
  }

  bool gone = false;

  /// Half its width.
  double get wide => switch (kind) {
    HazardKind.smoke || HazardKind.ice => 8,
    HazardKind.water => 36,
    HazardKind.snowball => math.min(widest, 4 + _rolled / 9),
    HazardKind.flame => 4,
    _ => 6,
  };

  /// Half of what it can grow to.
  double get widest => kind == HazardKind.snowball ? 7 : wide;

  /// Whether a lamp is on.
  bool get lit => age % 90 < 50;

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
