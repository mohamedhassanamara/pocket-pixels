import 'dart:math' as math;

import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_level.dart';
import 'package:pocket_pixels/games/game_contract.dart';

enum Upgrade {
  sharp('SHARP TIPS', 'Arrows hit harder.', 3),
  quick('QUICK HANDS', 'Draw the bow faster.', 3),
  twin('TWIN ARROWS', 'One more arrow a shot.', 2),
  pierce('LONG ARROWS', 'Fly through one more foe.', 2),
  frost('FROSTY TIPS', 'Hits slow foes down.', 1),
  popcorn('POPCORN TIPS', 'Hits pop in a small area.', 2),
  mend('MEND GATE', 'Repair 4 gate points.', 9);

  Upgrade(this.label, this.blurb, this.max);

  final String label;
  final String blurb;
  final int max;
}

class Foe {
  bool active = false;
  FoeKind kind = FoeKind.slime;
  double x = 0;
  double y = 0;
  double baseX = 0;
  double age = 0;
  double hp = 0;
  double maxHp = 1;
  double slow = 0;
  double hurt = 0;
}

class Arrow {
  bool active = false;
  double x = 0;
  double y = 0;
  double dx = 0;
  double dy = 0;
  double damage = 0;
  int pierce = 0;

  /// Foes already hit, as pool indices (at most a few with pierce).
  final List<int> seen = List.filled(4, -1);
  int seenCount = 0;
}

/// A puff where a foe went poof or popcorn popped.
class Puff {
  double x = 0;
  double y = 0;
  double left = 0;
  bool big = false;
}

enum RangerMode { wave, pick, won, lost }

/// The whole defence. Pure Dart, allocation-free in [step].
class RangerWorld {
  RangerWorld(this.level, this.stats, {required int seed})
    : _rng = SeededRng(seed ^ 0x2f31),
      gateMax = level.gate + (level.fixedGate ? 0 : gateBonus(stats)) {
    gate = gateMax;
  }

  static const width = 180.0;
  static const gateY = 250.0;
  static const bowX = 90.0;
  static const bowY = 258.0;
  static const arrowSpeed = 300.0;
  static const reload = 0.18;

  /// Steepest angle away from straight up.
  static const maxAngle = 1.4;
  static const double _sub = 1 / 120;

  final RangerLevel level;
  final HeroStats stats;
  final SeededRng _rng;

  final int gateMax;
  late int gate;
  int wave = 0;
  double waveTime = 0;
  int _nextSpawn = 0;
  double elapsed = 0;
  RangerMode mode = RangerMode.wave;

  final List<Foe> foes = List.generate(48, (_) => Foe());
  final List<Arrow> arrows = List.generate(24, (_) => Arrow());
  final List<Puff> puffs = List.generate(24, (_) => Puff());
  int _nextPuff = 0;

  final Map<Upgrade, int> upgrades = {for (final u in Upgrade.values) u: 0};
  List<Upgrade> offers = const [];

  bool drawing = false;
  double drawTime = 0;
  double reloadLeft = 0;

  /// Radians from straight up, positive to the right.
  double aim = 0;

  int poofed = 0;
  int shots = 0;
  int landed = 0;

  // Events since the last clearEvents().
  int evHit = 0;
  int evPoof = 0;
  int evBite = 0;
  bool evShot = false;
  bool evWave = false;

  bool get over => mode == RangerMode.won || mode == RangerMode.lost;

  static int gateBonus(HeroStats s) => math.min(6, math.max(0, (s.hp - 11) ~/ 5) + math.max(0, (s.def - 3) ~/ 3));

  /// Full-draw damage of one arrow. Attack above 8 counts half.
  static double baseDamage(HeroStats s) => 6.0 + math.min(s.atk, 8) + math.max(0, s.atk - 8) * 0.5;

  double get damage => baseDamage(stats) * (1 + 0.35 * upgrades[Upgrade.sharp]!);

  /// Seconds to a full draw.
  double get fullDraw => (0.56 - math.min(stats.spd, 12) * 0.012) * math.pow(0.8, upgrades[Upgrade.quick]!);

  double get charge => drawing ? (drawTime / fullDraw).clamp(0.0, 1.0) : 0;

  int get foesLeft {
    var n = level.waves[wave].spawns.length - _nextSpawn;
    for (var i = 0; i < foes.length; i++) {
      if (foes[i].active) n++;
    }
    return n;
  }

  /// 0..1 over the whole level.
  double get progress {
    if (mode == RangerMode.won) return 1;
    final total = level.waves[wave].spawns.length;
    return (wave + (1 - foesLeft / total).clamp(0.0, 1.0)) / level.waves.length;
  }

  void clearEvents() {
    evHit = evPoof = evBite = 0;
    evShot = evWave = false;
  }

  /// Aims at the finger. Below the wall the drag works like a slingshot.
  void aimAt(double x, double y) {
    var dx = x - bowX;
    var up = bowY - y;
    if (y > gateY) {
      dx = -dx;
      up = -up;
    }
    if (dx.abs() < 2 && up.abs() < 2) return;
    aim = math.atan2(dx, math.max(up, 0.01)).clamp(-maxAngle, maxAngle);
  }

  void startDraw() {
    if (mode != RangerMode.wave) return;
    drawing = true;
    drawTime = 0;
  }

  void cancelDraw() => drawing = false;

  /// Lets go of the string. Weak draws fly slower and hit softer.
  bool release() {
    if (!drawing) return false;
    final c = charge;
    drawing = false;
    if (mode != RangerMode.wave || reloadLeft > 0) return false;
    reloadLeft = reload;
    shots++;
    evShot = true;
    final n = 1 + upgrades[Upgrade.twin]!;
    for (var i = 0; i < n; i++) {
      _launch(aim + (i - (n - 1) / 2) * 0.1, c, n);
    }
    return true;
  }

  void _launch(double angle, double c, int volley) {
    for (var i = 0; i < arrows.length; i++) {
      final a = arrows[i];
      if (a.active) continue;
      final v = arrowSpeed * (0.6 + 0.4 * c);
      a
        ..active = true
        ..x = bowX
        ..y = bowY
        ..dx = math.sin(angle) * v
        ..dy = -math.cos(angle) * v
        ..damage = damage * (0.35 + 0.65 * c) * (volley == 1 ? 1 : 0.8)
        ..pierce = upgrades[Upgrade.pierce]!
        ..seenCount = 0;
      return;
    }
  }

  void step(double dt) {
    var left = dt;
    while (left > 1e-9 && mode == RangerMode.wave) {
      final s = math.min(left, _sub);
      left -= s;
      _tick(s);
    }
    for (var i = 0; i < puffs.length; i++) {
      if (puffs[i].left > 0) puffs[i].left -= dt;
    }
  }

  void _tick(double dt) {
    elapsed += dt;
    waveTime += dt;
    if (reloadLeft > 0) reloadLeft -= dt;
    if (drawing) drawTime += dt;
    final w = level.waves[wave];
    while (_nextSpawn < w.spawns.length && w.spawns[_nextSpawn].at <= waveTime) {
      final s = w.spawns[_nextSpawn++];
      _spawn(s.kind, s.x, -12, w.hpScale);
    }
    _moveFoes(dt);
    _moveArrows(dt);
    if (mode == RangerMode.wave && _nextSpawn == w.spawns.length && foesLeft == 0) _endWave();
  }

  void _spawn(FoeKind kind, double x, double y, double scale) {
    for (var i = 0; i < foes.length; i++) {
      final f = foes[i];
      if (f.active) continue;
      f
        ..active = true
        ..kind = kind
        ..x = x
        ..baseX = x
        ..y = y
        ..age = 0
        ..hp = kind.hp * scale
        ..maxHp = kind.hp * scale
        ..slow = 0
        ..hurt = 0;
      return;
    }
  }

  void _moveFoes(double dt) {
    for (var i = 0; i < foes.length; i++) {
      final f = foes[i];
      if (!f.active) continue;
      final slowed = f.slow > 0;
      if (slowed) f.slow -= dt;
      if (f.hurt > 0) f.hurt -= dt;
      final t = slowed ? dt * 0.5 : dt;
      f
        ..age += t
        ..y += f.kind.speed * t;
      if (f.kind == FoeKind.bat) {
        f.x = (f.baseX + math.sin(f.age * 2.2) * 18).clamp(10, width - 10);
      }
      if (f.y >= gateY - f.kind.radius) {
        f.active = false;
        _puff(f.x, f.y, big: false);
        evBite++;
        gate = math.max(0, gate - f.kind.bite);
        if (gate == 0) {
          mode = RangerMode.lost;
          drawing = false;
          return;
        }
      }
    }
  }

  void _moveArrows(double dt) {
    for (var i = 0; i < arrows.length; i++) {
      final a = arrows[i];
      if (!a.active) continue;
      a
        ..x += a.dx * dt
        ..y += a.dy * dt;
      if (a.y < -8 || a.x < -8 || a.x > width + 8) {
        a.active = false;
        continue;
      }
      for (var j = 0; j < foes.length && a.active; j++) {
        final f = foes[j];
        if (!f.active || f.y < -6) continue;
        final r = f.kind.radius + 2;
        final dx = f.x - a.x;
        final dy = f.y - a.y;
        if (dx * dx + dy * dy > r * r || _alreadyHit(a, j)) continue;
        _hit(a, j);
      }
    }
  }

  bool _alreadyHit(Arrow a, int foe) {
    for (var k = 0; k < a.seenCount; k++) {
      if (a.seen[k] == foe) return true;
    }
    return false;
  }

  void _hit(Arrow a, int j) {
    final f = foes[j];
    landed++;
    evHit++;
    _damage(f, a.damage);
    final pop = upgrades[Upgrade.popcorn]!;
    if (pop > 0) {
      _puff(a.x, a.y, big: true);
      final r = 16.0 + pop * 8;
      for (var k = 0; k < foes.length; k++) {
        final o = foes[k];
        if (k == j || !o.active) continue;
        final dx = o.x - f.x;
        final dy = o.y - f.y;
        if (dx * dx + dy * dy <= r * r) _damage(o, a.damage * 0.5);
      }
    }
    if (a.seenCount >= a.pierce) {
      a.active = false;
    } else {
      a.seen[a.seenCount++] = j;
    }
  }

  void _damage(Foe f, double amount) {
    f
      ..hp -= amount
      ..hurt = 0.12;
    if (upgrades[Upgrade.frost]! > 0) f.slow = 1.6;
    if (f.hp > 0.01) return;
    f.active = false;
    poofed++;
    evPoof++;
    _puff(f.x, f.y, big: f.kind == FoeKind.ogre);
    if (f.kind == FoeKind.jelly) {
      final scale = level.waves[wave].hpScale;
      _spawn(FoeKind.jellyBit, math.max(10, f.x - 8), f.y, scale);
      _spawn(FoeKind.jellyBit, math.min(width - 10, f.x + 8), f.y, scale);
    }
  }

  void _puff(double x, double y, {required bool big}) {
    puffs[_nextPuff]
      ..x = x
      ..y = y
      ..big = big
      ..left = 0.35;
    _nextPuff = (_nextPuff + 1) % puffs.length;
  }

  void _endWave() {
    drawing = false;
    for (var i = 0; i < arrows.length; i++) {
      arrows[i].active = false;
    }
    evWave = true;
    if (wave == level.waves.length - 1) {
      mode = RangerMode.won;
      return;
    }
    mode = RangerMode.pick;
    final open = [
      for (final u in Upgrade.values)
        if (upgrades[u]! < u.max && (u != Upgrade.mend || gate < gateMax)) u,
    ];
    offers = _rng.sample(open, 3);
  }

  /// Takes offer [index] and starts the next wave.
  void pick(int index) {
    if (mode != RangerMode.pick || index < 0 || index >= offers.length) return;
    final u = offers[index];
    upgrades[u] = upgrades[u]! + 1;
    if (u == Upgrade.mend) gate = math.min(gateMax, gate + 4);
    offers = const [];
    wave++;
    waveTime = 0;
    _nextSpawn = 0;
    reloadLeft = 0;
    mode = RangerMode.wave;
  }

  int get stars => mode != RangerMode.won ? 0 : starsHigherBetter(gate / gateMax, 0.8, 0.4, 0);

  int get score => poofed * 20 + (mode == RangerMode.won ? 300 + (gate * 300 / gateMax).round() : 0);
}
