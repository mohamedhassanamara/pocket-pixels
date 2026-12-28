import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_boss.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_extras.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_waves.dart';

const double kCell = 20;
const double kSkyW = 180;
const double kSkyH = 320;

/// How fast the route comes down, in art pixels per second.
const double kScroll = 36;

enum FoeKind {
  /// Falls straight and fast.
  dart,

  /// Swings from side to side.
  weave,

  /// Comes down, then turns off towards the ship.
  swoop,

  /// Moves with the ground and shoots at the ship.
  turret,

  /// Stops, sends a ring of shots, leaves.
  ring,

  /// Slow and tough, three shots at a time.
  bomber,

  /// Follows the ship.
  seeker,

  /// Bursts into four shots when it is hit or left alone.
  mine,
}

const List<List<FoeKind>> kFoes = [
  [FoeKind.weave, FoeKind.dart, FoeKind.swoop, FoeKind.ring],
  [FoeKind.dart, FoeKind.mine, FoeKind.turret, FoeKind.bomber],
  [FoeKind.weave, FoeKind.seeker, FoeKind.ring, FoeKind.mine],
  [FoeKind.swoop, FoeKind.dart, FoeKind.turret, FoeKind.bomber],
  [FoeKind.dart, FoeKind.weave, FoeKind.seeker, FoeKind.turret],
  [FoeKind.swoop, FoeKind.seeker, FoeKind.ring, FoeKind.bomber],
];

const Map<FoeKind, int> _strength = {
  FoeKind.dart: 2,
  FoeKind.weave: 3,
  FoeKind.swoop: 3,
  FoeKind.turret: 6,
  FoeKind.ring: 9,
  FoeKind.bomber: 12,
  FoeKind.seeker: 3,
  FoeKind.mine: 4,
};

class Foe {
  Foe(this.type, this.kind, this.x, this.y, this.hp, {this.big = false, this.up = FoeUpgrade.none}) : startX = x;

  /// 0-3, picks the picture.
  final int type;
  final FoeKind kind;
  double x;
  double y;
  final double startX;
  double hp;
  double vx = 0;
  double vy = 0;
  int timer = 0;
  int flash = 0;

  /// The mid-boss.
  final bool big;

  /// What the Master Quest adds.
  final FoeUpgrade up;

  /// A wait of [steps], shorter for upgraded creatures.
  int wait(int steps) => (steps * up.wait).round();
  double get half => big ? 17 : 7;
}

class Block {
  Block(this.x, this.y, {required this.solid});

  final double x;
  double y;
  final bool solid;
  double hp = 5;
}

enum Loot { parcel, capsule, heart, bomb, bit }

class Item {
  Item(this.loot, this.x, this.y, {this.secret = 0});

  final Loot loot;
  double x;
  double y;
  final int secret;
  int age = 0;
}

enum Weapon { spread, laser, homing }

class Shot {
  Shot(this.weapon, this.x, this.y, this.vx, this.vy, this.power);

  final Weapon weapon;
  double x;
  double y;
  double vx;
  double vy;
  final double power;
  bool gone = false;
  final Set<Object> through = {};
}

class Pellet {
  Pellet(this.x, this.y, this.vx, this.vy, {this.size = 5, this.splitAt = 0, this.returns = false});

  double x;
  double y;
  double vx;
  double vy;
  final double size;
  int age = 0;

  /// Age at which it breaks into three; 0 is never.
  final int splitAt;

  /// Turns round once at the lower edge.
  bool returns;
}

class StarSim extends StageSim {
  StarSim(super.run) {
    final post = stage.mode?.id;
    hard = post == 'loop';
    endless = post == 'score';
    world = stage.isPost ? (hard ? stage.variant : 0) : stage.world;
    if (endless) {
      final keys = StarWaves.all.keys.where((k) => k.toLowerCase() == k).toList();
      chunks = [
        for (var i = 0; i < 40; i++) rng.pick(i % 4 == 1 ? const ['w', 'x', 'y', 'z'] : keys),
      ];
    } else if (hard) {
      chunks = [
        for (var s = 0; s < 5; s++)
          ...StarWaves.routes[world * 5 + s]
              .split('')
              .where((c) => s == 4 || (c != 'M' && c != '|'))
              .take(s == 4 ? 99 : 5),
      ];
    } else {
      chunks = StarWaves.routes[stage.index].split('');
    }
    _hearts = maxHearts;
    var n = 0;
    for (final c in chunks) {
      if (StarWaves.all.containsKey(c)) {
        for (final r in StarWaves.rowsOf(c)) {
          _rows.add((r, n));
          n += r.split('').where((g) => g == 'P').length;
        }
      } else {
        _rows.add((c, n));
      }
    }
    if (run.master && !stage.isPost) StarExtras.harden(_rows, stage.index);
    _begin();
  }

  /// Starts at a later point of the route (1 is the checkpoint, 2 the captain or
  /// the boss), and with what a room asks for: `weapon`, `power`, `bombs`,
  /// `hearts`, `quiet` for a gun that does not fire, and `to` for an early end:
  /// 1 at the checkpoint, 2 when the captain is beaten.
  void _begin() {
    final o = run.options;
    weapon = Weapon.values[(o['weapon'] ?? 0).toInt()];
    bombs = (o['bombs'] ?? bombs).toInt();
    _hearts = (o['hearts'] ?? _hearts).toInt();
    if (run.from > 0 && !stage.isPost) {
      final rest = _rows.indexWhere((r) => r.$1 == '|') + 1;
      final fight = _rows.indexWhere((r) => r.$1 == 'M' || r.$1 == 'Z');
      row = _checkRow = run.from == 1 ? rest : fight;
      power = 2;
    }
    power = (o['power'] ?? power).toInt();
  }

  late final bool hard;
  late final bool endless;
  late final List<String> chunks;

  /// Rows of the route with the number of parcels before them.
  final List<(String, int)> _rows = [];
  int get rowCount => _rows.length;
  int row = 0;
  int _checkRow = 0;
  double _toNext = kCell * 2;
  late int world;
  late final SeededRng rng = SeededRng(stage.index * 631 + 11);

  double x = 90;
  double y = 250;

  /// -1..1, how far the ship leans.
  double lean = 0;
  Weapon weapon = Weapon.spread;
  int power = 1;
  int bombs = 2;
  int flash = 0;
  int safeSteps = 60;
  int chain = 0;
  int _chainLeft = 0;

  // What the rules of a room can count.
  int _bombsUsed = 0;
  int _beaten = 0;
  int _missed = 0;
  int _rocks = 0;
  int _capsules = 0;
  int _bestChain = 0;
  late int _hearts;
  final List<Foe> foes = [];
  final List<Block> blocks = [];
  final List<Item> items = [];
  final List<Shot> shots = [];
  final List<Pellet> pellets = [];
  StarBoss? fight;
  Foe? midBoss;
  double travelled = 0;
  int _leaving = 0;

  static const int limit = 180 * kStepsPerSecond;
  static const double shipHalf = 3;

  @override
  int get hearts => _hearts;
  @override
  int get maxHearts => 4;
  int get multiplier => 1 + math.min(7, chain ~/ 6);
  @override
  (String, double)? get boss => fight?.bar ?? (midBoss == null ? null : ('Patrol captain', midBoss!.hp / _midHp));
  @override
  double get progress => endless ? frame / limit : row / _rows.length;
  double get _midHp => (110.0 + world * 22) * (run.master ? 1.2 : 1);
  double get pace => (58 + world * 6) * (hard ? 1.25 : (run.master ? StarExtras.pace : 1));

  @override
  Map<String, int> get counts => {
    'bombs': _bombsUsed,
    'beaten': _beaten,
    'missed': _missed,
    'rocks': _rocks,
    'capsules': _capsules,
    'chain': _bestChain,
  };
  bool get held => midBoss != null || fight != null;

  @override
  void step(StagePad pad) {
    if (safeSteps > 0) safeSteps--;
    if (flash > 0) flash--;
    _bestChain = math.max(_bestChain, chain);
    if (_chainLeft > 0 && --_chainLeft == 0) chain = 0;
    travelled += kScroll * kStep;
    _moveShip(pad);
    if (pad.aDown) _bomb();
    _fire();
    if (!held) {
      _toNext -= kScroll * kStep;
      while (_toNext <= 0 && !held && row < _rows.length) {
        _toNext += kCell;
        _spawnRow(_rows[row]);
        row++;
      }
    }
    _moveShots();
    _moveBlocks();
    _moveFoes();
    _movePellets();
    _moveItems();
    fight?.step();
    if (endless) {
      world = math.min(5, frame ~/ (limit ~/ 6));
      if (frame >= limit) won = true;
      return;
    }
    if (row >= _rows.length && !held && foes.isEmpty && fight == null && ++_leaving > 90) won = true;
  }

  void _moveShip(StagePad pad) {
    final dx = pad.drag.dx * 1.15 + pad.x * 120 * kStep;
    final dy = pad.drag.dy * 1.15 + pad.y * 120 * kStep;
    x = (x + dx).clamp(9, kSkyW - 9);
    y = (y + dy).clamp(34, kSkyH - 14);
    lean += ((dx * 0.8).clamp(-1, 1) - lean) * 0.2;
  }

  void _bomb() {
    if (bombs == 0 || flash > 0) return;
    bombs--;
    _bombsUsed++;
    flash = 40;
    safeSteps = math.max(safeSteps, 70);
    pellets.clear();
    cue(Sfx.levelUp, shake: 4, haptic: Haptic.heavy);
    for (final f in foes.toList()) {
      damage(f, 14);
    }
    for (final b in blocks.toList()) {
      if (!b.solid) _breakRock(b);
    }
    fight?.bombed();
  }

  void _fire() {
    if (_leaving > 0 || run.options['quiet'] == 1) return;
    void add(double ox, double vx, double vy, double p) => shots.add(Shot(weapon, x + ox, y - 8, vx, vy, p));
    switch (weapon) {
      case Weapon.spread:
        if (frame % 9 != 0) return;
        final n = power + 1;
        for (var i = 0; i < n; i++) {
          final k = i - (n - 1) / 2;
          add(k * 4, k * 26, -330, 1);
        }
      case Weapon.laser:
        if (frame % 7 != 0) return;
        add(0, 0, -460, 1.1 + power * 0.45);
      case Weapon.homing:
        if (frame % 9 == 0) add(0, 0, -330, 1);
        if (frame % 26 == 0) {
          for (var i = 0; i < power + 1; i++) {
            add((i - power / 2) * 6, (i - power / 2) * 70, -120, 1.8);
          }
        }
    }
    if (frame % 18 == 0) cue(Sfx.tick);
  }

  // --- the route ---------------------------------------------------------------

  void _spawnRow((String, int) r) {
    final (cells, before) = r;
    switch (cells) {
      case '|':
        _checkRow = row + 1;
        _hearts = math.min(maxHearts, _hearts + 1);
        say(90, 90, 'CHECKPOINT', color: 8);
        cue(Sfx.success);
        if (run.options['to'] == 1) won = true;
        return;
      case 'M':
        midBoss = Foe(3, FoeKind.bomber, 90, -20, _midHp, big: true);
        foes.add(midBoss!);
        cue(Sfx.chime1, shake: 1);
        return;
      case 'Z':
        fight = StarBoss(this, world);
        cue(Sfx.chime1, shake: 2);
        return;
    }
    var parcel = before;
    for (var c = 0; c < cells.length; c++) {
      final px = (c + 0.5) * kCell;
      switch (cells[c]) {
        case '#':
          blocks.add(Block(px, -kCell / 2, solid: true));
        case 'o':
          blocks.add(Block(px, -kCell / 2, solid: false));
        case 'P':
          if (!stage.isPost) items.add(Item(Loot.parcel, px, -kCell / 2, secret: parcel++));
        case 'w':
          items.add(Item(Loot.capsule, px, -kCell / 2));
        case '+':
          items.add(Item(Loot.heart, px, -kCell / 2));
        case 'b':
          items.add(Item(Loot.bomb, px, -kCell / 2));
        case '*':
          items.add(Item(Loot.bit, px, -kCell / 2));
        case '!':
          spawn(1, px, -kCell / 2, kind: FoeKind.mine);
        case final String g when '1234'.contains(g):
          spawn(int.parse(g) - 1, px, -kCell / 2);
      }
    }
  }

  Foe spawn(int type, double px, double py, {FoeKind? kind}) {
    final k = kind ?? kFoes[world][type];
    final up = run.master ? kFoeUpgrades[k]! : FoeUpgrade.none;
    final f = Foe(type, k, px, py, _strength[k]! * (1 + world * 0.12) * (hard ? 1.3 : 1) * up.strength, up: up);
    foes.add(f);
    return f;
  }

  void _moveBlocks() {
    for (final b in blocks.toList()) {
      b.y += kScroll * kStep;
      if ((b.x - x).abs() < 9 + shipHalf && (b.y - y).abs() < 9 + shipHalf) hurt();
    }
    blocks.removeWhere((b) => b.y > kSkyH + 12 || b.hp <= 0);
  }

  void _breakRock(Block b) {
    b.hp = 0;
    _rocks++;
    score += 5 * multiplier;
    puff(b.x, b.y, 3, sfx: Sfx.pop);
    if (rng.nextInt(4) == 0) items.add(Item(Loot.bit, b.x, b.y));
  }

  // --- creatures --------------------------------------------------------------------

  void _moveFoes() {
    for (final f in foes.toList()) {
      f.timer++;
      if (f.flash > 0) f.flash--;
      if (f.big) {
        _moveMidBoss(f);
      } else {
        _moveFoe(f);
      }
      if ((f.x - x).abs() < f.half - 1 + shipHalf && (f.y - y).abs() < f.half - 1 + shipHalf) {
        if (safeSteps == 0) damage(f, 6);
        hurt();
      }
    }
    for (final f in foes) {
      if (!f.big && f.y > kSkyH + 14) _missed++;
    }
    foes.removeWhere((f) => !f.big && (f.y > kSkyH + 14 || f.x < -30 || f.x > kSkyW + 30 || f.y < -40));
  }

  void _moveFoe(Foe f) {
    final t = f.timer;
    final up = f.up;
    final v = up.speed;
    switch (f.kind) {
      case FoeKind.dart:
        f.y += (74 + world * 5) * v * kStep;
      case FoeKind.weave:
        f
          ..y += 50 * v * kStep
          ..x = (f.startX + math.sin(t / 24) * 26).clamp(8, 172);
        if ((t == f.wait(70) || up.shots > 0 && t == f.wait(70) * 2) && f.y < y - 60) _aim(f.x, f.y);
      case FoeKind.swoop:
        if (f.y < 90 && f.vy == 0) {
          f.y += 80 * v * kStep;
        } else {
          if (f.vy == 0) {
            f
              ..vy = 80
              ..vx = (x - f.x).sign * 6;
          }
          f
            ..vx += f.vx.sign * 1.6 * v
            ..x += f.vx * kStep
            ..y += f.vy * kStep;
        }
      case FoeKind.turret:
        f.y += kScroll * kStep;
        if (t % f.wait(95) == f.wait(60) && f.y < y - 40) _aim(f.x, f.y);
      case FoeKind.ring:
        if (t < 90) {
          f.y += 62 * kStep;
        } else if (t > 210) {
          f.y -= 70 * kStep;
        }
        if (t == f.wait(130)) ring(f.x, f.y, 8 + up.shots, 0.2);
        if (t == f.wait(185)) ring(f.x, f.y, 8 + up.shots, 0.6);
      case FoeKind.bomber:
        f.y += 30 * v * kStep;
        if (t % f.wait(120) == f.wait(80) && f.y < y - 50) {
          for (final a in const [-0.4, 0.0, 0.4]) {
            _aim(f.x, f.y, turn: a);
          }
        }
      case FoeKind.seeker:
        final fall = (46.0 + world * 2) * v;
        if (f.y < y - 20) {
          f.vx = f.vx * 0.96 + (x - f.x).clamp(-60.0, 60.0) * 0.04;
        }
        f
          ..x += f.vx * kStep
          ..y += fall * kStep;
      case FoeKind.mine:
        f.y += (kScroll + 6) * kStep;
        if (t == f.wait(260)) _burst(f);
    }
  }

  void _burst(Foe f) {
    f.hp = 0;
    foes.remove(f);
    puff(f.x, f.y, 6, count: 12, sfx: Sfx.pop);
    if (f.y < y - 24) ring(f.x, f.y, 4 + f.up.shots, math.pi / 4);
  }

  void _moveMidBoss(Foe f) {
    final t = f.timer;
    if (f.y < 66) f.y += 50 * kStep;
    f.x = 90 + math.sin(t / 70) * 48;
    if (t < 110) return;
    final beat = (t - 110) % 330;
    if (beat < 90 && beat % 30 == 0) _aim(f.x, f.y + 10);
    if (beat == 150 || beat == 180) ring(f.x, f.y, 10, beat / 100);
    if (beat == 250) {
      for (var i = -2; i <= 2; i++) {
        shoot(f.x, f.y + 10, math.pi / 2 + i * 0.32);
      }
    }
    // A Master captain adds a second fan through the gaps of the first.
    if (run.master && beat == 285) {
      for (var i = -2; i < 2; i++) {
        shoot(f.x, f.y + 10, math.pi / 2 + (i + 0.5) * 0.32);
      }
    }
  }

  void shoot(double px, double py, double angle, {double speed = 1, double size = 5}) =>
      pellets.add(Pellet(px, py, math.cos(angle) * pace * speed, math.sin(angle) * pace * speed, size: size));

  void _aim(double px, double py, {double turn = 0}) {
    shoot(px, py, math.atan2(y - py, x - px) + turn);
    cue(Sfx.pop);
  }

  void ring(double px, double py, int n, double phase, {double speed = 0.85}) {
    for (var i = 0; i < n; i++) {
      shoot(px, py, phase + i * 2 * math.pi / n, speed: speed);
    }
    cue(Sfx.pop);
  }

  void damage(Foe f, double n) {
    if (f.hp <= 0) return;
    f
      ..hp -= n
      ..flash = 5;
    if (f.hp > 0) return;
    _beaten++;
    chain++;
    _chainLeft = 200;
    final worth = f.big ? 400 : 10 + _strength[f.kind]! * 4;
    score += worth * multiplier;
    if (f.kind == FoeKind.mine && !f.big) {
      _burst(f);
    } else {
      foes.remove(f);
      puff(f.x, f.y, f.big ? 7 : 6, count: f.big ? 40 : 12, sfx: Sfx.pop, shake: f.big ? 4 : 0, freeze: f.big ? 8 : 2);
      // The second round answers back.
      if (hard && !f.big && f.y < y - 70) _aim(f.x, f.y);
    }
    if (f.big) {
      midBoss = null;
      if (run.options['to'] == 2) won = true;
      pellets.clear();
      items
        ..add(Item(Loot.capsule, f.x, f.y))
        ..add(Item(Loot.heart, f.x + 24, f.y));
    } else if (chain % 3 == 0) {
      items.add(Item(Loot.bit, f.x, f.y));
    }
  }

  // --- shots ------------------------------------------------------------------------------

  void _moveShots() {
    for (final s in shots) {
      if (s.weapon == Weapon.homing && s.power > 1.5) {
        // Turns to the nearest creature.
        var best = double.infinity;
        var tx = s.x;
        var ty = -50.0;
        for (final (ex, ey) in [for (final f in foes) (f.x, f.y), ...?fight?.targets]) {
          final d = (ex - s.x) * (ex - s.x) + (ey - s.y) * (ey - s.y);
          if (d < best && ey > 0) {
            best = d;
            tx = ex;
            ty = ey;
          }
        }
        final a = math.atan2(ty - s.y, tx - s.x);
        s
          ..vx += (math.cos(a) * 260 - s.vx) * 0.12
          ..vy += (math.sin(a) * 260 - s.vy) * 0.12;
      }
      s
        ..x += s.vx * kStep
        ..y += s.vy * kStep;
      final pierce = s.weapon == Weapon.laser;
      for (final b in blocks) {
        if ((b.x - s.x).abs() > 11 || (b.y - s.y).abs() > 12 || b.hp <= 0) continue;
        if (!b.solid) {
          b.hp -= s.power;
          if (b.hp <= 0) _breakRock(b);
        }
        s.gone = true;
        break;
      }
      if (s.gone) continue;
      for (final f in foes.toList()) {
        if ((f.x - s.x).abs() > f.half + 2 || (f.y - s.y).abs() > f.half + 4 || f.y < -4) continue;
        if (pierce && !s.through.add(f)) continue;
        damage(f, s.power);
        if (!pierce) {
          s.gone = true;
          break;
        }
      }
      if (!s.gone && (fight?.struck(s) ?? false)) s.gone = true;
    }
    shots.removeWhere((s) => s.gone || s.y < -12 || s.y > kSkyH + 10 || s.x < -10 || s.x > kSkyW + 10);
  }

  void _movePellets() {
    for (final p in pellets.toList()) {
      p
        ..x += p.vx * kStep
        ..y += p.vy * kStep
        ..age += 1;
      if (p.returns && p.y > kSkyH - 12) {
        p
          ..returns = false
          ..vy = -p.vy;
      }
      if (p.age == p.splitAt) {
        pellets.remove(p);
        for (final a in const [-0.5, 0.0, 0.5]) {
          shoot(p.x, p.y, math.pi / 2 + a);
        }
        cue(Sfx.pop);
        continue;
      }
      final reach = p.size / 2 + shipHalf - 0.5;
      if ((p.x - x).abs() < reach && (p.y - y).abs() < reach) hurt();
    }
    pellets.removeWhere((p) => p.x < -8 || p.x > kSkyW + 8 || p.y < -30 || p.y > kSkyH + 8);
  }

  Weapon capsule(Item i) => Weapon.values[i.age ~/ 80 % 3];

  void _moveItems() {
    for (final i in items.toList()) {
      i
        ..age += 1
        ..y += (i.loot == Loot.parcel ? kScroll : 32) * kStep;
      final dx = x - i.x;
      final dy = y - i.y;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d < 34 && i.loot != Loot.capsule && d > 1) {
        // Comes to a ship that is near.
        i
          ..x += dx / d * 1.6
          ..y += dy / d * 1.6;
      }
      if (d > 13) continue;
      final w = capsule(i);
      i.age = -1;
      switch (i.loot) {
        case Loot.parcel:
          secrets |= 1 << i.secret;
          score += 200;
          puff(x, y - 8, 14, count: 20, sfx: Sfx.star, freeze: 5);
          say(x, y - 18, 'PARCEL!', color: 7);
        case Loot.capsule:
          _capsules++;
          if (w == weapon) {
            power = math.min(4, power + 1);
          } else {
            weapon = w;
            power = math.max(power, 2);
          }
          puff(x, y, 7, count: 12, sfx: Sfx.levelUp);
          say(x, y - 14, '${w.name.toUpperCase()} $power', color: 7);
        case Loot.heart:
          _hearts = math.min(maxHearts, _hearts + 1);
          puff(x, y, 5, sfx: Sfx.chime3);
        case Loot.bomb:
          bombs = math.min(4, bombs + 1);
          puff(x, y, 11, sfx: Sfx.chime3);
        case Loot.bit:
          chain += 2;
          _chainLeft = 200;
          score += 10 * multiplier;
          cue(Sfx.chime2);
      }
    }
    items.removeWhere((i) => i.age < 0 || i.y > kSkyH + 12);
  }

  // --- trouble ------------------------------------------------------------------------------

  void hurt() {
    if (safeSteps > 0 || won || _leaving > 0) return;
    hits++;
    _hearts--;
    safeSteps = mercy(90);
    chain ~/= 2;
    power = math.max(1, power - 1);
    puff(x, y, 5, count: 16, sfx: Sfx.fail, shake: 3, freeze: 6);
    // Room to breathe.
    pellets.removeWhere((p) => (p.x - x).abs() < 40 && (p.y - y).abs() < 40);
    if (_hearts > 0) return;
    if (endless) {
      won = true;
      return;
    }
    falls++;
    _hearts = maxHearts;
    bombs = math.max(bombs, 2);
    power = math.max(power, 2);
    foes.clear();
    blocks.clear();
    items.clear();
    pellets.clear();
    shots.clear();
    fight = null;
    midBoss = null;
    row = _checkRow;
    _toNext = kCell * 3;
    x = 90;
    y = 250;
    safeSteps = mercy(120);
  }

  void bossBeaten() {
    fight = null;
    row = _rows.length;
    won = true;
  }

  /// Test hook: jumps to the boss.
  void toBoss() {
    row = _rows.length - 1;
    _toNext = 0;
    foes.clear();
  }
}
