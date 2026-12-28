import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_extras.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/tile_world.dart';

enum BladeAttack {
  /// Eight shots in a ring, twice in phase two.
  ring,

  /// Three aimed shots after another.
  aimed,

  /// Places light up, then roots or stones hit there.
  marks,

  /// Rushes across the room until it meets a wall.
  rush,

  /// Growing circle on the ground: dash through it.
  quake,

  /// A whole row and column light up, then burn.
  cross,

  /// A turning arm of shots.
  spiral,

  /// Dives into the ground and comes up under the hero.
  dig,

  /// Slow lights that follow for a while.
  wisps,

  // --- only in the Master Quest ---

  /// A row of shots comes down the room, with one gap.
  hedge,

  /// Hops onto the hero's place, three times or four.
  slam,

  /// Pulls the hero closer, then splashes.
  tide,

  /// Shelves light up, every other one, and burn in turn.
  shelves,

  /// Wind pushes to one side and brings feathers along.
  gust,

  /// A ring of shots that stops, and comes back.
  echo,
}

class BladePlan {
  const BladePlan(this.first, this.second, this.weakTo, {this.hp = 14});

  final List<BladeAttack> first;
  final List<BladeAttack> second;

  /// This tool opens the boss early, when it hits during a warning.
  final Tool weakTo;
  final int hp;
}

const List<BladePlan> kBladePlans = [
  BladePlan(
    [BladeAttack.ring, BladeAttack.marks],
    [BladeAttack.marks, BladeAttack.aimed, BladeAttack.ring],
    Tool.boomerang,
    hp: 12,
  ),
  BladePlan(
    [BladeAttack.rush, BladeAttack.quake],
    [BladeAttack.quake, BladeAttack.rush, BladeAttack.marks, BladeAttack.rush],
    Tool.bombs,
  ),
  BladePlan(
    [BladeAttack.dig, BladeAttack.aimed],
    [BladeAttack.dig, BladeAttack.spiral, BladeAttack.dig, BladeAttack.quake],
    Tool.grapple,
    hp: 15,
  ),
  BladePlan(
    [BladeAttack.wisps, BladeAttack.cross],
    [BladeAttack.cross, BladeAttack.wisps, BladeAttack.ring],
    Tool.lantern,
    hp: 16,
  ),
  BladePlan(
    [BladeAttack.rush, BladeAttack.spiral],
    [BladeAttack.rush, BladeAttack.cross, BladeAttack.spiral, BladeAttack.aimed],
    Tool.boots,
    hp: 17,
  ),
  BladePlan(
    [BladeAttack.cross, BladeAttack.dig, BladeAttack.ring],
    [BladeAttack.quake, BladeAttack.wisps, BladeAttack.rush, BladeAttack.spiral, BladeAttack.marks],
    Tool.rod,
    hp: 20,
  ),
];

enum BladeMode { enter, wait, tell, act, open, beaten }

class BladeBoss {
  BladeBoss(this.sim, this.world) : plan = sim.run.master ? masterPlan(world) : kBladePlans[world] {
    hp = plan.hp;
  }

  static const List<String> names = [
    'Mother Thornroot', 'Gatekeeper Grumm', 'The Tidecoil', 'Madame Gloom', 'Sir Weathervane', 'The Hollow King', //
  ];

  final BladeSim sim;
  final int world;
  final BladePlan plan;
  late int hp;
  double x = 90;
  double y = 52;
  BladeMode mode = BladeMode.enter;
  int timer = 0;
  int _turn = 0;
  BladeAttack attack = BladeAttack.ring;
  int flash = 0;

  /// Test hook: uses only this attack.
  BladeAttack? only;

  /// Places that are about to be hit.
  final List<(double, double)> marks = [];
  int marksHot = 0;

  /// Rows and columns of the cross, as centre.
  (double, double)? cross;
  double quakeR = -1;
  double _vx = 0;
  double _vy = 0;
  int _count = 0;

  /// Direction of the wind, 1 to the right, -1 to the left, 0 for none.
  int wind = 0;

  /// Which half of the shelves is next.
  int shelf = 0;
  final List<Bolt> _echoes = [];
  double _goalX = 90;
  double _goalY = 52;

  /// Where it goes before its next attack.
  (double, double) get goal => (_goalX, _goalY);

  static const double half = 13;
  bool get second => hp * 2 <= plan.hp;
  bool get weak => mode == BladeMode.open;
  bool get hidden => mode == BladeMode.act && attack == BladeAttack.dig && timer < _digUp;
  double get _pace => second ? 0.8 : 1;
  int get tellSteps => (44 * _pace * (sim.run.master ? kMasterTell : 1)).round();
  int get _digUp => (74 * _pace).round();

  /// In the air: harmless until it lands.
  bool get aloft => mode == BladeMode.act && attack == BladeAttack.slam && _hop > 0 && _hop < slamFall;
  int get _hop => timer % slamBeat;
  static const int slamBeat = 56;
  static const int slamFall = 36;
  static const double slamSize = 34;
  static const double splash = 38;
  static const double shelfHeight = 22;
  static const int shelfWarn = 44;
  static const int shelfBeat = 62;
  bool get shelfHot => mode == BladeMode.act && attack == BladeAttack.shelves && timer % shelfBeat >= shelfWarn;
  bool onShelf(double py) => (((py - kBladeTile) / shelfHeight).floor() + shelf).isEven;
  int get openSteps => second ? 96 : 120;
  (String, double) get bar => (names[world], hp / plan.hp);

  void _to(BladeMode m) {
    mode = m;
    timer = 0;
  }

  void step() {
    timer++;
    if (flash > 0) flash--;
    if (marksHot > 0) marksHot--;
    if (quakeR >= 0) {
      quakeR += (second ? 96 : 84) * kStep;
      final dx = sim.body.cx - x;
      final dy = sim.body.cy - y;
      if ((math.sqrt(dx * dx + dy * dy) - quakeR).abs() < 4) _touchHero();
      if (quakeR > 170) quakeR = -1;
    }
    switch (mode) {
      case BladeMode.enter:
        if (timer > 60) _to(BladeMode.wait);
      case BladeMode.wait:
        if (timer == 1) _choose();
        x += (_goalX - x).clamp(-1.6, 1.6);
        y += (_goalY - y).clamp(-1.6, 1.6);
        if (timer > 26 * _pace && (_goalX - x).abs() + (_goalY - y).abs() < 1) {
          _to(BladeMode.tell);
          _aim();
        }
      case BladeMode.tell:
        if (timer == 1) sim.cue(Sfx.chime1);
        if (timer >= tellSteps) {
          _to(BladeMode.act);
          _count = 0;
          _begin();
        }
      case BladeMode.act:
        _act();
      case BladeMode.open:
        marks.clear();
        cross = null;
        wind = 0;
        if (timer > openSteps) _to(BladeMode.wait);
      case BladeMode.beaten:
        if (timer % 8 == 0) {
          sim.puff(
            x + (timer * 7 % 26) - 13,
            y + (timer * 5 % 24) - 12,
            4 + timer ~/ 8 % 4,
            count: 10,
            sfx: Sfx.pop,
            shake: 1,
          );
        }
        if (timer > 100) sim.bossBeaten();
        return;
    }
    if (hidden || aloft || mode == BladeMode.enter) return;
    if (!sim.body.touches(x - half + 3, y - half + 3, half * 2 - 6, half * 2 - 6)) return;
    if (mode == BladeMode.act && attack != BladeAttack.quake && attack != BladeAttack.shelves) {
      _touchHero();
    } else {
      // Shoves the hero out without harm.
      final dx = sim.body.cx - x;
      sim.body.x = (sim.body.x + (dx < 0 ? -1.5 : 1.5)).clamp(13, 159);
    }
  }

  void _touchHero() {
    if (sim.dash == 0 && sim.leap == 0) sim.hurt(fromX: x, fromY: y);
  }

  void _choose() {
    final list = second ? plan.second : plan.first;
    attack = only ?? list[_turn++ % list.length];
    final left = sim.body.cx < 90;
    final (double gx, double gy) = switch (attack) {
      BladeAttack.rush => (left ? 144.0 : 36.0, sim.body.cy.clamp(34.0, 122.0)),
      BladeAttack.quake || BladeAttack.spiral || BladeAttack.tide || BladeAttack.echo => (90.0, 72.0),
      BladeAttack.cross ||
      BladeAttack.marks ||
      BladeAttack.hedge ||
      BladeAttack.shelves ||
      BladeAttack.gust => (90.0, 40.0),
      _ => (left ? 120.0 : 60.0, 48.0),
    };
    _goalX = gx;
    _goalY = gy;
  }

  void _aim() {
    switch (attack) {
      case BladeAttack.marks:
        _mark();
      case BladeAttack.cross:
        cross = (sim.body.cx, sim.body.cy);
      case BladeAttack.rush:
        final dx = sim.body.cx - x;
        final dy = sim.body.cy - y;
        final d = math.max(1, math.sqrt(dx * dx + dy * dy));
        _vx = dx / d;
        _vy = dy / d;
      case _:
        break;
    }
  }

  void _mark() {
    marks
      ..clear()
      ..add((sim.body.cx, sim.body.cy));
    for (var i = 0; i < (second ? 5 : 4); i++) {
      marks.add((26.0 + sim.rng.nextInt(128), 26.0 + sim.rng.nextInt(104)));
    }
  }

  void _shoot(double a, double speed) => sim.bolts.add(Bolt(x, y, math.cos(a) * speed, math.sin(a) * speed, size: 7));

  void _begin() {
    switch (attack) {
      case BladeAttack.quake:
        quakeR = 10;
        sim.cue(Sfx.bump, shake: 3, haptic: Haptic.heavy);
      case BladeAttack.dig:
        sim.puff(x, y, 14, count: 16, sfx: Sfx.whoosh);
      case BladeAttack.rush:
        sim.cue(Sfx.whoosh);
      case BladeAttack.gust:
        wind = sim.body.cx < 90 ? 1 : -1;
        sim.cue(Sfx.whoosh);
      case BladeAttack.shelves:
        // Starts with the shelf the hero is not on.
        shelf = 0;
        if (onShelf(sim.body.cy)) shelf = 1;
      case BladeAttack.echo:
        _echoes.clear();
      case _:
        break;
    }
  }

  void _act() {
    final hero = sim.body;
    switch (attack) {
      case BladeAttack.ring:
        if (timer == 1 || (second && timer == 40)) {
          for (var i = 0; i < 8; i++) {
            _shoot(i * math.pi / 4 + (timer == 1 ? 0 : math.pi / 8), 58);
          }
          sim.cue(Sfx.pop);
        }
        if (timer > 90) _to(BladeMode.open);
      case BladeAttack.aimed:
        if (timer % 26 == 1 && _count < (second ? 4 : 3)) {
          _count++;
          _shoot(math.atan2(hero.cy - y, hero.cx - x), 84);
          sim.cue(Sfx.pop);
        }
        if (timer > 130) _to(BladeMode.open);
      case BladeAttack.marks:
        final beat = timer % 60;
        if (beat == 1 && timer < 120) {
          marksHot = 16;
          sim.cue(Sfx.bump, shake: 2);
        }
        if (marksHot > 0) {
          for (final (mx, my) in marks) {
            if (hero.touches(mx - 7, my - 7, 14, 14)) _touchHero();
          }
        }
        if (beat == 18 && timer < 60) _mark();
        if (timer > 100) _to(BladeMode.open);
      case BladeAttack.rush:
        x += _vx * (second ? 170 : 145) * kStep;
        y += _vy * (second ? 170 : 145) * kStep;
        if (x < 27 || x > 153 || y < 27 || y > 129) {
          x = x.clamp(27, 153);
          y = y.clamp(27, 129);
          sim.cue(Sfx.bump, shake: 3, haptic: Haptic.heavy);
          _to(BladeMode.open);
        }
      case BladeAttack.quake:
        if (second && timer == 62) {
          quakeR = 10;
          sim.cue(Sfx.bump, shake: 3);
        }
        if (timer > (second ? 150 : 100)) _to(BladeMode.open);
      case BladeAttack.cross:
        final (cx, cy) = cross!;
        if (timer == 1) sim.cue(Sfx.whoosh, shake: 2);
        if (timer < 26 && ((hero.cx - cx).abs() < 9 || (hero.cy - cy).abs() < 9)) _touchHero();
        if (timer == 26 && second && _count == 0) {
          _count = 1;
          cross = (hero.cx, hero.cy);
        } else if (timer == 26 + tellSteps && _count == 1) {
          _count = 2;
          timer = 1;
        }
        if (timer > (_count == 1 ? 90 : 40)) {
          cross = null;
          _to(BladeMode.open);
        }
      case BladeAttack.spiral:
        if (timer % 9 == 0 && timer < 130) {
          for (final o in second ? const [0.0, math.pi] : const [0.0]) {
            _shoot(timer / 13 + o, 54);
          }
          if (timer % 18 == 0) sim.cue(Sfx.tick);
        }
        if (timer > 175) _to(BladeMode.open);
      case BladeAttack.dig:
        if (timer < _digUp - 28) {
          x += (hero.cx - x).clamp(-1.25, 1.25);
          y += (hero.cy - y).clamp(-1.25, 1.25);
          x = x.clamp(27, 153);
          y = y.clamp(27, 129);
          if (timer % 7 == 0) sim.puff(x, y, 14, count: 3);
        }
        if (timer == _digUp) sim.puff(x, y, 14, count: 20, sfx: Sfx.bump, shake: 3);
        if (timer > _digUp + 16) _to(BladeMode.open);
      case BladeAttack.wisps:
        if (timer % 40 == 1 && _count < 3) {
          _count++;
          _shoot(math.atan2(hero.cy - y, hero.cx - x) + (_count - 2) * 0.9, 40);
          sim.cue(Sfx.chime2);
        }
        // They turn towards the hero, slower than one can walk.
        for (final b in sim.bolts) {
          if (b.friendly || b.life < 90) continue;
          final a = math.atan2(hero.cy - b.y, hero.cx - b.x);
          b
            ..vx += (math.cos(a) * 44 - b.vx) * 0.03
            ..vy += (math.sin(a) * 44 - b.vy) * 0.03;
        }
        if (timer > 170) {
          sim.bolts.removeWhere((b) => !b.friendly);
          _to(BladeMode.open);
        }
      case BladeAttack.hedge:
        if (timer == 1 || (second && timer == 66)) {
          // The gap is never far, and never where the hero stands.
          final at = (hero.cx / kBladeTile).floor().clamp(2, 12);
          final side = at < 5 || (at < 10 && sim.rng.nextInt(2) == 0) ? 1 : -1;
          final gap = at + side * (3 + sim.rng.nextInt(2));
          for (var i = 1; i < 14; i++) {
            if ((i - gap).abs() < 2) continue;
            sim.bolts.add(Bolt((i + 0.5) * kBladeTile, 17, 0, 62, size: 7));
          }
          sim.cue(Sfx.pop);
        }
        if (timer > (second ? 195 : 130)) _to(BladeMode.open);
      case BladeAttack.slam:
        if (_hop == 1) {
          _goalX = hero.cx.clamp(27, 153);
          _goalY = hero.cy.clamp(27, 129);
          marks
            ..clear()
            ..add((_goalX, _goalY));
          sim.cue(Sfx.whoosh);
        }
        if (aloft) {
          final left = slamFall - _hop;
          x += (_goalX - x) / left;
          y += (_goalY - y) / left;
        }
        if (_hop == slamFall) {
          marksHot = 8;
          sim.cue(Sfx.bump, shake: 3, haptic: Haptic.heavy);
          if (hero.touches(x - slamSize / 2, y - slamSize / 2, slamSize, slamSize)) _touchHero();
        }
        if (_hop == slamFall + 8) marks.clear();
        if (_hop == slamBeat - 1 && ++_count >= (second ? 4 : 3)) _to(BladeMode.open);
      case BladeAttack.tide:
        final dx = x - hero.cx;
        final dy = y - hero.cy;
        final d = math.max(1, math.sqrt(dx * dx + dy * dy));
        if (timer < 110) {
          final pull = (second ? 38 : 30) * kStep;
          sim.drift(dx / d * pull, dy / d * pull);
          if (timer % 20 == 1) sim.cue(Sfx.tick);
        }
        if (timer == 110) {
          sim.puff(x, y, 11, count: 30, sfx: Sfx.bump, shake: 3);
          if (d < splash) _touchHero();
        }
        if (timer > 124) _to(BladeMode.open);
      case BladeAttack.shelves:
        final beat = timer % shelfBeat;
        if (beat == shelfWarn) sim.cue(Sfx.bump, shake: 1);
        if (shelfHot && onShelf(hero.cy)) _touchHero();
        if (beat == shelfBeat - 1) {
          shelf++;
          if (++_count >= (second ? 5 : 3)) _to(BladeMode.open);
        }
      case BladeAttack.gust:
        if (timer < 170) sim.drift(wind * (second ? 34 : 26) * kStep, 0);
        if (timer % (second ? 26 : 34) == 1 && timer < 150) {
          sim.bolts.add(Bolt(wind > 0 ? 17 : 163, hero.cy, wind * 96.0, 0, size: 7));
          sim.cue(Sfx.pop);
        }
        if (timer > 190) {
          wind = 0;
          _to(BladeMode.open);
        }
      case BladeAttack.echo:
        if (timer == 1) {
          final n = second ? 11 : 8;
          for (var i = 0; i < n; i++) {
            final a = i * 2 * math.pi / n + 0.2;
            _echoes.add(Bolt(x, y, math.cos(a) * 72, math.sin(a) * 72, size: 7));
          }
          sim.bolts.addAll(_echoes);
          sim.cue(Sfx.chime3);
        }
        if (timer == 44 || timer == 72) {
          for (final b in _echoes) {
            final a = math.atan2(y - b.y, x - b.x);
            final v = timer == 44 ? 0 : 72;
            b
              ..vx = math.cos(a) * v
              ..vy = math.sin(a) * v;
          }
          if (timer == 72) sim.cue(Sfx.chime2);
        }
        if (timer > 72) {
          for (final b in _echoes) {
            if ((b.x - x).abs() + (b.y - y).abs() < 6) b.life = 0;
          }
        }
        if (timer > 120) {
          for (final b in _echoes) {
            b.life = 0;
          }
          _to(BladeMode.open);
        }
    }
  }

  bool _over(Body b) => !hidden && !aloft && b.touches(x - half, y - half, half * 2, half * 2);

  /// The sword meets the boss.
  void struck(Body b, int damage) {
    if (flash > 0 || mode == BladeMode.beaten || mode == BladeMode.enter || !_over(b)) return;
    if (!weak) {
      flash = 8;
      sim.cue(Sfx.tick);
      return;
    }
    _damage(damage);
  }

  /// A tool meets the boss; true when it stops there.
  bool tooled(Tool tool, Body b) {
    if (mode == BladeMode.beaten || mode == BladeMode.enter || !_over(b)) return false;
    if (tool == plan.weakTo && mode == BladeMode.tell) {
      sim.puff(x, y, 7, count: 14, sfx: Sfx.chime5, shake: 2);
      _to(BladeMode.open);
    } else if (weak && flash == 0) {
      _damage(tool == Tool.bombs ? 2 : 1);
    }
    return true;
  }

  void _damage(int n) {
    hp = math.max(0, hp - n);
    flash = 14;
    sim.puff(x, y, 7, sfx: Sfx.bump, shake: 1, freeze: 4);
    if (hp == 0) {
      sim.bolts.clear();
      quakeR = -1;
      wind = 0;
      marks.clear();
      cross = null;
      sim.cue(Sfx.chime5, shake: 3, freeze: 10);
      _to(BladeMode.beaten);
    }
  }
}
