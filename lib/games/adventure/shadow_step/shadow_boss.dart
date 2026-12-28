import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_extras.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_guard.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_map.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_sim.dart';

/// How a boss looks for the hero.
enum Sense {
  /// A beam of light goes round. Crates stop it.
  beam,

  /// Listens: whoever moves is heard.
  listen,

  /// Round lights follow the hero, slower than it walks.
  spots,

  /// A ring of sound runs through the hall. Crates stop it.
  pulse,

  /// Parts of the floor light up, first one half, then the other.
  tiles,

  /// Helpers run along marked rows.
  runners,

  // --- only in the Master Quest ---

  /// The opposite of [listen]: whoever stands still is noticed.
  fidget,

  /// A curtain of light is drawn across the hall. It is thin: walk towards it.
  curtain,

  /// The whole hall lights up for a moment. Only behind a crate is it dark.
  flare,
}

class HeistPlan {
  const HeistPlan(this.name, this.first, this.second);

  final String name;
  final List<Sense> first;
  final List<Sense> second;
}

const List<HeistPlan> kHeists = [
  HeistPlan('Madam Goose', [Sense.runners, Sense.listen], [Sense.runners, Sense.listen, Sense.pulse]),
  HeistPlan('Professor Hoot', [Sense.listen, Sense.spots], [Sense.listen, Sense.beam, Sense.spots]),
  HeistPlan('Old Beacon', [Sense.beam, Sense.pulse], [Sense.beam, Sense.runners, Sense.pulse]),
  HeistPlan('Abbess Bell', [Sense.pulse, Sense.tiles], [Sense.pulse, Sense.tiles, Sense.listen]),
  HeistPlan('Madame Tick', [Sense.tiles, Sense.beam], [Sense.tiles, Sense.beam, Sense.runners]),
  HeistPlan(
    'The Collector',
    [Sense.spots, Sense.listen, Sense.beam],
    [Sense.tiles, Sense.spots, Sense.listen, Sense.pulse, Sense.beam],
  ),
];

enum HeistMode { enter, wait, tell, act, beaten }

class ShadowBoss {
  ShadowBoss(this.sim, this.world)
    : plan = sim.run.master ? masterHeist(world) : kHeists[world],
      total = sim.map.loot.length {
    final (bx, by) = sim.map.boss!;
    x = (bx + 0.5) * kFloorTile;
    y = (by + 0.5) * kFloorTile;
  }

  final ShadowSim sim;
  final int world;
  final HeistPlan plan;
  final int total;
  late final double x;
  late final double y;
  HeistMode mode = HeistMode.enter;
  int timer = 0;
  int flash = 0;
  Sense sense = Sense.beam;
  int _turn = 0;

  /// 0 has no idea, 1 has caught the hero.
  double sure = 0;

  /// Beam direction, ring radius, lights.
  double angle = 0;
  double ring = 0;
  List<(double, double)> lights = [];

  /// Which half of the floor, or which rows, are next.
  int half = 0;

  /// Test hook: uses only this sense.
  Sense? only;

  static const int tellSteps = 54;

  /// Length of the warning; shorter in the Master Quest.
  late final int tell = (tellSteps * (sim.run.master ? kMasterTell : 1)).round();
  static const int flareWarn = 96;
  static const int flareOn = 24;
  static const double curtainPace = 50 / 60;
  static const double curtainSize = 8;

  /// Middle of the curtain, and the way it goes.
  double curtain = 0;
  int curtainWay = 1;
  static const int tileWarn = 56;
  static const int tileOn = 44;
  static const double spotSize = 19;

  int get left => sim.map.loot.length;
  bool get second => left * 2 <= total;
  (String, double) get bar => (plan.name, left / total);

  /// The first row of the hall is the back wall; it is 15 rows deep.
  static const double depth = 15 * kFloorTile;
  static const double width = kRoomWide * kFloorTile;

  void _to(HeistMode m) {
    mode = m;
    timer = 0;
  }

  /// Test hook: straight to a sense.
  void now(Sense s) {
    sense = s;
    _to(HeistMode.tell);
  }

  /// After the hero was caught.
  void calm() {
    sure = 0;
    if (mode != HeistMode.beaten) _to(HeistMode.wait);
  }

  void step() {
    timer++;
    if (flash > 0) flash--;
    switch (mode) {
      case HeistMode.enter:
        if (timer > 70) _to(HeistMode.wait);
      case HeistMode.wait:
        if (timer == 1) {
          final list = second ? plan.second : plan.first;
          sense = only ?? list[_turn++ % list.length];
        }
        if (timer > (second ? 50 : 80)) _to(HeistMode.tell);
      case HeistMode.tell:
        if (timer == 1) sim.cue(Sfx.chime1);
        if (timer >= tell) {
          _to(HeistMode.act);
          _begin();
        }
      case HeistMode.act:
        _act();
        if (mode != HeistMode.act) break;
        if (exposed(sim.body.cx, sim.body.cy, moving: sim.moving)) {
          // The ring is quick: whoever stands in it is caught, whoever runs
          // towards it slips through.
          sure += 1 / (sense == Sense.pulse ? 12 : 16);
          if (sure >= 1) sim.caught();
        } else {
          sure = math.max(0, sure - 1 / 50);
        }
      case HeistMode.beaten:
        if (timer % 8 == 0) sim.puff(x + timer * 13 % 40 - 20, y - timer * 7 % 30, 7, count: 9, sfx: Sfx.pop);
        if (timer > 110) sim.bossBeaten();
    }
  }

  void _begin() {
    final b = sim.body;
    // The beam starts on the side away from the hero.
    angle = math.atan2(b.cy - y, b.cx - x) + math.pi;
    ring = 8;
    half = 0;
    _draw(b.cx < width / 2 ? -1 : 1);
    lights = [(24, 30), (width - 24, 30), if (second) (width / 2, depth - 40)];
    // Never right on top of the hero, nor in the way out of its corner.
    lights = [
      for (final (lx, ly) in lights)
        if ((lx - b.cx).abs() + (ly - b.cy).abs() < 70) (width - lx, (ly + depth / 2) % depth) else (lx, ly),
    ];
  }

  void _draw(int way) {
    curtainWay = way;
    curtain = way > 0 ? 0 : width;
  }

  void _act() {
    switch (sense) {
      case Sense.beam:
        angle += (second ? 1.0 : 0.8) / 60;
        if (timer > (second ? 420 : 480)) _to(HeistMode.wait);
      case Sense.listen:
        if (timer > (second ? 100 : 80)) _to(HeistMode.wait);
      case Sense.spots:
        final b = sim.body;
        lights = [
          for (final (i, (lx, ly)) in lights.indexed)
            () {
              // Each light aims a little to its own side.
              final gx = b.cx + (i - 1) * 14 - lx;
              final gy = b.cy + (i == 2 ? 12 : -6) - ly;
              final d = math.max(1, math.sqrt(gx * gx + gy * gy));
              // Holds still at first, so nobody is cornered.
              final pace = timer < 40 ? 0 : 24 / 60;
              return (lx + gx / d * pace, ly + gy / d * pace);
            }(),
        ];
        if (timer > (second ? 330 : 270)) _to(HeistMode.wait);
      case Sense.pulse:
        ring += 74 / 60;
        if (ring > 210) {
          ring = 8;
          half++;
          if (half >= (second ? 3 : 2)) _to(HeistMode.wait);
        }
      case Sense.tiles || Sense.runners:
        if (timer % (tileWarn + tileOn) == 0) {
          half++;
          if (half >= (second ? 4 : 3)) _to(HeistMode.wait);
        }
        if (timer % (tileWarn + tileOn) == tileWarn) sim.cue(Sfx.whoosh);
      case Sense.fidget:
        if (timer % 20 == 1) sim.cue(Sfx.tick);
        if (timer > (second ? 150 : 110)) _to(HeistMode.wait);
      case Sense.curtain:
        curtain += curtainWay * curtainPace;
        if (curtain < 0 || curtain > width) {
          half++;
          if (half >= (second ? 2 : 1)) {
            _to(HeistMode.wait);
          } else {
            _draw(-curtainWay);
          }
        }
      case Sense.flare:
        if (timer % (flareWarn + flareOn) == flareWarn) sim.cue(Sfx.whoosh);
        if (timer % (flareWarn + flareOn) == 0) {
          half++;
          if (half >= (second ? 2 : 1)) _to(HeistMode.wait);
        }
    }
  }

  /// Whether the marked parts are on, not only announced.
  bool get lit => mode == HeistMode.act && timer % (tileWarn + tileOn) >= tileWarn;

  bool get flares => mode == HeistMode.act && timer % (flareWarn + flareOn) >= flareWarn;

  /// Whether a part of the floor belongs to the half that is next.
  bool inHalf(double px, double py) {
    final bx = (px / 36).floor();
    final by = (py / 36).floor();
    return (bx + by + half).isEven;
  }

  /// Rows of the helpers, three apart.
  bool inLane(double py) => ((py / kFloorTile).floor() + half * 2) % 4 == 0;

  /// Where a helper is on its row while the rows are on.
  double get runnerX {
    final t = (timer % (tileWarn + tileOn) - tileWarn) / tileOn;
    return half.isEven ? t * (width + 60) - 30 : width + 30 - t * (width + 60);
  }

  /// Whether the sense in use notices somebody at a place now.
  bool exposed(double px, double py, {required bool moving}) {
    if (mode != HeistMode.act || py > depth) return false;
    final dx = px - x;
    final dy = py - y;
    final d = math.sqrt(dx * dx + dy * dy);
    switch (sense) {
      case Sense.beam:
        final at = math.atan2(dy, dx);
        final hit = turnBetween(angle, at).abs() < 0.17 || (second && turnBetween(angle + math.pi, at).abs() < 0.17);
        return hit && sim.map.clear(x, y, px, py);
      case Sense.listen:
        return moving;
      case Sense.spots:
        return lights.any((l) => (l.$1 - px) * (l.$1 - px) + (l.$2 - py) * (l.$2 - py) < spotSize * spotSize);
      case Sense.pulse:
        return (d - ring).abs() < 8 && sim.map.clear(x, y, px, py);
      case Sense.tiles:
        return lit && inHalf(px, py);
      case Sense.runners:
        return lit && inLane(py) && (px - runnerX).abs() < 16;
      case Sense.fidget:
        return !moving;
      case Sense.curtain:
        return (px - curtain).abs() < curtainSize;
      case Sense.flare:
        return flares && sim.map.clear(x, y, px, py);
    }
  }

  void robbed() {
    flash = 20;
    if (left > 0) return;
    sim.cue(Sfx.chime5, shake: 3, freeze: 10);
    _to(HeistMode.beaten);
  }
}
