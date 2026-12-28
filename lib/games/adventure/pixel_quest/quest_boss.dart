import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_extras.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

enum QuestAttack {
  /// Runs through the whole arena and bumps into the wall.
  charge,

  /// Jumps at the hero; waves roll out from the landing.
  slam,

  /// Throws three things in high arcs.
  volley,

  /// Marks places on the ground, then things fall there.
  rain,

  /// Swoops down and up again.
  dive,

  /// A low ray along the ground: jump.
  lowRay,

  /// A high ray: stay down.
  highRay,

  /// Three waves in a row from one side.
  waves,

  /// Wind pushes while single things fall.
  gust,

  /// Bounces through the arena; run under it.
  bounce,

  /// Sinks into the ground and comes up under the hero.
  sink,

  /// Calls two of the world's walkers.
  call,

  // One more for every boss of the Master Quest.

  /// A charge that turns round at the wall and comes back.
  rebound,

  /// Waves from both walls at once, twice.
  pincer,

  /// Three hops after the hero; waves roll out from the last landing.
  march,

  /// Things fall all over the arena, one column after another, but for a gap.
  curtain,

  /// Two fans of feathers, the second into the gaps of the first.
  feathers,

  /// A low ray, and a high one right after it.
  cross,
}

class BossPlan {
  const BossPlan(this.first, this.second, {this.hp = 6, this.flies = false});

  /// Attacks before and after half of its strength is gone.
  final List<QuestAttack> first;
  final List<QuestAttack> second;
  final int hp;
  final bool flies;
}

const List<BossPlan> kBossPlans = [
  // Sir Bramblesnout, the boar.
  BossPlan(
    [QuestAttack.charge, QuestAttack.volley],
    [QuestAttack.charge, QuestAttack.slam, QuestAttack.volley, QuestAttack.charge],
  ),
  // Duchess Prisma, the crystal crab.
  BossPlan(
    [QuestAttack.waves, QuestAttack.rain],
    [QuestAttack.lowRay, QuestAttack.waves, QuestAttack.rain, QuestAttack.highRay],
  ),
  // Old Rollo, the scarab.
  BossPlan(
    [QuestAttack.bounce, QuestAttack.sink],
    [QuestAttack.sink, QuestAttack.bounce, QuestAttack.volley, QuestAttack.charge],
    hp: 7,
  ),
  // Grandpa Rime, the walrus.
  BossPlan(
    [QuestAttack.slam, QuestAttack.rain, QuestAttack.lowRay],
    [QuestAttack.slam, QuestAttack.waves, QuestAttack.lowRay, QuestAttack.rain],
    hp: 7,
  ),
  // Captain Gale, the condor.
  BossPlan(
    [QuestAttack.dive, QuestAttack.gust],
    [QuestAttack.gust, QuestAttack.dive, QuestAttack.volley, QuestAttack.dive],
    hp: 8,
    flies: true,
  ),
  // The Blot.
  BossPlan(
    [QuestAttack.sink, QuestAttack.highRay, QuestAttack.volley, QuestAttack.call],
    [QuestAttack.bounce, QuestAttack.lowRay, QuestAttack.sink, QuestAttack.rain, QuestAttack.slam],
    hp: 10,
  ),
];

enum BossMode { enter, wait, tell, act, open, hit, beaten }

class QuestBoss {
  QuestBoss(this.sim, this.world) : plan = sim.run.master ? masterPlan(world) : kBossPlans[world] {
    hp = sim.run.options['hp']?.toInt() ?? plan.hp;
    full = hp;
    x = left + 140;
    y = plan.flies ? hoverY : -30;
  }

  QuestBoss.copy(this.sim, QuestBoss o) : world = o.world, plan = o.plan {
    hp = o.hp;
    full = o.full;
    closed = o.closed;
    x = o.x;
    y = o.y;
    vx = o.vx;
    vy = o.vy;
    mode = o.mode;
    timer = o.timer;
    _turn = o._turn;
    attack = o.attack;
    only = o.only;
    wind = o.wind;
    marks.addAll(o.marks);
    _aim = o._aim;
    _start = o._start;
    _count = o._count;
    waves.addAll(o.waves);
  }

  static const List<String> names = [
    'Sir Bramblesnout', 'Duchess Prisma', 'Old Rollo', 'Grandpa Rime', 'Captain Gale', 'The Blot', //
  ];

  final QuestSim sim;
  final int world;
  final BossPlan plan;
  late int hp;

  /// Strength at the start; a challenge room may ask for less than the plan.
  late final int full;
  bool closed = false;

  /// Bottom centre.
  late double x;
  late double y;
  double vx = 0;
  double vy = 0;
  static const double halfWidth = 13;
  static const double tall = 24;
  BossMode mode = BossMode.enter;
  int timer = 0;
  int _turn = 0;
  QuestAttack attack = QuestAttack.charge;

  /// Test hook: uses only this attack.
  QuestAttack? only;

  /// Wind on the hero in pixels per second.
  double wind = 0;

  /// Marked columns of falling things.
  final List<double> marks = [];
  double _aim = 0;

  /// Where it walks before the next attack.
  double _start = 0;
  int _count = 0;

  /// Waves on the ground: place and direction.
  final List<(double, double)> waves = [];

  double get left => sim.arenaX + 12;
  double get right => sim.arenaX + QuestSim.arenaWidth;
  double get floor => QuestSim.floorY;
  double get hoverY => floor - 84;
  bool get second => hp * 2 <= full;
  bool get weak => mode == BossMode.open;
  bool get flash => mode == BossMode.hit && timer % 6 < 3;
  bool get angry => second;
  bool get _ray => attack == QuestAttack.lowRay || attack == QuestAttack.highRay || attack == QuestAttack.cross;

  /// The pause between the two rays of [QuestAttack.cross].
  bool get _between => attack == QuestAttack.cross && timer > 20 && timer <= 20 + tellSteps;
  bool get rayOn => mode == BossMode.act && _ray && !_between;
  bool get rayAhead => _ray && (mode == BossMode.tell || mode == BossMode.act && _between);
  bool get _lowNow =>
      attack == QuestAttack.lowRay || attack == QuestAttack.cross && (mode != BossMode.act || timer <= 20);
  bool get hidden => mode == BossMode.act && attack == QuestAttack.sink && timer < _sinkUp;
  double get rayTop => _lowNow ? floor - 9 : floor - 34;
  double get rayHeight => _lowNow ? 9 : 16;
  (String, double) get bar => (names[world], hp / full);

  double get _pace => second ? 0.8 : 1;
  int get tellSteps => (46 * _pace * (sim.run.master ? kMasterTell : 1)).round();
  int get _sinkUp => (70 * _pace).round();

  void _to(BossMode m) {
    mode = m;
    timer = 0;
  }

  void step() {
    timer++;
    wind = 0;
    _moveWaves();
    switch (mode) {
      case BossMode.enter:
        if (!plan.flies) {
          vy += 700 * kStep;
          y = math.min(floor, y + vy * kStep);
          if (y == floor && vy > 0) {
            vy = 0;
            sim.cue(Sfx.bump, shake: 3, haptic: Haptic.medium);
          }
        }
        if (timer > 70) _to(BossMode.wait);
      case BossMode.wait:
        if (timer == 1) _choose();
        final way = _start - x;
        x += way.clamp(-3.2, 3.2);
        if (timer > 24 * _pace && way.abs() < 1) _to(BossMode.tell);
      case BossMode.tell:
        if (timer == 1) sim.cue(Sfx.chime1);
        if (attack == QuestAttack.gust) x += (right - 24 - x) * 0.08;
        if (timer >= tellSteps) {
          _to(BossMode.act);
          _begin();
        }
      case BossMode.act:
        _act();
      case BossMode.open:
        if (plan.flies) y = math.min(floor, y + 2);
        if (timer > (second ? 88 : 112)) {
          _to(BossMode.wait);
          if (plan.flies) vy = -1;
        }
      case BossMode.hit:
        if (timer > 40) {
          _to(BossMode.wait);
        }
      case BossMode.beaten:
        if (timer % 9 == 0) {
          sim.puff(
            x + (timer * 7 % 26) - 13,
            y - (timer * 5 % 24),
            4 + timer ~/ 9 % 4,
            count: 10,
            sfx: Sfx.pop,
            shake: 1,
          );
        }
        if (timer > 110) sim.won = true;
        return;
    }
    if (plan.flies && mode != BossMode.open && mode != BossMode.act && mode != BossMode.hit) {
      y += (hoverY + math.sin(timer / 12) * 3 - y) * 0.08;
    }
    _meet();
  }

  void _choose() {
    final list = second ? plan.second : plan.first;
    attack = only ?? list[_turn++ % list.length];
    marks.clear();
    _start = x;
    switch (attack) {
      case QuestAttack.charge ||
          QuestAttack.rebound ||
          QuestAttack.waves ||
          QuestAttack.lowRay ||
          QuestAttack.highRay ||
          QuestAttack.cross ||
          QuestAttack.march ||
          QuestAttack.bounce:
        // Start from the side farther from the hero.
        _start = sim.body.cx < (left + right) / 2 ? right - 15 : left + 15;
      case QuestAttack.rain:
        final shift = (sim.body.cx - left) % 48;
        for (var i = -1; i < 4; i++) {
          final m = left + shift + i * 48;
          if (m > left + 4 && m < right - 4) marks.add(m);
        }
      case QuestAttack.curtain:
        // The gap is a short run away, towards the wider side.
        final to = sim.body.cx + (sim.body.cx < (left + right) / 2 ? 52 : -52);
        for (var m = left + 10; m < right - 4; m += 20) {
          if ((m - to).abs() > 22) marks.add(m);
        }
      case _:
        break;
    }
  }

  double get _dir => sim.body.cx < x ? -1 : 1;

  void _begin() {
    _count = 0;
    _aim = sim.body.cx;
    switch (attack) {
      case QuestAttack.charge || QuestAttack.rebound:
        vx = _dir * (second ? 165 : 140);
        sim.cue(Sfx.whoosh);
      case QuestAttack.slam:
        const flight = 0.75;
        vx = ((_aim - x) / flight).clamp(-190, 190);
        vy = -520 * flight;
        sim.cue(Sfx.whoosh);
      case QuestAttack.dive:
        _aim = _dir;
        sim.cue(Sfx.whoosh);
      case QuestAttack.bounce:
        vx = _dir * 62;
        vy = -330;
      case QuestAttack.sink:
        sim.puff(x, y, 2, count: 14, sfx: Sfx.whoosh);
      case QuestAttack.lowRay || QuestAttack.highRay || QuestAttack.cross:
        sim.cue(Sfx.whoosh, shake: 1, haptic: Haptic.medium);
      case _:
        break;
    }
  }

  void _slamDown({required bool both}) {
    sim.cue(Sfx.bump, shake: 3, haptic: Haptic.heavy);
    waves.add((x, both ? 1 : _dir));
    if (both) waves.add((x, -1));
  }

  void _drop(double at, {double speed = 40}) => sim.shots.add(Shot(at, floor - 170, 0, speed, gravity: 240, size: 8));

  void _act() {
    switch (attack) {
      case QuestAttack.charge:
        x += vx * kStep;
        if (x < left + 14 || x > right - 14) {
          x = x.clamp(left + 14, right - 14);
          sim.cue(Sfx.bump, shake: 3, haptic: Haptic.heavy);
          _to(BossMode.open);
        }
      case QuestAttack.slam:
        vy += 1040 * kStep;
        x = (x + vx * kStep).clamp(left + 14, right - 14);
        y += vy * kStep;
        if (y >= floor) {
          y = floor;
          _slamDown(both: true);
          _to(BossMode.open);
        }
      case QuestAttack.volley:
        if (timer % 30 == 1 && _count < (second ? 4 : 3)) {
          _count++;
          const flight = 1.15;
          final to = sim.body.cx + (_count - 2) * 14;
          sim.shots.add(
            Shot(x, y - 20, ((to - x) / flight).clamp(-150, 150), -190, gravity: 330 + (floor - y) * 0.4, size: 8),
          );
          sim.cue(Sfx.pop);
        }
        if (timer > 175) _to(BossMode.open);
      case QuestAttack.rain:
        if (timer == 1) marks.forEach(_drop);
        if (timer == 78) {
          // The second round falls into the gaps of the first.
          final next = [
            for (final m in marks)
              if (m + 24 < right - 4) m + 24,
          ];
          marks
            ..clear()
            ..addAll(next);
        }
        if (timer == 78 + tellSteps) marks.forEach(_drop);
        if (timer > 150 + tellSteps) {
          marks.clear();
          _to(BossMode.open);
        }
      case QuestAttack.dive:
        const steps = 74;
        final t = timer / steps;
        final from = _aim < 0 ? right - 16 : left + 16;
        final to = _aim < 0 ? left + 16 : right - 16;
        x += (from + (to - from) * t - x) * 0.35;
        y = hoverY + math.sin(t * math.pi) * (floor - hoverY - 3);
        if (timer >= steps) _to(BossMode.open);
      case QuestAttack.lowRay || QuestAttack.highRay:
        if (timer > (attack == QuestAttack.lowRay ? 20 : 46)) _to(BossMode.open);
      case QuestAttack.waves:
        if (timer % 52 == 8) {
          _count++;
          _slamDown(both: false);
        }
        if (_count >= 3 && timer > 52 * 3 + 20) _to(BossMode.open);
      case QuestAttack.gust:
        wind = -46;
        if (timer % 44 == 10) _drop(sim.body.cx - 14, speed: 60);
        if (timer > 200) {
          sim.shots.removeWhere((s) => !s.friendly);
          _to(BossMode.open);
        }
      case QuestAttack.bounce:
        vy += 620 * kStep;
        x += vx * kStep;
        y += vy * kStep;
        if (y >= floor) {
          y = floor;
          vy = -330;
          _count++;
          sim.cue(Sfx.bump, shake: 1);
        }
        if (x < left + 14 || x > right - 14) {
          x = x.clamp(left + 14, right - 14);
          y = floor;
          _to(BossMode.open);
        }
      case QuestAttack.sink:
        if (timer < _sinkUp - 30) {
          // Follows below the ground, then stops: that is the warning.
          x += (sim.body.cx - x).clamp(-1.4, 1.4);
          x = x.clamp(left + 14, right - 14);
          if (timer % 8 == 0) sim.puff(x, floor - 2, 14, count: 3);
        }
        if (timer == _sinkUp) {
          sim.puff(x, floor, 14, count: 18, sfx: Sfx.bump, shake: 3);
          vy = -210;
        }
        if (timer >= _sinkUp) {
          vy += 700 * kStep;
          y += vy * kStep;
          if (y >= floor && vy > 0) {
            y = floor;
            _to(BossMode.open);
          }
        }
      case QuestAttack.call:
        if (timer == 1) {
          for (final s in const [-1, 1]) {
            sim.foes.add(sim.calledFoe(((left + right) / 2 + s * 40).clamp(left + 10, right - 20)));
          }
          sim.cue(Sfx.chime3);
        }
        if (timer > 40) _to(BossMode.open);
      case QuestAttack.rebound:
        if (_count > 0 && _count < 28) {
          // Shakes its head, then comes back.
          if (++_count == 28) {
            vx = -vx;
            sim.cue(Sfx.whoosh);
          }
          return;
        }
        x += vx * kStep;
        if (x < left + 14 || x > right - 14) {
          x = x.clamp(left + 14, right - 14);
          sim.cue(Sfx.bump, shake: 3, haptic: Haptic.heavy);
          if (_count == 0) {
            _count = 1;
          } else {
            _to(BossMode.open);
          }
        }
      case QuestAttack.pincer:
        if (timer == 1 || timer == 96) {
          waves.addAll([(left + 2, 1), (right - 2, -1)]);
          sim.cue(Sfx.bump, shake: 2, haptic: Haptic.medium);
        }
        if (timer > 200) _to(BossMode.open);
      case QuestAttack.march:
        if (timer == 1 || y >= floor && vy > 0) {
          if (timer > 1) {
            y = floor;
            _count++;
            sim.cue(Sfx.bump, shake: 2);
          }
          if (_count >= 3) {
            _slamDown(both: true);
            _to(BossMode.open);
            return;
          }
          vx = _dir * 58;
          vy = -300;
        }
        vy += 620 * kStep;
        x = (x + vx * kStep).clamp(left + 14, right - 14);
        y = math.min(floor, y + vy * kStep);
      case QuestAttack.curtain:
        if (timer % 7 == 1 && _count < marks.length) _drop(marks[_count++]);
        if (_count >= marks.length && timer > marks.length * 7 + 64) {
          marks.clear();
          _to(BossMode.open);
        }
      case QuestAttack.feathers:
        if (timer == 1 || timer == 58) {
          _aim = timer == 1 ? 0 : 23;
          for (var i = -3; i <= 3; i++) {
            sim.shots.add(Shot(x, y - 6, i * 46 + _aim, 88, gravity: 20));
          }
          sim.cue(Sfx.whoosh);
        }
        if (timer > 130) _to(BossMode.open);
      case QuestAttack.cross:
        if (timer == 21) sim.cue(Sfx.chime1);
        if (timer == 21 + tellSteps) sim.cue(Sfx.whoosh, shake: 1, haptic: Haptic.medium);
        if (timer > 60 + tellSteps) _to(BossMode.open);
    }
  }

  void _moveWaves() {
    for (var i = 0; i < waves.length; i++) {
      final (wx, d) = waves[i];
      waves[i] = (wx + d * (second ? 104 : 92) * kStep, d);
    }
    waves.removeWhere((w) => w.$1 < left - 4 || w.$1 > right + 4);
    for (final (wx, _) in waves) {
      if (sim.body.touches(wx - 4, floor - 9, 8, 9)) sim.hurt();
    }
  }

  void _meet() {
    if (hidden || mode == BossMode.hit || mode == BossMode.enter) return;
    if (rayOn && sim.body.touches(left, rayTop, right - left, rayHeight)) sim.hurt();
    final b = sim.body;
    if (!b.touches(x - halfWidth + 2, y - tall, halfWidth * 2 - 4, tall)) return;
    if (weak && b.vy > 20 && b.bottom - (y - tall) < 13) {
      _strike();
      b.vy = -250;
    } else if (mode == BossMode.act) {
      sim.hurt();
    } else {
      // Between attacks it only shoves.
      sim.hero.collider.moveX(b, b.cx < x ? -1.6 : 1.6);
    }
  }

  /// A spark flies into the boss. True when it is used up.
  bool spark(double sx, double sy) {
    if (hidden || mode == BossMode.beaten || (sx - x).abs() > halfWidth || sy < y - tall || sy > y) return false;
    if (weak) {
      _strike();
    } else {
      sim.puff(sx, sy, 3, count: 3, sfx: Sfx.tick);
    }
    return true;
  }

  void _strike() {
    hp = math.max(0, hp - 1);
    marks.clear();
    waves.clear();
    sim.puff(x, y - tall, 7, count: 14, sfx: Sfx.chime5, shake: 3, freeze: 8);
    if (hp == 0) {
      sim.shots.clear();
      for (final f in sim.foes) {
        f.gone = true;
      }
      _to(BossMode.beaten);
    } else {
      _to(BossMode.hit);
    }
  }
}
