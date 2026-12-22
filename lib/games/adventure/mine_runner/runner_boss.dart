import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

enum RunnerAttack {
  /// Low rocks, one after another: jump.
  roll,

  /// Beams at head height: slide.
  beam,

  /// Low and high in turns.
  mix,

  /// The ground breaks away.
  pit,

  /// A tall pillar: a long jump.
  pillar,

  /// A rock that bounces: under it or over it.
  bounce,

  /// The arm sweeps the ground, then the ceiling.
  sweep,

  /// A swarm at head height that takes its time.
  swarm,
}

class RunnerPlan {
  const RunnerPlan(this.first, this.second, {required this.hp});

  final List<RunnerAttack> first;
  final List<RunnerAttack> second;
  final int hp;
}

const List<RunnerPlan> kRunnerPlans = [
  RunnerPlan([RunnerAttack.roll, RunnerAttack.beam], [RunnerAttack.mix, RunnerAttack.pit, RunnerAttack.roll], hp: 8),
  RunnerPlan(
    [RunnerAttack.swarm, RunnerAttack.roll],
    [RunnerAttack.bounce, RunnerAttack.swarm, RunnerAttack.mix],
    hp: 9,
  ),
  RunnerPlan(
    [RunnerAttack.pillar, RunnerAttack.beam],
    [RunnerAttack.sweep, RunnerAttack.pillar, RunnerAttack.pit],
    hp: 10,
  ),
  RunnerPlan([RunnerAttack.pit, RunnerAttack.bounce], [RunnerAttack.mix, RunnerAttack.sweep, RunnerAttack.pit], hp: 11),
  RunnerPlan(
    [RunnerAttack.sweep, RunnerAttack.swarm],
    [RunnerAttack.pit, RunnerAttack.bounce, RunnerAttack.pillar],
    hp: 12,
  ),
  RunnerPlan(
    [RunnerAttack.mix, RunnerAttack.pillar, RunnerAttack.pit],
    [RunnerAttack.bounce, RunnerAttack.sweep, RunnerAttack.mix, RunnerAttack.swarm, RunnerAttack.pit],
    hp: 14,
  ),
];

enum RunnerMode { enter, wait, tell, act, open, beaten }

/// Something that comes towards the runner. Places are relative to the screen.
class Hazard {
  Hazard(this.look, this.x, this.top, this.bottom, this.vx, {this.wide = 6, this.wave = 0});

  /// 0 rock, 1 beam, 2 pillar, 3 flyer, 4 arm.
  final int look;
  double x;

  /// Heights above the ground.
  final double top;
  final double bottom;
  final double vx;
  final double wide;

  /// Height of its bounces.
  final double wave;
  int age = 0;

  double get up => upIn(0);

  /// Height it bounces to, some steps from now.
  double upIn(int steps) => wave == 0 ? 0 : math.sin((age + steps) / 60 * 3.0 * math.pi / 1.55).abs() * wave;
}

/// A glowing ore: catch it and it flies at the boss.
class Spark {
  Spark(this.x, this.up);

  double x;
  double up;
  bool thrown = false;
}

class RunnerBoss {
  RunnerBoss(this.sim, this.world) : plan = kRunnerPlans[world], hp = kRunnerPlans[world].hp;

  static const List<String> names = [
    'Drillbert', 'Mother Mold', 'Old Prism', 'Big Cinder', 'Gulp', 'The Mountain', //
  ];

  final RunnerSim sim;
  final int world;
  final RunnerPlan plan;
  int hp;

  /// Middle of the boss on screen, and its height above the ground.
  double x = 230;
  double up = 0;
  RunnerMode mode = RunnerMode.enter;
  int timer = 0;
  int flash = 0;
  int _turn = 0;
  int _count = 0;
  RunnerAttack attack = RunnerAttack.roll;

  /// Test hook: uses only this attack.
  RunnerAttack? only;
  final List<Hazard> hazards = [];
  final List<Spark> sparks = [];

  bool get second => hp * 2 <= plan.hp;
  bool get weak => mode == RunnerMode.open;
  int get tellSteps => second ? 34 : 42;
  double get pace => 104 + world * 4 + (second ? 10 : 0);

  /// Test hook: straight to the attack.
  void now(RunnerAttack a) {
    attack = a;
    _count = 0;
    x = 150;
    _to(RunnerMode.tell);
  }

  (String, double) get bar => (names[world], hp / plan.hp);

  void _to(RunnerMode m) {
    mode = m;
    timer = 0;
  }

  void step() {
    timer++;
    if (flash > 0) flash--;
    _moveHazards();
    _moveSparks();
    final rest = mode == RunnerMode.open ? 128.0 : 150.0;
    x += ((mode == RunnerMode.enter && timer < 20 ? 230 : rest) - x) * 0.06;
    switch (mode) {
      case RunnerMode.enter:
        if (timer > 80) _to(RunnerMode.wait);
      case RunnerMode.wait:
        if (timer == 1) {
          final list = second ? plan.second : plan.first;
          attack = only ?? list[_turn++ % list.length];
          _count = 0;
        }
        if (timer > (second ? 14 : 24)) _to(RunnerMode.tell);
      case RunnerMode.tell:
        if (timer == 1) sim.cue(Sfx.chime1);
        if (timer >= tellSteps) _to(RunnerMode.act);
      case RunnerMode.act:
        _act();
      case RunnerMode.open:
        if (timer == 1) {
          // Three ores: on the ground, in the air, on the ground.
          for (var i = 0; i < 3; i++) {
            sparks.add(Spark(150.0 + i * 62, i.isOdd ? 40 : 8));
          }
          sim.cue(Sfx.chime4);
        }
        if (timer > 40 && sparks.isEmpty) _to(RunnerMode.wait);
      case RunnerMode.beaten:
        if (timer % 7 == 0) {
          sim.puff(
            sim.camera + x + timer * 11 % 60 - 30,
            kFloorY - 8 - timer * 7 % 60,
            5 + timer ~/ 7 % 3,
            count: 10,
            sfx: Sfx.pop,
            shake: 1,
          );
        }
        if (timer > 120) sim.bossBeaten();
    }
  }

  void _throw(int look, double top, double bottom, {double wide = 6, double wave = 0, double fast = 1}) =>
      hazards.add(Hazard(look, x - 18, top, bottom, -pace * fast, wide: wide, wave: wave));
  void _low() => _throw(0, 12, 0);
  void _high() => _throw(1, 64, 12, wide: 9);

  void _act() {
    final n = second ? 4 : 3;
    var done = false;
    switch (attack) {
      case RunnerAttack.roll:
        if (timer % 52 == 1 && _count < n) {
          _count++;
          _low();
          sim.cue(Sfx.bump, shake: 1);
        }
        done = _count >= n;
      case RunnerAttack.beam:
        if (timer % 54 == 1 && _count < n) {
          _count++;
          _high();
          sim.cue(Sfx.whoosh);
        }
        done = _count >= n;
      case RunnerAttack.mix:
        if (timer % 58 == 1 && _count < n) {
          (_count++).isEven ? _low() : _high();
          sim.cue(Sfx.bump);
        }
        done = _count >= n;
      case RunnerAttack.pit:
        if (timer % 66 == 1 && _count < n - 1) {
          _count++;
          final c = ((sim.camera + 186) / kMine).floor();
          for (var i = 0; i < 3; i++) {
            while (sim.map.length <= c + i + 4) {
              sim.map.flat(4);
            }
            sim.map.columns[c + i][kFloor] = '.';
            sim.map.columns[c + i][kFloor + 1] = '.';
          }
          sim.cue(Sfx.bump, shake: 3, haptic: Haptic.medium);
        }
        done = _count >= n - 1 && timer > (n - 2) * 66 + 110;
      case RunnerAttack.pillar:
        if (timer % 66 == 1 && _count < n - 1) {
          _count++;
          _throw(2, 26, 0, wide: 5);
          sim.cue(Sfx.bump, shake: 2);
        }
        done = _count >= n - 1;
      case RunnerAttack.bounce:
        if (timer % 74 == 1 && _count < n - 1) {
          _count++;
          _throw(0, 12, 0, wave: 34);
          sim.cue(Sfx.pop);
        }
        done = _count >= n - 1;
      case RunnerAttack.sweep:
        if (timer % 62 == 1 && _count < (second ? 4 : 2)) {
          (_count++).isEven ? _throw(4, 10, 0, wide: 11) : _throw(4, 60, 13, wide: 11);
          sim.cue(Sfx.whoosh, shake: 1);
        }
        done = _count >= (second ? 4 : 2);
      case RunnerAttack.swarm:
        if (timer % 13 == 1 && _count < n) {
          _count++;
          _throw(3, 24, 13, wide: 5);
          sim.cue(Sfx.tick);
        }
        done = _count >= n;
    }
    if (done && hazards.isEmpty) _to(RunnerMode.open);
  }

  void _moveHazards() {
    final h = sim.hero;
    for (final z in hazards.toList()) {
      z
        ..age += 1
        ..x += z.vx * kStep;
      if ((z.x - RunnerSim.heroScreen).abs() > z.wide + 3) continue;
      final feet = kFloorY - h.y;
      if (feet < z.top + z.up - 2 && feet + h.height > z.bottom + z.up + 2) sim.hurt();
    }
    hazards.removeWhere((z) => z.x < -20);
  }

  void _moveSparks() {
    final h = sim.hero;
    for (final s in sparks.toList()) {
      if (s.thrown) {
        s
          ..x += 5
          ..up += (30 - s.up) * 0.12;
        if (s.x > x - 8) {
          s.x = -99;
          _damage();
        }
        continue;
      }
      s.x -= 84 * kStep;
      final feet = kFloorY - h.y;
      if ((s.x - RunnerSim.heroScreen).abs() < 11 && feet < s.up + 9 && feet + h.height > s.up - 9) {
        s.thrown = true;
        sim.cue(Sfx.chime5);
      }
    }
    sparks.removeWhere((s) => s.x < -10);
  }

  void _damage() {
    if (mode == RunnerMode.beaten) return;
    hp--;
    flash = 14;
    sim
      ..score += 60
      ..puff(sim.camera + x, kFloorY - 34, 7, count: 14, sfx: Sfx.bump, shake: 2, freeze: 5);
    if (hp > 0) return;
    hazards.clear();
    sparks.clear();
    sim.cue(Sfx.chime5, shake: 4, freeze: 12);
    _to(RunnerMode.beaten);
  }
}
