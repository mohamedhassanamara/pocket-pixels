import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sim.dart';

enum StarAttack {
  /// Aimed shots, one after another.
  aimed,

  /// A wide fan, then a second one in between.
  fan,
  ring,

  /// A strip of sky lights up, then a beam comes down there. Three times.
  beam,

  /// Rows of shots with one gap.
  curtain,
  spiral,

  /// Lights that follow and can be shot.
  seekers,

  /// Goes over the ship and drops down.
  dive,

  /// Lays mines.
  mines,
}

class StarPlan {
  const StarPlan(this.first, this.second, this.parts, {required this.core, required this.each});

  final List<StarAttack> first;
  final List<StarAttack> second;

  /// Where the outer parts sit, from the middle of the boss.
  final List<(double, double)> parts;

  /// Strength of the core; the parts together have about the same.
  final double core;
  final double each;
}

const List<StarPlan> kStarPlans = [
  StarPlan(
    [StarAttack.aimed, StarAttack.fan],
    [StarAttack.dive, StarAttack.ring, StarAttack.fan],
    [(-44, 2), (44, 2)],
    core: 150,
    each: 75,
  ),
  StarPlan(
    [StarAttack.mines, StarAttack.aimed],
    [StarAttack.dive, StarAttack.beam, StarAttack.mines],
    [(-44, 8), (44, 8)],
    core: 170,
    each: 85,
  ),
  StarPlan(
    [StarAttack.ring, StarAttack.seekers],
    [StarAttack.spiral, StarAttack.curtain, StarAttack.ring],
    [(-42, 12), (-18, 26), (18, 26), (42, 12)],
    core: 190,
    each: 48,
  ),
  StarPlan(
    [StarAttack.curtain, StarAttack.beam],
    [StarAttack.dive, StarAttack.curtain, StarAttack.spiral],
    [(-46, 0), (46, 0)],
    core: 210,
    each: 105,
  ),
  StarPlan(
    [StarAttack.beam, StarAttack.fan],
    [StarAttack.dive, StarAttack.beam, StarAttack.seekers, StarAttack.curtain],
    [(-46, -6), (46, -6), (-30, 24), (30, 24)],
    core: 230,
    each: 58,
  ),
  StarPlan(
    [StarAttack.ring, StarAttack.beam, StarAttack.aimed],
    [StarAttack.spiral, StarAttack.dive, StarAttack.curtain, StarAttack.seekers, StarAttack.beam],
    [(-46, -4), (46, -4), (-42, 22), (42, 22)],
    core: 270,
    each: 68,
  ),
];

enum StarMode { enter, wait, tell, act, open, beaten }

class StarPart {
  StarPart(this.dx, this.dy, this.hp);

  final double dx;
  final double dy;
  double hp;
  int flash = 0;
}

class StarBoss {
  StarBoss(this.sim, this.world)
    : plan = kStarPlans[world],
      core = kStarPlans[world].core,
      parts = [for (final (x, y) in kStarPlans[world].parts) StarPart(x, y, kStarPlans[world].each)];

  static const List<String> names = [
    'Admiral Gullwing', 'Big Pinch', 'The Humming Bell', 'Old Icebelly', 'The Stamper', 'The Undeliverer', //
  ];

  final StarSim sim;
  final int world;
  final StarPlan plan;
  double core;
  final List<StarPart> parts;
  double x = 90;
  double y = -50;
  StarMode mode = StarMode.enter;
  int timer = 0;
  int _turn = 0;
  int _count = 0;
  int flash = 0;
  StarAttack attack = StarAttack.aimed;
  StarAttack? only;

  /// Middle of the strip that is about to be lit, and whether it burns.
  double beamX = -1;
  bool beamOn = false;
  double _gap = 90;
  double _diveX = 90;

  static const double restY = 74;
  static const double half = 24;
  static const double beamHalf = 13;

  double get _all => plan.core + plan.each * plan.parts.length;
  (String, double) get bar => (names[world], (core + parts.fold<double>(0, (a, p) => a + math.max(0, p.hp))) / _all);

  /// Every outer part is gone: the core fights alone.
  bool get second => parts.isEmpty;
  bool get weak => second && mode == StarMode.open;
  int get tellSteps => second ? 38 : 46;
  int get openSteps => second ? 130 : 60;
  Iterable<(double, double)> get targets => [for (final p in parts) (x + p.dx, y + p.dy), if (second) (x, y)];

  void _to(StarMode m) {
    mode = m;
    timer = 0;
  }

  void step() {
    timer++;
    if (flash > 0) flash--;
    for (final p in parts) {
      if (p.flash > 0) p.flash--;
    }
    if (beamOn && (sim.x - beamX).abs() < beamHalf + StarSim.shipHalf - 1) sim.hurt();
    switch (mode) {
      case StarMode.enter:
        y += (restY - y) * 0.05;
        if (timer > 80) _to(StarMode.wait);
      case StarMode.wait:
        if (timer == 1) _choose();
        final goal = attack == StarAttack.dive ? _diveX : 90 + math.sin(sim.frame / 60) * 22;
        x += (goal - x).clamp(-1.8, 1.8);
        y += (restY - y).clamp(-2.4, 2.4);
        if (timer > 40 && (y - restY).abs() < 1 && (attack != StarAttack.dive || (x - goal).abs() < 1)) {
          _to(StarMode.tell);
        }
      case StarMode.tell:
        if (timer == 1) sim.cue(Sfx.chime1);
        if (attack == StarAttack.beam) beamX = _count == 0 && timer == 1 ? sim.x : beamX;
        if (timer >= tellSteps) {
          _to(StarMode.act);
          _count = 0;
        }
      case StarMode.act:
        _act();
      case StarMode.open:
        if (timer > openSteps) _to(StarMode.wait);
      case StarMode.beaten:
        if (timer % 6 == 0) {
          sim.puff(
            x + (timer * 13 % 60) - 30,
            y + (timer * 7 % 34) - 17,
            5 + timer ~/ 6 % 3,
            count: 12,
            sfx: Sfx.pop,
            shake: 1,
          );
        }
        if (timer > 120) sim.bossBeaten();
        return;
    }
    if (mode != StarMode.enter && (sim.x - x).abs() < half + 1 && (sim.y - y).abs() < 14) sim.hurt();
  }

  void _choose() {
    final list = second ? plan.second : plan.first;
    attack = only ?? list[_turn++ % list.length];
    _count = 0;
    _diveX = sim.x.clamp(36, 144);
    _gap = 30 + sim.rng.nextInt(121).toDouble();
  }

  /// Places shots come from: the living parts, or the core.
  Iterable<(double, double)> get _guns => second ? [(x, y + 14)] : targets;

  void _act() {
    switch (attack) {
      case StarAttack.aimed:
        if (timer % 24 == 1 && _count < 5) {
          final guns = _guns.toList();
          final (gx, gy) = guns[_count++ % guns.length];
          sim
            ..shoot(gx, gy, math.atan2(sim.y - gy, sim.x - gx), speed: 1.25, size: 6)
            ..cue(Sfx.pop);
        }
        if (timer > 170) _to(StarMode.open);
      case StarAttack.fan:
        if (timer == 1 || timer == 46 || (second && timer == 92)) {
          final odd = _count++ % 2;
          for (var i = -4; i <= 4; i++) {
            sim.shoot(x, y + 12, math.pi / 2 + (i + odd * 0.5) * 0.24);
          }
          sim.cue(Sfx.pop);
        }
        if (timer > (second ? 180 : 140)) _to(StarMode.open);
      case StarAttack.ring:
        if (timer % 44 == 1 && _count < (second ? 3 : 2)) sim.ring(x, y, 14, _count++ * 0.22);
        if (timer > 180) _to(StarMode.open);
      case StarAttack.beam:
        final beat = timer % (tellSteps + 26);
        beamOn = timer < 26 || (beat < 26 && _count < 3);
        if (timer == 1 || (beat == 0 && _count < 3)) sim.cue(Sfx.whoosh, shake: 3, haptic: Haptic.heavy);
        if (beat == 26) {
          _count++;
          beamX = _count < 3 ? sim.x : -1;
        }
        if (_count >= 3) {
          beamOn = false;
          beamX = -1;
          _to(StarMode.open);
        }
      case StarAttack.curtain:
        if (timer % 58 == 1 && _count < (second ? 4 : 3)) {
          _count++;
          for (var cx = 6.0; cx < kSkyW; cx += 14) {
            if ((cx - _gap).abs() > 23) sim.shoot(cx, y - 24, math.pi / 2, speed: 0.95);
          }
          _gap = (_gap + (sim.rng.nextInt(2) == 0 ? 38 : -38)).clamp(28, 152);
          sim.cue(Sfx.whoosh);
        }
        if (timer > (second ? 330 : 270)) _to(StarMode.open);
      case StarAttack.spiral:
        if (timer % 7 == 0 && timer < 170) {
          sim
            ..shoot(x, y, timer / 15, speed: 0.85)
            ..shoot(x, y, timer / 15 + math.pi, speed: 0.85);
          if (timer % 21 == 0) sim.cue(Sfx.tick);
        }
        if (timer > 280) _to(StarMode.open);
      case StarAttack.seekers:
        if (timer % 30 == 1 && _count < 4) {
          _count++;
          sim
            ..spawn(1, x + (_count.isEven ? 30 : -30), y, kind: FoeKind.seeker)
            ..cue(Sfx.chime2);
        }
        if (timer > 240) _to(StarMode.open);
      case StarAttack.dive:
        if (timer < 200 && _count == 0) {
          y += math.min(4.2, timer * 0.12);
          if (y > 262) {
            _count = 1;
            sim.cue(Sfx.bump, shake: 3, haptic: Haptic.heavy);
          }
        } else {
          y -= 2.6;
          if (y <= restY) _to(StarMode.open);
        }
      case StarAttack.mines:
        if (timer % 16 == 1 && _count < 5) {
          final px = 22.0 + _count * 34;
          _count++;
          sim
            ..spawn(1, px, y + 8, kind: FoeKind.mine)
            ..cue(Sfx.tick);
        }
        if (timer > 130) _to(StarMode.open);
    }
  }

  /// A shot of the ship; true when it stops here.
  bool struck(Shot s) {
    if (mode == StarMode.beaten || mode == StarMode.enter) return false;
    for (final p in parts) {
      if ((s.x - x - p.dx).abs() > 11 || (s.y - y - p.dy).abs() > 12) continue;
      if (s.weapon == Weapon.laser && !s.through.add(p)) continue;
      _hitPart(p, s.power);
      return s.weapon != Weapon.laser;
    }
    if ((s.x - x).abs() > half || (s.y - y).abs() > 14) return false;
    if (weak) {
      if (s.weapon == Weapon.laser && !s.through.add(this)) return false;
      _hitCore(s.power);
    } else if (sim.frame % 6 == 0) {
      sim.puff(s.x, s.y, 3, count: 2);
    }
    return true;
  }

  void bombed() {
    if (mode == StarMode.beaten || mode == StarMode.enter) return;
    for (final p in parts.toList()) {
      _hitPart(p, 20);
    }
    if (weak) _hitCore(30);
  }

  void _hitPart(StarPart p, double n) {
    p
      ..hp -= n
      ..flash = 5;
    if (p.hp > 0) return;
    parts.remove(p);
    sim
      ..score += 300 * sim.multiplier
      ..puff(x + p.dx, y + p.dy, 6, count: 30, sfx: Sfx.bump, shake: 3, freeze: 6)
      ..items.add(Item(Loot.bit, x + p.dx, y + p.dy));
    if (!second) return;
    // The second phase starts with a clear sky.
    sim.pellets.clear();
    sim.items.add(Item(Loot.capsule, x, y + 20));
    beamOn = false;
    beamX = -1;
    _turn = 0;
    _to(StarMode.wait);
  }

  void _hitCore(double n) {
    core = math.max(0, core - n);
    flash = 5;
    if (core > 0) return;
    sim
      ..score += 1000 * sim.multiplier
      ..pellets.clear()
      ..foes.clear()
      ..cue(Sfx.chime5, shake: 4, freeze: 12);
    _to(StarMode.beaten);
  }
}
