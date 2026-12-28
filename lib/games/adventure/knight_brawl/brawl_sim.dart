import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_boss.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_extras.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_streets.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

const double kView = 180;
const List<double> kLaneY = [188, 216];

enum BruiserKind {
  /// Walks up and punches.
  grunt,

  /// Rushes along its lane.
  runner,

  /// Stays away and throws.
  thrower,

  /// Slow and strong; light blows do not stop it.
  brute,

  /// Holds a shield: heavy blows, throws and jump kicks get through.
  guard,

  /// Jumps at the hero.
  leaper,

  /// Long reach.
  lancer,
}

class KindRules {
  const KindRules(this.hp, this.speed, this.reach, this.windup);

  final double hp;
  final double speed;
  final double reach;
  final int windup;
}

const Map<BruiserKind, KindRules> kRules = {
  BruiserKind.grunt: KindRules(6, 36, 22, 30),
  BruiserKind.runner: KindRules(5, 44, 88, 34),
  BruiserKind.thrower: KindRules(4, 34, 110, 36),
  BruiserKind.brute: KindRules(13, 24, 27, 42),
  BruiserKind.guard: KindRules(8, 28, 22, 32),
  BruiserKind.leaper: KindRules(5, 38, 70, 30),
  BruiserKind.lancer: KindRules(7, 30, 42, 40),
};

const List<List<BruiserKind>> kBruisers = [
  [BruiserKind.grunt, BruiserKind.runner, BruiserKind.thrower, BruiserKind.brute],
  [BruiserKind.grunt, BruiserKind.lancer, BruiserKind.thrower, BruiserKind.brute],
  [BruiserKind.leaper, BruiserKind.grunt, BruiserKind.runner, BruiserKind.brute],
  [BruiserKind.grunt, BruiserKind.guard, BruiserKind.thrower, BruiserKind.brute],
  [BruiserKind.leaper, BruiserKind.runner, BruiserKind.thrower, BruiserKind.guard],
  [BruiserKind.guard, BruiserKind.lancer, BruiserKind.runner, BruiserKind.brute],
];

enum FoeState { walk, windup, strike, recover, dazed, down, held, thrown }

class Bruiser {
  Bruiser(this.type, this.kind, this.x, this.lane, this.hp, this.rules) : y = kLaneY[lane];

  /// 0-3, picks the look.
  final int type;
  final BruiserKind kind;
  double x;
  int lane;
  double y;
  double z = 0;
  double vx = 0;
  double vz = 0;
  double hp;
  int face = -1;
  FoeState state = FoeState.walk;
  int timer = 0;
  int flash = 0;
  int wait = 40;
  int walked = 0;
  final KindRules rules;

  void to(FoeState s) {
    state = s;
    timer = 0;
  }
}

enum Loot { apple, meal, coins, page, weapon }

class Crate {
  Crate(this.x, this.lane, this.loot);

  final double x;
  final int lane;
  final Loot loot;
  int hp = 2;
  int secret = 0;
}

class Drop {
  Drop(this.x, this.lane, this.loot, {this.arm = Arm.ladle, this.secret = 0});

  final double x;
  final int lane;
  final Loot loot;
  final Arm arm;
  final int secret;
  int age = 0;
}

enum Arm { ladle, club, lance }

class Missile {
  Missile(this.x, this.lane, this.vx, {this.z = 14});

  double x;
  final int lane;
  final double vx;
  final double z;
}

/// A trap that bites now and then: brazier, wave, thorns, ice, fire ring, spikes.
class Trap {
  Trap(this.x, this.lane);

  final double x;
  final int lane;
  static const int period = 190;
  static const int warn = 50;
  static const int on = 34;
  int phase(int frame) => (frame + x.round() * 3) % period;
  bool warns(int frame) => phase(frame) >= period - on - warn && !bites(frame);
  bool bites(int frame) => phase(frame) >= period - on;
}

enum Move { free, light, heavy, airKick, special, hold, hurt }

class BrawlSim extends StageSim {
  BrawlSim(super.run) {
    survival = stage.isPost;
    world = stage.isPost ? 0 : stage.world;
    petraKnown = run.data['petra'] == true || stage.isPost;
    if (petraKnown && run.data['who'] == 1) hero = 1;
    if (run.options['hero'] case final h?) hero = h.toInt().clamp(0, 1);
    _hearts = maxHearts;
    var x = 0.0;
    var n = 0;
    if (!survival) {
      for (final c in _route()) {
        if (c == '|') {
          _checks.add(x);
          continue;
        }
        if (c == 'Z') {
          bossX = x;
          x += kView;
          continue;
        }
        final b = BrawlStreets.all[c]!;
        for (final (lane, row) in [b.back, b.front].indexed) {
          for (var i = 0; i < row.length; i++) {
            final cx = x + i * 20 + 10;
            switch (row[i]) {
              case 'c':
                crates.add(Crate(cx, lane, n++ % 3 == 0 ? Loot.apple : Loot.coins));
              case 'f':
                crates.add(Crate(cx, lane, Loot.meal));
              case 'w':
                crates.add(Crate(cx, lane, Loot.weapon));
              case 'P':
                crates.add(Crate(cx, lane, Loot.page)..secret = pages++);
              case 'h':
                traps.add(Trap(cx, lane));
            }
          }
        }
        if (b.waves.isNotEmpty) fights.add((x, b.waves));
        x += kView;
      }
      length = x;
      if (run.master) addMasterTraps(this);
      _startAt(run.from);
    }
    if (run.options['arm'] case final a?) {
      arm = Arm.values[a.toInt() % Arm.values.length];
      armUses = 9;
    }
  }

  /// The blocks of this run; a room can end after `blocks` of them.
  List<String> _route() {
    final all = BrawlStreets.blocksOf(BrawlStreets.routes[stage.index]);
    final most = run.options['blocks'];
    if (most == null) return all;
    var n = 0;
    return all.takeWhile((c) => c == '|' || n++ < most).toList();
  }

  /// 1 starts at the checkpoint, 2 where the boss waits. Anything else is the
  /// beginning.
  void _startAt(int from) {
    if (from == 1 && _checks.isNotEmpty) {
      _checkX = _checks.removeAt(0);
    } else if (from == 2 && bossX >= 0) {
      _checks.clear();
      _checkX = bossX;
    } else {
      return;
    }
    camera = _checkX;
    x = _checkX + 24;
    _nextFight = fights.indexWhere((f) => f.$1 >= _checkX);
    if (_nextFight < 0) _nextFight = fights.length;
  }

  late final bool survival;
  late int world;
  late final SeededRng rng = SeededRng(stage.index * 389 + 3);
  double length = kView;
  double bossX = -1;
  int pages = 0;
  final List<double> _checks = [];
  double _checkX = 0;

  /// Checkpoints that are still ahead.
  Iterable<double> get checkpoints => _checks;
  final List<(double, List<String>)> fights = [];
  int _nextFight = 0;
  List<String> _waves = const [];
  final List<int> _queue = [];
  bool locked = false;
  int round = 0;

  double camera = 0;
  double x = 40;
  int lane = 1;
  double y = 216;
  double z = 0;
  double _vz = 0;
  double _vx = 0;
  int face = 1;

  /// 0 Sir Pom, 1 Petra the smith.
  int hero = 0;
  late final bool petraKnown;
  Move move = Move.free;
  int timer = 0;
  int combo = 0;
  bool _queued = false;
  int _laneWait = 0;
  int _specialWait = 0;
  int safeSteps = 50;
  int walked = 0;
  Bruiser? holding;
  int _knees = 0;
  Arm? arm;
  int armUses = 0;
  late int _hearts;
  int goSteps = 0;
  final List<Bruiser> foes = [];
  final List<Crate> crates = [];
  final List<Drop> drops = [];
  final List<Missile> missiles = [];
  final List<Trap> traps = [];
  BrawlBoss? fight;

  final Map<String, int> _counts = {};

  /// What the hero did, for the rules of challenge rooms.
  @override
  Map<String, int> get counts => _counts;

  void _count(String what) => _counts[what] = (_counts[what] ?? 0) + 1;

  @override
  int get hearts => _hearts;
  @override
  int get maxHearts => run.options['hearts']?.toInt() ?? 6;
  @override
  (String, double)? get boss => fight?.bar;
  @override
  double get progress => survival ? math.min(1, round / 20) : (x / length).clamp(0, 1);

  double get speed => hero == 0 ? 74 : 64;
  double get strength => (hero == 0 ? 1 : 1.4) * (person ? 1.5 : 1);
  static const int lightSteps = 15;
  static const int heavySteps = 32;

  /// A press this shortly before the hero is free again still counts.
  static const int bufferSteps = 8;
  int _early = 0;
  int _earlyFor = 0;
  static const int specialSteps = 42;

  @override
  void step(StagePad pad) {
    if (safeSteps > 0) safeSteps--;
    if (_laneWait > 0) _laneWait--;
    if (_specialWait > 0) _specialWait--;
    if (goSteps > 0) goSteps--;
    if (petraKnown && foes.isEmpty && fight == null && pad.taps.any(_onPicture)) {
      _swap();
    }
    _moveHero(pad);
    _moveFoes();
    _moveMissiles();
    _touchThings();
    _runStage();
    fight?.step();
  }

  /// The picture stays in its corner of the screen, also in a mirrored stage.
  bool _onPicture(Offset t) => t.dy > 14 && t.dy < 42 && (run.mirrored ? kView - t.dx : t.dx) < 34;

  void _swap() {
    hero = 1 - hero;
    run.data['who'] = hero;
    puff(x, y - 20, 7, count: 16, sfx: Sfx.select);
  }

  // --- the hero ------------------------------------------------------------------

  void _to(Move m) {
    move = m;
    timer = 0;
  }

  void _moveHero(StagePad pad) {
    timer++;
    y += (kLaneY[lane] - y).clamp(-2.6, 2.6);
    x += _vx * kStep;
    _vx *= 0.86;
    if (z > 0 || _vz > 0) {
      z += _vz * kStep;
      _vz -= 620 * kStep;
      if (z <= 0) {
        z = 0;
        _vz = 0;
        if (move == Move.airKick) _to(Move.free);
      }
    }
    if (pad.dDown && _specialWait == 0 && _hearts > 1 && z == 0 && move != Move.special) {
      _release();
      _count('specials');
      _hearts--;
      _specialWait = 90;
      _to(Move.special);
      cue(Sfx.levelUp, shake: 2, haptic: Haptic.medium);
    }
    // The last of punch, heavy and jump is remembered while the hero is busy.
    if (pad.pressed & 7 != 0) {
      _early = pad.pressed & 7;
      _earlyFor = bufferSteps;
    } else if (_earlyFor > 0 && --_earlyFor == 0) {
      _early = 0;
    }
    switch (move) {
      case Move.free:
        final punch = _early & 1 != 0;
        final heavy = _early & 2 != 0;
        final jump = _early & 4 != 0;
        final v = speed * kStep;
        if (pad.x != 0) {
          face = pad.x > 0 ? 1 : -1;
          x += pad.x.sign * v;
          walked++;
        }
        if (pad.y != 0 && _laneWait == 0 && z == 0) _changeLane(pad.y > 0 ? 1 : 0);
        if (jump && z == 0) {
          _early = 0;
          _count('jumps');
          _vz = 215;
          z = 0.1;
          cue(Sfx.whoosh);
        } else if (punch && z > 6) {
          _early = 0;
          _count('kicks');
          _to(Move.airKick);
          cue(Sfx.whoosh);
        } else if (punch && z == 0) {
          _early = 0;
          combo = 0;
          if (pad.thumbs) _faceNearest(pad);
          _count('punches');
          _to(Move.light);
        } else if (heavy && z == 0) {
          _early = 0;
          if (pad.thumbs) _faceNearest(pad);
          _count('heavies');
          _to(Move.heavy);
        } else if (pad.x != 0 && z == 0) {
          _tryGrab();
        }
      case Move.light:
        if (timer == 3) _vx = face * 62;
        if (timer == 5) _blow(25, combo == 2 ? 2 : 1, knock: combo == 2);
        if (pad.aDown && timer > 3) _queued = true;
        if (timer >= lightSteps) {
          final on = _queued && combo < 2;
          _queued = false;
          if (on) {
            combo++;
            _early = 0;
            _count('punches');
            if (pad.x != 0) face = pad.x > 0 ? 1 : -1;
            _to(Move.light);
          } else {
            _to(Move.free);
          }
        }
      case Move.heavy:
        if (timer == 14) {
          _vx = face * 90;
          _blow(31, 3, knock: true, heavy: true);
        }
        if (timer >= heavySteps) _to(Move.free);
      case Move.airKick:
        x += face * 95 * kStep;
        if (timer % 4 == 0) _blow(20, 2, knock: true, heavy: true, once: true);
      case Move.special:
        if (timer % 10 == 5) {
          for (final f in foes.toList()) {
            if ((f.x - x).abs() < 48) hit(f, 2, knock: true, heavy: true);
          }
          fight?.struck(2, reach: 48);
          for (final c in crates.toList()) {
            if ((c.x - x).abs() < 40) _crack(c, 2);
          }
          cue(Sfx.whoosh, shake: 1);
        }
        if (timer >= specialSteps) _to(Move.free);
      case Move.hold:
        _hold(pad);
      case Move.hurt:
        if (timer > 18) _to(Move.free);
    }
    x = x.clamp(camera + 10, camera + kView - 10);
  }

  /// Turns to a rascal within reach when none is in front; without one in this
  /// lane, steps over to one right beside in the other.
  void _faceNearest(StagePad pad) {
    final near = [
      for (final f in foes)
        if (f.state != FoeState.down && f.state != FoeState.thrown && (f.x - x).abs() < 32) f,
    ];
    if (near.isEmpty) return;
    var here = near.where((f) => f.lane == lane).toList();
    if (here.isEmpty) {
      if (pad.y != 0) return;
      here = near;
      _changeLane(near.first.lane);
    }
    if (here.any((f) => (f.x - x) * face > -8)) return;
    face = -face;
  }

  void _changeLane(int to) {
    if (to == lane) return;
    lane = to;
    _count('lanes');
    _laneWait = 12;
    cue(Sfx.tick);
  }

  void _tryGrab() {
    for (final f in foes) {
      if (f.state != FoeState.dazed || f.lane != lane || f.kind == BruiserKind.brute) continue;
      final d = (f.x - x) * face;
      if (d < 0 || d > 17) continue;
      _count('grabs');
      holding = f..to(FoeState.held);
      _knees = 0;
      _to(Move.hold);
      cue(Sfx.select);
      return;
    }
  }

  void _hold(StagePad pad) {
    _early = 0;
    final f = holding;
    if (f == null || !foes.contains(f)) {
      holding = null;
      _to(Move.free);
      return;
    }
    f
      ..x = x + face * 14
      ..y = y
      ..lane = lane
      ..face = -face;
    if (pad.y != 0 && _laneWait == 0) _changeLane(pad.y > 0 ? 1 : 0);
    if (pad.aDown && _knees < 3) {
      _knees++;
      _count('knees');
      f.hp -= 1.5 * strength;
      f.flash = 6;
      puff(f.x, f.y - 16, 4, count: 6, sfx: Sfx.bump, freeze: 3);
      if (f.hp <= 0 || _knees == 3) {
        holding = null;
        f.to(FoeState.dazed);
        if (f.hp <= 0) _beaten(f);
        _to(Move.free);
      }
    } else if (pad.bDown || pad.cDown) {
      if (pad.x != 0) face = pad.x > 0 ? 1 : -1;
      holding = null;
      _count('throws');
      f
        ..to(FoeState.thrown)
        ..vx = face * 190.0
        ..vz = 120
        ..z = 14
        ..face = -face;
      _to(Move.light);
      combo = 2;
      timer = 6;
      cue(Sfx.whoosh, haptic: Haptic.medium);
    } else if (timer > 80) {
      _release();
      _to(Move.free);
    }
  }

  void _release() {
    holding?.to(FoeState.recover);
    holding = null;
  }

  double get _extra => arm == null ? 0 : (arm == Arm.lance ? 18 : 9);

  /// A blow in front of the hero.
  void _blow(double reach, double power, {bool knock = false, bool heavy = false, bool once = false}) {
    final armed = arm != null && move != Move.airKick;
    final r = reach + (armed ? _extra : 0);
    final n = (power + (armed ? 1 : 0)) * strength;
    var landed = false;
    for (final f in foes.toList()) {
      if (f.lane != lane && !(heavy && (f.x - x).abs() < 20)) continue;
      final d = (f.x - x) * face;
      if (d < -8 || d > r || (f.z - z).abs() > (once ? 44 : 26)) continue;
      if (once && f.flash > 0) continue;
      landed |= hit(f, n, knock: knock, heavy: heavy);
    }
    for (final c in crates.toList()) {
      final d = (c.x - x) * face;
      if (c.lane == lane && d > -8 && d < r) {
        _crack(c, heavy ? 2 : 1);
        landed = true;
      }
    }
    landed |= fight?.struck(n, reach: r, facing: true) ?? false;
    if (!landed) {
      if (!once) cue(Sfx.whoosh);
    } else if (armed && --armUses <= 0) {
      arm = null;
      puff(x + face * 20, y - 18, 15, sfx: Sfx.pop);
    }
  }

  /// Damage to a creature; false when its shield held.
  bool hit(Bruiser f, double n, {bool knock = false, bool heavy = false}) {
    if (f.state == FoeState.down || f.state == FoeState.thrown || f.state == FoeState.held) return false;
    final busy = f.state == FoeState.strike || f.state == FoeState.dazed || f.state == FoeState.recover;
    if (f.kind == BruiserKind.guard && !heavy && !busy && (x - f.x) * f.face > 0) {
      f.flash = 4;
      puff(f.x + f.face * 8, f.y - 18, 4, count: 4, sfx: Sfx.tick);
      return true;
    }
    f
      ..hp -= n
      ..flash = 6;
    puff(
      (f.x + x) / 2,
      f.y - 20 - f.z,
      7,
      count: 6,
      sfx: Sfx.bump,
      freeze: heavy || knock ? 5 : 3,
      shake: heavy ? 1 : 0,
    );
    if (f.hp <= 0) {
      _beaten(f);
    } else if (knock && (heavy || f.kind != BruiserKind.brute)) {
      f
        ..to(FoeState.down)
        ..vx = (f.x >= x ? 1 : -1) * 120
        ..vz = 130
        ..z = math.max(f.z, 0.1);
    } else if (f.kind != BruiserKind.brute) {
      f
        ..to(FoeState.dazed)
        ..vx = (f.x >= x ? 1 : -1) * 24
        ..z = 0;
    }
    return true;
  }

  void _beaten(Bruiser f) {
    foes.remove(f);
    _count('beaten');
    if (f.state == FoeState.thrown) _count('bowled');
    if (identical(holding, f)) holding = null;
    score += 30 + f.rules.hp.round() * 5;
    puff(f.x, f.y - 16, 4, count: 20, sfx: Sfx.pop, shake: 1, freeze: 4);
    if (rng.nextInt(9) == 0) drops.add(Drop(f.x, f.lane, Loot.apple));
  }

  void _crack(Crate c, int n) {
    c.hp -= n;
    puff(c.x, kLaneY[c.lane] - 8, 15, count: 6, sfx: Sfx.bump);
    if (c.hp > 0) return;
    crates.remove(c);
    _count('crates');
    puff(c.x, kLaneY[c.lane] - 8, 14, count: 14, sfx: Sfx.pop);
    if (c.loot == Loot.coins) {
      score += 50;
      say(c.x, kLaneY[c.lane] - 20, '+50', color: 7);
      return;
    }
    drops.add(Drop(c.x, c.lane, c.loot, arm: Arm.values[rng.nextInt(3)], secret: c.secret));
  }

  void _touchThings() {
    drops.removeWhere((d) {
      d.age++;
      if (d.age < 14 || d.lane != lane || (d.x - x).abs() > 13 || z > 14) return false;
      final top = y - 34;
      switch (d.loot) {
        case Loot.apple || Loot.meal:
          _count('snacks');
          _hearts = math.min(maxHearts, _hearts + (d.loot == Loot.meal ? 3 : 1));
          puff(x, y - 20, 5, sfx: Sfx.chime3);
        case Loot.page:
          secrets |= 1 << d.secret;
          _count('pages');
          score += 150;
          puff(x, y - 20, 7, count: 20, sfx: Sfx.star, freeze: 5);
          say(x, top, 'RECIPE PAGE', color: 7);
        case Loot.weapon:
          arm = d.arm;
          _count('weapons');
          armUses = 9;
          say(x, top, d.arm.name.toUpperCase());
          cue(Sfx.select);
        case Loot.coins:
          break;
      }
      return true;
    });
    for (final t in traps) {
      if (!t.bites(frame)) continue;
      if (t.lane == lane && (t.x - x).abs() < 11 && z < 12) hurt(t.x);
      for (final f in foes.toList()) {
        if (f.lane == t.lane && (f.x - t.x).abs() < 10 && f.state != FoeState.down) hit(f, 2, knock: true, heavy: true);
      }
    }
  }

  // --- creatures ---------------------------------------------------------------------

  int get _busy => foes.where((f) => f.state == FoeState.windup || f.state == FoeState.strike).length;

  Bruiser spawn(int type, double px, int inLane) {
    final up = run.master ? kUpgrades[kBruisers[world][type]] : null;
    final kind = up?.kind ?? kBruisers[world][type];
    final rules = up?.rules ?? kRules[kind]!;
    final f = Bruiser(type, kind, px, inLane, rules.hp * (1 + world * 0.1 + (survival ? round * 0.03 : 0)), rules)
      ..face = px > x ? -1 : 1
      ..wait = 20 + rng.nextInt(50);
    foes.add(f);
    return f;
  }

  void _moveFoes() {
    for (final f in foes.toList()) {
      f.timer++;
      if (f.flash > 0) f.flash--;
      if (f.wait > 0) f.wait--;
      if (f.state != FoeState.held) f.y += (kLaneY[f.lane] - f.y).clamp(-1.6, 1.6);
      if (f.z > 0) {
        f
          ..z += f.vz * kStep
          ..vz -= 560 * kStep;
        if (f.z <= 0) f.z = 0;
      }
      final d = x - f.x;
      final r = f.rules;
      switch (f.state) {
        case FoeState.walk:
          _walk(f, d);
        case FoeState.windup:
          // People need a moment longer to see it coming.
          if (f.timer >= (person ? r.windup * 1.6 : r.windup)) {
            f.to(FoeState.strike);
            _strike(f, d);
          }
        case FoeState.strike:
          switch (f.kind) {
            case BruiserKind.runner:
              f.x += f.face * 150 * kStep;
              if (f.lane == lane && d.abs() < 13 && z < 14) hurt(f.x);
              if (f.timer > 40) f.to(FoeState.recover);
            case BruiserKind.leaper:
              f.x += f.vx * kStep;
              if (f.z == 0) {
                if (f.lane == lane && d.abs() < 15 && z < 10) hurt(f.x);
                puff(f.x, f.y, 4, count: 4);
                f.to(FoeState.recover);
              }
            case _:
              if (f.timer < 6 && f.kind != BruiserKind.thrower) {
                final along = d * f.face;
                if (f.lane == lane && along > -6 && along < r.reach + 2 && z < 16) hurt(f.x);
              }
              if (f.timer > 16) f.to(FoeState.recover);
          }
        case FoeState.recover:
          if (f.timer > (f.kind == BruiserKind.brute ? 60 : 40)) {
            f
              ..to(FoeState.walk)
              ..wait = mercy(40 + rng.nextInt(70));
          }
        case FoeState.dazed:
          f
            ..x += f.vx * kStep
            ..vx *= 0.88;
          if (f.timer > 30) f.to(FoeState.walk);
        case FoeState.down:
          f
            ..x += f.vx * kStep
            ..vx *= f.z > 0 ? 0.99 : 0.8;
          if (f.timer > 64) f.to(FoeState.walk);
        case FoeState.held:
          break;
        case FoeState.thrown:
          f.x += f.vx * kStep;
          for (final o in foes.toList()) {
            if (!identical(o, f) && (o.x - f.x).abs() < 15 && (o.lane - f.lane).abs() < 2) {
              if (hit(o, 3, knock: true, heavy: true)) score += 20;
            }
          }
          fight?.struckBy(f);
          if (f.z == 0) {
            f.hp -= 3 * strength;
            if (f.hp <= 0) {
              _beaten(f);
            } else {
              f.to(FoeState.down);
            }
          }
      }
      if (f.state != FoeState.held && f.timer > 40) f.x = f.x.clamp(camera + 6, camera + kView - 6);
    }
  }

  void _walk(Bruiser f, double d) {
    f.face = d >= 0 ? 1 : -1;
    final r = f.rules;
    final near = switch (f.kind) {
      BruiserKind.runner => (52.0, 84.0),
      BruiserKind.thrower => (64.0, 100.0),
      BruiserKind.leaper => (38.0, 66.0),
      BruiserKind.lancer => (24.0, 38.0),
      _ => (12.0, r.reach - 4),
    };
    final room = _busy < (person || world == 0 && !run.master ? 1 : 2);
    // Without a turn to strike, keeps a little more distance.
    final far = room && f.wait == 0 ? 0.0 : 16.0;
    final v = r.speed * kStep;
    final dist = d.abs();
    if (dist > near.$2 + far) {
      f.x += f.face * v;
      f.walked++;
    } else if (dist < near.$1 + far) {
      f.x -= f.face * v * 0.8;
      f.walked++;
    }
    if (f.lane != lane && f.wait < 26 && f.timer % 24 == 0) f.lane = lane;
    // Two of them do not stand in the same spot.
    for (final o in foes) {
      if (!identical(o, f) && o.lane == f.lane && (o.x - f.x).abs() < 12) f.x += (f.x >= o.x ? 0.4 : -0.4);
    }
    final edge = f.x < camera + 8 || f.x > camera + kView - 8;
    final ready = dist <= near.$2 + 3 && (dist >= near.$1 - 6 || edge);
    if (room && f.wait == 0 && f.lane == lane && (f.y - kLaneY[lane]).abs() < 4 && ready) {
      f.to(FoeState.windup);
    }
  }

  void _strike(Bruiser f, double d) {
    cue(Sfx.whoosh);
    switch (f.kind) {
      case BruiserKind.thrower:
        missiles.add(Missile(f.x + f.face * 10, f.lane, f.face * (88.0 + world * 5)));
      case BruiserKind.leaper:
        f
          ..vx = d.clamp(-80, 80) / 0.56
          ..vz = 157
          ..z = 0.1;
      case _:
        break;
    }
  }

  void _moveMissiles() {
    for (final m in missiles.toList()) {
      m.x += m.vx * kStep;
      if (m.lane == lane && (m.x - x).abs() < 9 && z < m.z + 4 && z > m.z - 30) {
        if (move == Move.light && timer < 10 && (m.x - x) * face > 0) {
          // A well-timed punch bats it away.
          missiles.remove(m);
          puff(m.x, kLaneY[lane] - 14, 7, sfx: Sfx.bump);
          continue;
        }
        missiles.remove(m);
        hurt(m.x - m.vx);
      }
    }
    missiles.removeWhere((m) => m.x < camera - 20 || m.x > camera + kView + 20);
  }

  // --- the street -----------------------------------------------------------------------

  void _runStage() {
    if (survival) {
      if (foes.isEmpty && _queue.isEmpty) {
        round++;
        world = (round - 1) ~/ 3 % 6;
        final n = math.min(8, 2 + round ~/ 2);
        _queue.addAll([for (var i = 0; i < n; i++) rng.nextInt(round < 3 ? 2 : 4)]);
        say(camera + 90, 110, 'ROUND $round', color: 7);
        cue(Sfx.success);
        if (round % 3 == 0) drops.add(Drop(camera + 40 + rng.nextInt(100), rng.nextInt(2), Loot.meal));
        if (round % 4 == 1) {
          drops.add(Drop(camera + 40 + rng.nextInt(100), rng.nextInt(2), Loot.weapon, arm: Arm.values[rng.nextInt(3)]));
        }
        score += round * 40;
      }
      _fill();
      return;
    }
    if (locked) {
      if (fight != null) return;
      if (foes.isEmpty && _queue.isEmpty) {
        if (_waves.isNotEmpty) {
          _queue.addAll(_waves.first.split('').map((c) => int.parse(c) - 1));
          _waves = _waves.sublist(1);
        } else {
          locked = false;
          goSteps = 170;
          cue(Sfx.success);
        }
      }
      _fill();
      return;
    }
    // The view only ever goes on.
    var to = math.max(camera, x - 78);
    if (_nextFight < fights.length && to >= fights[_nextFight].$1) {
      to = fights[_nextFight].$1;
      locked = true;
      _waves = fights[_nextFight].$2;
      _nextFight++;
      goSteps = 0;
    } else if (bossX >= 0 && to >= bossX) {
      to = bossX;
      locked = true;
      fight = BrawlBoss(this, world);
      cue(Sfx.chime1, shake: 2);
    }
    camera = math.min(to, length - kView);
    if (_checks.isNotEmpty && x >= _checks.first) {
      _checkX = _checks.removeAt(0);
      _hearts = math.min(maxHearts, _hearts + 2);
      puff(x, y - 20, 8, count: 16, sfx: Sfx.levelUp);
      say(x, y - 44, 'CHECKPOINT', color: 8);
    }
    if (bossX < 0 && x > length - 16 && _nextFight >= fights.length) won = true;
  }

  void _fill() {
    if (_queue.isEmpty || foes.length >= (world < 2 ? 3 : 4) || frame % 26 != 0) return;
    final right = frame ~/ 26 % 3 != 0;
    spawn(_queue.removeAt(0), right ? camera + kView + 14 : camera - 14, rng.nextInt(2));
  }

  // --- trouble ---------------------------------------------------------------------------

  void hurt(double from) {
    if (safeSteps > 0 || won || move == Move.special) return;
    hits++;
    _hearts--;
    safeSteps = mercy(80);
    _release();
    _to(Move.hurt);
    _vx = (x >= from ? 1 : -1) * 130;
    puff(x, y - 20, 5, count: 12, sfx: Sfx.fail, shake: 2, freeze: 6);
    if (_hearts > 0) return;
    if (survival) {
      won = true;
      return;
    }
    falls++;
    _hearts = maxHearts;
    safeSteps = mercy(110);
    foes.clear();
    missiles.clear();
    _queue.clear();
    _waves = const [];
    fight = null;
    locked = false;
    arm = null;
    x = _checkX + 24;
    camera = _checkX;
    lane = 1;
    z = 0;
    _nextFight = fights.indexWhere((f) => f.$1 >= _checkX);
    if (_nextFight < 0) _nextFight = fights.length;
  }

  void bossBeaten() {
    fight = null;
    if (world == 5) run.data['petra'] = true;
    won = true;
  }

  /// Test hook: jumps to the boss.
  void toBoss() {
    _nextFight = fights.length;
    foes.clear();
    camera = bossX;
    x = bossX + 78;
    locked = true;
    fight = BrawlBoss(this, world);
  }
}
