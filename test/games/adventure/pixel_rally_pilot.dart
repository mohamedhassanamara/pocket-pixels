import 'dart:math' as math;

import 'package:pocket_pixels/games/adventure/pixel_rally/pixel_rally_game.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_driver.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sim.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_track.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

const rallyGame = PixelRallyGame();

/// Ways to drive by the wheel and the buttons.
const List<Temper> rallyStyles = [
  Temper('Slides', pace: 1, cuts: 15, drifts: true),
  Temper('Wide', pace: 1, cuts: 8, drifts: true),
  Temper('Middle', pace: 1, cuts: 0, drifts: true),
  Temper('Quick hands', pace: 1, cuts: 10, drifts: true, patience: 20),
  Temper('Grip', pace: 1, cuts: 12),
  Temper('Left', pace: 1, cuts: 8, drifts: true, lane: -8),
  Temper('Right', pace: 1, cuts: 8, drifts: true, lane: 8),
];

/// Drives the player through the pad, the way a person does.
class RallyPilot {
  RallyPilot(this.s, Temper temper, {this.postcards = false}) : _driver = Driver(s, s.player, temper);

  final RallySim s;
  final bool postcards;
  final Driver _driver;
  int _held = 0;

  StagePad next() {
    if (!s.running) return StagePad.none;
    final d = _driver.next();
    final held = (d.drift ? 1 : 0) | (d.turbo ? 2 : 0) | (d.item ? 4 : 0);
    final pressed = held & ~_held;
    _held = held;
    return StagePad(x: (postcards ? _toCard() : null) ?? d.steer, held: held, pressed: pressed);
  }

  /// Steers onto the grass for a postcard that lies ahead.
  double? _toCard() {
    final cards = [
      for (final i in s.track.items)
        if (i.thing == RoadThing.postcard) i,
    ];
    for (final (n, c) in cards.indexed) {
      final ahead = (c.at - s.player.at) % s.track.length;
      if (s.secrets >> n & 1 == 1 || ahead > 16) continue;
      final off = wrapAngle(math.atan2(c.y - s.player.y, c.x - s.player.x) - s.player.way);
      return (off * 2.6).clamp(-1.0, 1.0);
    }
    return null;
  }
}

void drive(RallySim s, RallyPilot pilot, {double seconds = 300}) {
  while (!s.won && !s.failed && s.frame * kStep < seconds) {
    s
      ..advance(pilot.next())
      ..cues.clear();
  }
}
