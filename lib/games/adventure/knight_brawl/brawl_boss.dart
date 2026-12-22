import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

enum BrawlAttack {
  /// A big swing in its own lane.
  swing,

  /// Runs along its lane to the other side.
  charge,

  /// A shock runs along its lane: jump or change lanes.
  wave,

  /// A shock runs along both lanes: only a jump helps.
  quake,

  /// Things fall on marked spots.
  rain,

  /// Calls two helpers.
  call,

  /// Turns towards the hero in both lanes: run.
  whirl,

  /// Jumps up; the shadow follows, then lands.
  leap,

  /// One whole lane lights up, then burns.
  lane,
}

class BrawlPlan {
  const BrawlPlan(this.first, this.second, {required this.hp});

  final List<BrawlAttack> first;
  final List<BrawlAttack> second;
  final double hp;
}

const List<BrawlPlan> kBrawlPlans = [
  BrawlPlan([BrawlAttack.swing, BrawlAttack.wave], [BrawlAttack.rain, BrawlAttack.swing, BrawlAttack.wave], hp: 38),
  BrawlPlan([BrawlAttack.charge, BrawlAttack.call], [BrawlAttack.quake, BrawlAttack.charge, BrawlAttack.wave], hp: 44),
  BrawlPlan([BrawlAttack.leap, BrawlAttack.swing], [BrawlAttack.leap, BrawlAttack.rain, BrawlAttack.quake], hp: 50),
  BrawlPlan([BrawlAttack.lane, BrawlAttack.quake], [BrawlAttack.lane, BrawlAttack.charge, BrawlAttack.rain], hp: 56),
  BrawlPlan(
    [BrawlAttack.whirl, BrawlAttack.rain],
    [BrawlAttack.whirl, BrawlAttack.lane, BrawlAttack.leap, BrawlAttack.call],
    hp: 60,
  ),
  BrawlPlan(
    [BrawlAttack.swing, BrawlAttack.lane, BrawlAttack.charge],
    [BrawlAttack.quake, BrawlAttack.whirl, BrawlAttack.rain, BrawlAttack.leap, BrawlAttack.lane],
    hp: 72,
  ),
];

enum BrawlMode { enter, wait, tell, act, open, beaten }

class BrawlBoss {
  BrawlBoss(this.sim, this.world) : plan = kBrawlPlans[world], hp = kBrawlPlans[world].hp, x = sim.camera + 220;

  static const List<String> names = [
    'Baron Bun', 'Captain Kipper', 'Old Mossback', 'Big Frosta', 'Ringmaster Rondo', 'Duke Vinegar', //
  ];

  final BrawlSim sim;
  final int world;
  final BrawlPlan plan;
  double hp;
  double x;
  int lane = 1;
  double y = 216;
  double z = 0;
  int face = -1;
  BrawlMode mode = BrawlMode.enter;
  int timer = 0;
  int flash = 0;
  int walked = 0;
  int _turn = 0;
  int _count = 0;
  double _spin = 0;
  BrawlAttack attack = BrawlAttack.swing;

  /// Test hook: uses only this attack.
  BrawlAttack? only;

  /// Shocks on the ground: place, lane (2 for both) and direction.
  final List<(double, int, int)> shocks = [];

  /// Spots where something will fall: place, lane and steps left.
  final List<(double, int, int)> falling = [];

  /// The lane that is about to burn, and whether it does.
  int hotLane = -1;
  bool burning = false;

  bool get second => hp * 2 <= plan.hp;
  bool get weak => mode == BrawlMode.open;
  int get tellSteps => second ? 38 : 46;
  int get openSteps => second ? 110 : 130;
  (String, double) get bar => (names[world], hp / plan.hp);
  double get _left => sim.camera + 24;
  double get _right => sim.camera + kView - 24;

  void _to(BrawlMode m) {
    mode = m;
    timer = 0;
  }

  void step() {
    timer++;
    if (flash > 0) flash--;
    y += (kLaneY[lane] - y).clamp(-1.8, 1.8);
    _shocks();
    _falling();
    if (burning && sim.lane == hotLane && sim.z < 60) sim.hurt(sim.x - sim.face);
    switch (mode) {
      case BrawlMode.enter:
        x -= 1;
        walked++;
        if (x <= _right - 8) _to(BrawlMode.wait);
      case BrawlMode.wait:
        if (timer == 1) {
          final list = second ? plan.second : plan.first;
          attack = only ?? list[_turn++ % list.length];
          _count = 0;
        }
        _walk();
      case BrawlMode.tell:
        if (timer == 1) {
          sim.cue(Sfx.chime1);
          if (attack == BrawlAttack.lane) hotLane = sim.lane;
        }
        if (timer >= tellSteps) {
          _to(BrawlMode.act);
          _begin();
        }
      case BrawlMode.act:
        _act();
      case BrawlMode.open:
        if (timer > openSteps) _to(BrawlMode.wait);
      case BrawlMode.beaten:
        if (timer % 8 == 0) {
          sim.puff(x + timer * 7 % 40 - 20, y - timer * 5 % 44, 4 + timer ~/ 8 % 4, count: 10, sfx: Sfx.pop);
        }
        if (timer > 110) sim.bossBeaten();
    }
  }

  void _walk() {
    final d = sim.x - x;
    face = d >= 0 ? 1 : -1;
    // Where it wants to stand before the attack.
    final goal = switch (attack) {
      BrawlAttack.swing => (sim.x - face * 34).clamp(_left, _right),
      BrawlAttack.charge => d < 0 ? _right : _left,
      BrawlAttack.wave || BrawlAttack.quake || BrawlAttack.lane =>
        // The far side, so that a shock needs time to arrive.
        sim.x < sim.camera + 90 ? _right - 6 : _left + 6,
      BrawlAttack.whirl => (sim.x - face * 64).clamp(_left, _right),
      _ => sim.camera + (d < 0 ? 128 : 52),
    };
    final step = (goal - x).clamp(-0.95, 0.95);
    x += step;
    if (step.abs() > 0.2) walked++;
    if (timer == 20 && attack != BrawlAttack.whirl) lane = sim.lane;
    if ((timer > 40 && (goal - x).abs() < 2) || timer > 150) _to(BrawlMode.tell);
  }

  bool _near(double reach, {bool front = false, bool both = false}) {
    if (!both && sim.lane != lane) return false;
    final d = sim.x - x;
    return front ? d * face > -8 && d * face < reach : d.abs() < reach;
  }

  void _begin() {
    switch (attack) {
      case BrawlAttack.wave:
        shocks.add((x + face * 12, lane, face));
        sim.cue(Sfx.bump, shake: 2);
      case BrawlAttack.quake:
        shocks.add((x + face * 12, 2, face));
        sim.cue(Sfx.bump, shake: 4, haptic: Haptic.heavy);
      case BrawlAttack.charge || BrawlAttack.leap || BrawlAttack.whirl:
        _spin = 0;
        sim.cue(Sfx.whoosh);
      case BrawlAttack.lane:
        burning = true;
        sim.cue(Sfx.whoosh, shake: 2);
      case BrawlAttack.call:
        sim
          ..spawn(0, sim.camera - 12, 0)
          ..spawn(1, sim.camera + kView + 12, 1)
          ..cue(Sfx.chime4);
      case _:
        break;
    }
  }

  void _act() {
    switch (attack) {
      case BrawlAttack.swing:
        if (timer < 9 && _near(42, front: true) && sim.z < 24) sim.hurt(x);
        if (timer == 1) sim.cue(Sfx.whoosh, shake: 2);
        if (timer == 24 && second && _count == 0) {
          // A second one after turning round.
          _count = 1;
          face = sim.x >= x ? 1 : -1;
          lane = sim.lane;
          _to(BrawlMode.tell);
          return;
        }
        if (timer > 24) _to(BrawlMode.open);
      case BrawlAttack.charge:
        x += face * (second ? 3.1 : 2.6);
        walked += 3;
        if (_near(22) && sim.z < 18) sim.hurt(x);
        if (x < _left || x > _right) {
          x = x.clamp(_left, _right);
          sim.cue(Sfx.bump, shake: 3);
          if (second && _count == 0) {
            _count = 1;
            face = -face;
            lane = sim.lane;
            _to(BrawlMode.tell);
          } else {
            _to(BrawlMode.open);
          }
        }
      case BrawlAttack.wave:
        if (second && timer == 50) {
          lane = sim.lane;
          shocks.add((x + face * 12, lane, face));
          sim.cue(Sfx.bump, shake: 2);
        }
        if (timer > (second ? 110 : 70)) _to(BrawlMode.open);
      case BrawlAttack.quake:
        if (timer == 58 && second) {
          shocks.add((x + face * 12, 2, face));
          sim.cue(Sfx.bump, shake: 4);
        }
        if (timer > (second ? 130 : 80)) _to(BrawlMode.open);
      case BrawlAttack.rain:
        if (timer % 26 == 1 && _count < (second ? 6 : 4)) {
          _count++;
          falling
            ..add((sim.x, sim.lane, 46))
            ..add((sim.camera + 14 + sim.rng.nextInt(152), sim.rng.nextInt(2), 46));
          sim.cue(Sfx.pop);
        }
        if (timer > (second ? 210 : 160)) _to(BrawlMode.open);
      case BrawlAttack.call:
        if (timer > 60) _to(BrawlMode.open);
      case BrawlAttack.whirl:
        final d = sim.x - x;
        // Too heavy to turn on the spot: a jump over it helps.
        _spin += (d.sign * (second ? 0.98 : 0.86) - _spin) * 0.035;
        x = (x + _spin).clamp(_left - 8, _right + 8);
        walked++;
        if (timer % 12 == 0) {
          face = -face;
          sim.cue(Sfx.tick);
        }
        if (_near(26, both: true) && sim.z < 18) sim.hurt(x);
        if (timer > 130) _to(BrawlMode.open);
      case BrawlAttack.leap:
        const up = 74;
        if (timer <= up) {
          z = timer < 20 ? timer * 11 : (timer > up - 14 ? (up - timer) * 15.0 : 220);
          if (timer > 14 && timer < up - 20) {
            x += (sim.x - x).clamp(-1.5, 1.5);
            lane = sim.lane;
          }
          if (timer == up) {
            z = 0;
            sim.cue(Sfx.bump, shake: 4, haptic: Haptic.heavy);
            sim.puff(x, y, 4, count: 14);
            if (_near(27)) sim.hurt(x);
            if (second) {
              shocks
                ..add((x, lane, 1))
                ..add((x, lane, -1));
            }
          }
        }
        if (timer > up + 20) _to(BrawlMode.open);
      case BrawlAttack.lane:
        if (timer == 34) {
          burning = false;
          hotLane = -1;
          if (second && _count < 1) {
            _count++;
            hotLane = sim.lane;
            _to(BrawlMode.tell);
            timer = 1;
            return;
          }
        }
        if (timer > 44) _to(BrawlMode.open);
    }
  }

  void _shocks() {
    for (var i = 0; i < shocks.length; i++) {
      final (sx, inLane, dir) = shocks[i];
      final nx = sx + dir * (second ? 112 : 98) * kStep;
      shocks[i] = (nx, inLane, dir);
      if ((inLane == 2 || inLane == sim.lane) && (sim.x - nx).abs() < 8 && sim.z < 9) sim.hurt(nx);
    }
    shocks.removeWhere((s) => s.$1 < sim.camera - 10 || s.$1 > sim.camera + kView + 10);
  }

  void _falling() {
    for (var i = 0; i < falling.length; i++) {
      final (fx, inLane, left) = falling[i];
      falling[i] = (fx, inLane, left - 1);
      if (left != 1) continue;
      sim.puff(fx, kLaneY[inLane], 6, sfx: Sfx.bump);
      if (inLane == sim.lane && (sim.x - fx).abs() < 13 && sim.z < 30) sim.hurt(fx);
    }
    falling.removeWhere((f) => f.$3 <= 0);
  }

  /// A blow of the hero; true when it landed.
  bool struck(double n, {required double reach, bool facing = false}) {
    if (mode == BrawlMode.beaten || mode == BrawlMode.enter || flash > 0 || z > 30) return false;
    final d = x - sim.x;
    if (facing ? (d * sim.face < -14 || d * sim.face > reach + 12 || sim.lane != lane) : d.abs() > reach + 10) {
      return false;
    }
    _damage(weak ? n : n * 0.25);
    return true;
  }

  /// A creature thrown at the boss.
  void struckBy(Bruiser f) {
    if (mode == BrawlMode.beaten || mode == BrawlMode.enter || flash > 0 || (f.x - x).abs() > 24) return;
    _damage(5);
    f.vx = -f.vx * 0.3;
  }

  void _damage(double n) {
    hp = math.max(0, hp - n);
    flash = 7;
    sim.puff(
      x - face * 4,
      y - 26 - z,
      weak ? 7 : 3,
      count: weak ? 8 : 3,
      sfx: weak ? Sfx.bump : Sfx.tick,
      freeze: weak ? 4 : 1,
    );
    if (hp > 0) return;
    shocks.clear();
    falling.clear();
    burning = false;
    hotLane = -1;
    z = 0;
    sim
      ..foes.clear()
      ..missiles.clear()
      ..score += 500
      ..cue(Sfx.chime5, shake: 4, freeze: 14);
    _to(BrawlMode.beaten);
  }
}
