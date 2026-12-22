import 'dart:math' as math;

import 'package:pocket_pixels/games/adventure/pixel_rally/rally_car.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_champion.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sim.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_track.dart';

/// How a rival drives.
class Temper {
  const Temper(
    this.name, {
    required this.pace,
    this.lane = 0,
    this.cuts = 10,
    this.drifts = false,
    this.shoves = false,
    this.patience = 120,
    this.wobble = 0,
  });

  final String name;

  /// Share of the top speed it goes for.
  final double pace;

  /// Side of the road it likes, in pixels.
  final double lane;

  /// How far it cuts into bends.
  final double cuts;

  /// Slides through tight bends to fill its turbo.
  final bool drifts;

  /// Drives into cars beside it.
  final bool shoves;

  /// Steps it keeps an item before using it.
  final int patience;

  /// Swings from side to side.
  final double wobble;
}

const List<Temper> kTempers = [
  // Stands in for the player in tests and after the finish.
  Temper('Autopilot', pace: 1, cuts: 15, drifts: true),
  Temper('Dot', pace: 0.975, cuts: 6, patience: 240),
  Temper('Zip', pace: 0.985, cuts: 13, drifts: true, wobble: 5),
  Temper('Moss', pace: 0.98, lane: -9, cuts: 16),
  Temper('Bruno', pace: 0.965, shoves: true, lane: 8),
  Temper('Pearl', pace: 0.975, patience: 40, lane: 4),
  // The champion of a cup.
  Temper('Champion', pace: 0.93, cuts: 14, drifts: true),
];

/// Decides for one car, once per step.
class Driver {
  Driver(this.sim, this.car, this.temper);

  final RallySim sim;
  final Car car;
  final Temper temper;
  double _lane = 0;
  int _held = 0;

  /// Points from [car] to a place on the track, ahead only.
  int _ahead(int at) => (at - car.at) % car.track.length;

  Drive next() {
    final track = car.track;
    final look = 5 + car.speed ~/ 17;
    final p = track.point(car.at + look);
    final far = track.point(car.at + look + 8);
    var want = temper.lane + (p.bend != 0 ? p.bend : far.bend) * temper.cuts;
    if (temper.wobble > 0) want += math.sin(sim.frame / 50) * temper.wobble;
    // Towards pads and boxes.
    for (final i in track.items) {
      final d = _ahead(i.at);
      if (d < 3 || d > 26 || i.gone > 0) continue;
      if (i.thing == RoadThing.boost) want = i.side;
      if (i.thing == RoadThing.box && car.item == null && (i.side - car.side).abs() < 12) want = i.side;
      if (i.thing == RoadThing.puddle || i.thing == RoadThing.cone) want = _around(want, i.side, 19);
    }
    if (temper.shoves) {
      for (final o in sim.cars) {
        if (o != car && _ahead(o.at) < 5 && (o.side - car.side).abs() < 26) want = o.side;
      }
    }
    // Everything in the way, as distance, side and half its width. Every row
    // leaves a gap: goes for the nearest free place.
    final rows = <(int, double, double)>[
      for (final h in sim.hazards)
        if (_ahead(h.at) < 30 && h.kind != HazardKind.water)
          (_ahead(h.at), h.sideIn(_ahead(h.at) * kGap / math.max(60, car.speed)), h.widest + 8),
      for (final s in sim.shells)
        if (s.owner != car || s.age > 80)
          if (s.back ? _ahead(s.at) < 34 : _ahead(car.at * 2 - s.at + 5) < 31) (s.back ? _ahead(s.at) : 0, s.side, 14),
    ];
    var aim = p;
    if (rows.isNotEmpty) {
      // One row at a time.
      final first = rows.map((h) => h.$1).reduce(math.min);
      rows.removeWhere((h) => h.$1 > first + 5);
      double? best;
      for (var s = -kRoad + 5; s <= kRoad - 5; s += 2) {
        if (rows.any((h) => (h.$2 - s).abs() < h.$3)) continue;
        if (best == null || (s - car.side).abs() < (best - car.side).abs()) best = s;
      }
      if (best != null) {
        want = best;
        // Has to be in the gap when it gets there, not later.
        if (first < look) aim = track.point(car.at + math.max(4, first));
      }
    }
    _lane += (want.clamp(-kRoad + 5, kRoad - 5) - _lane) * (rows.isEmpty ? 0.12 : 0.3);
    final (tx, ty) = aim.beside(_lane);
    final off = wrapAngle(math.atan2(ty - car.y, tx - car.x) - car.way);
    _held = car.item == null ? 0 : _held + 1;
    return Drive(
      steer: ((off - (car.drifting ? car.slip * 0.35 : 0)) * 2.6).clamp(-1.0, 1.0),
      drift: temper.drifts && p.bend != 0 && off.abs() > 0.3,
      turbo: car.meter > 0.35 && far.bend == 0 && p.bend == 0,
      item: _held > temper.patience && _useful(car.item),
    );
  }

  double _around(double want, double side, double room) =>
      (want - side).abs() >= room ? want : (want >= side && side < 14 || side < -14 ? side + room : side - room);

  bool _useful(RallyItem? i) => switch (i) {
    null => false,
    RallyItem.fizz => car.track.point(car.at + 12).bend == 0,
    RallyItem.shell => sim.cars.any((o) => o != car && _ahead(o.at) > 2 && _ahead(o.at) < 45),
    RallyItem.oil => sim.cars.any((o) => o != car && (car.at - o.at) % car.track.length < 40),
  };
}
