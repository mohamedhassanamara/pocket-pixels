/// Proves every piece and every level of Sky Ruins can be finished with all
/// gems, in two independent ways: a tile graph with a jump model taken from
/// the physics constants, and an explorer and bot that use the real physics.
library;

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_body.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_level.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_templates.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_world.dart';

const double _t = Tile.size;
const int _maxRise = 4;
const int _maxDrop = 8;

LevelConfig _config(int i) => LevelConfig.forLevel('sky_ruins', i);
SkyLevel _level(int i) => SkyRuinsGenerator.generate(_config(i));

/// Highest point of a double jump, in pixels.
double get _apex =>
    (SkyPhysics.jump * SkyPhysics.jump + SkyPhysics.doubleJump * SkyPhysics.doubleJump) / (2 * SkyPhysics.gravity);

/// Columns a double jump covers when it ends [rise] rows higher (or lower,
/// when negative): run speed times airtime, less half a tile for take-off
/// and landing.
int _maxCols(int rise) {
  final fall = _apex - rise * _t;
  final air = (SkyPhysics.jump + SkyPhysics.doubleJump) / SkyPhysics.gravity + math.sqrt(2 * fall / SkyPhysics.gravity);
  return (SkyPhysics.run * air / _t - 0.5).floor();
}

/// Places to stand: air above a floor.
class _Nodes {
  _Nodes(this.g) {
    for (var c = 0; c < g.cols; c++) {
      for (var r = 0; r < SkyGrid.rows - 1; r++) {
        if (g.at(c, r) == Tile.air && g.floor(c, r + 1)) all.add((c, r));
      }
    }
  }

  final SkyGrid g;
  final List<(int, int)> all = [];
}

bool _open(SkyGrid g, int c, int r) => c >= 0 && c < g.cols && !g.solid(c, r) && g.at(c, r) != Tile.spike;

/// Whether an up-across-down path of open tiles joins the two tiles.
bool _jumps(SkyGrid g, (int, int) a, (int, int) b) {
  final (ac, ar) = a;
  final (bc, br) = b;
  final rise = ar - br;
  if (rise > _maxRise || rise < -_maxDrop || (ac - bc).abs() > _maxCols(rise)) return false;
  final step = bc >= ac ? 1 : -1;
  for (var top = math.min(ar, br); top >= ar - _maxRise; top--) {
    var ok = true;
    for (var r = ar; r >= top && ok; r--) {
      ok = _open(g, ac, r);
    }
    for (var c = ac; c != bc + step && ok; c += step) {
      ok = _open(g, c, top);
    }
    for (var r = top; r <= br && ok; r++) {
      // Coming down, ledges on the way would catch the hero.
      ok = _open(g, bc, r) && (r == br || g.at(bc, r) != Tile.ledge || r < top);
    }
    if (ok) return true;
  }
  return false;
}

Set<(int, int)> _flood(SkyGrid g, (int, int) from) {
  final nodes = _Nodes(g).all;
  final seen = {from};
  final queue = [from];
  while (queue.isNotEmpty) {
    final n = queue.removeLast();
    for (final m in nodes) {
      if (!seen.contains(m) && _jumps(g, n, m)) {
        seen.add(m);
        queue.add(m);
      }
    }
  }
  return seen;
}

void _expectGraphReaches(SkyLevel l, String name) {
  const start = (SkyLevel.startCol, SkyGrid.groundRow - 1);
  final exit = (l.exitCol, SkyGrid.groundRow - 1);
  final ahead = _flood(l.grid, start);
  expect(ahead.contains(exit), isTrue, reason: '$name: exit');
  // Walking back for a missed gem works too, so a locked exit is no dead end.
  final back = _flood(l.grid, exit);
  expect(back.contains(start), isTrue, reason: '$name: way back');
  for (final gem in l.gems) {
    for (final from in [ahead, back]) {
      expect(from.any((n) => _jumps(l.grid, n, (gem.col, gem.row))), isTrue, reason: '$name: ${gem.col},${gem.row}');
    }
  }
}

/// One way to move: a walk of a tile, or a jump with steering.
class _Move {
  const _Move(this.dir, {this.jump = false, this.second = -1, this.steerFrom = 0, this.steerTo = 9});

  final int dir;
  final bool jump;

  /// Time of the double jump, or -1.
  final double second;
  final double steerFrom;
  final double steerTo;

  static final List<_Move> all = [
    for (final dir in [-1, 1]) ...[
      _Move(dir),
      for (final second in [-1.0, 0.32, 0.5])
        for (final from in [0.0, 0.3])
          for (final to in [0.22, 0.45, 0.75, 9.0])
            if (to > from) _Move(dir, jump: true, second: second, steerFrom: from, steerTo: to),
    ],
    const _Move(0, jump: true),
    const _Move(0, jump: true, second: 0.32),
  ];
}

class _Edge {
  _Edge(this.move, this.to, this.time, this.gems);

  final _Move move;
  final (int, int) to;
  final double time;
  final Set<int> gems;
}

/// Drives a body through a move, one fixed step at a time.
class _Driver {
  _Driver(this.move, SkyBody b) : _startCol = b.col, _startRow = b.row;

  final _Move move;
  final int _startCol;
  final int _startRow;
  double time = 0;
  bool _doubled = false;
  bool _left = false;

  int get dir => time >= move.steerFrom && time < move.steerTo ? move.dir : 0;

  void before(SkyBody b) {
    if (move.jump && time == 0) b.pressJump();
    if (move.second > 0 && !_doubled && time >= move.second) {
      _doubled = true;
      b.pressJump();
    }
  }

  /// Returns true when the move is over.
  bool after(SkyBody b) {
    time += SkyPhysics.dt;
    if (!b.grounded) _left = true;
    if (move.jump || _left) return b.grounded && time > 0.05;
    final center = (_startCol + move.dir + 0.5) * _t;
    return (b.centerX - center).abs() < 1 || b.row != _startRow || time > 1;
  }
}

/// Where a body on the ground may be said to stand, or null.
(int, int)? _standing(SkyGrid g, SkyBody b) {
  final r = (b.bottom / _t).round() - 1;
  if (g.floor(b.col, r + 1)) return (b.col, r);
  final other = b.centerX - b.col * _t < _t / 2 ? b.col - 1 : b.col + 1;
  return g.floor(other, r + 1) ? (other, r) : null;
}

/// Every move from every reachable place, tried with the real physics.
class _Explorer {
  _Explorer(this.level, {double runSpeed = SkyPhysics.run}) {
    _b.runSpeed = runSpeed;
    final queue = [(SkyLevel.startCol, SkyGrid.groundRow - 1)];
    edges[queue.first] = [];
    while (queue.isNotEmpty) {
      final n = queue.removeLast();
      final out = edges[n]!;
      for (final m in _Move.all) {
        final e = _try(n, m);
        if (e == null) continue;
        out.add(e);
        if (!edges.containsKey(e.to)) {
          edges[e.to] = [];
          queue.add(e.to);
        }
      }
    }
  }

  final SkyLevel level;
  final Map<(int, int), List<_Edge>> edges = {};
  final SkyBody _b = SkyBody();

  _Edge? _try((int, int) from, _Move m) {
    final g = level.grid;
    _b.place(from.$1, from.$2);
    final d = _Driver(m, _b);
    Set<int>? got;
    while (true) {
      d.before(_b);
      _b.step(g, SkyPhysics.dt, d.dir, jumpHeld: true);
      if (_b.y > SkyGrid.rows * _t || d.time > 4 || SkyWorld.touchesSpikes(g, _b)) return null;
      for (var i = _firstGem(_b.col - 1); i < level.gems.length && level.gems[i].col <= _b.col + 1; i++) {
        if (SkyWorld.touchesGem(_b, level.gems[i])) (got ??= {}).add(i);
      }
      if (d.after(_b)) break;
    }
    final to = _standing(g, _b);
    if (to == null || (to == from && got == null) || g.at(to.$1, to.$2) == Tile.spike) return null;
    return _Edge(m, to, d.time + 0.1, got ?? const {});
  }

  int _firstGem(int col) {
    var i = 0;
    while (i < level.gems.length && level.gems[i].col < col) {
      i++;
    }
    return i;
  }

  /// Seconds from every place until an edge that is `done`.
  Map<(int, int), double> timesTo(bool Function(_Edge) done) {
    final back = <(int, int), List<((int, int), double)>>{};
    final best = <(int, int), double>{};
    final open = <(int, int)>{};
    for (final MapEntry(key: n, value: out) in edges.entries) {
      for (final e in out) {
        back.putIfAbsent(e.to, () => []).add((n, e.time));
        if (done(e) && e.time < (best[n] ?? double.infinity)) {
          best[n] = e.time;
          open.add(n);
        }
      }
    }
    while (open.isNotEmpty) {
      final n = open.first;
      open.remove(n);
      for (final (m, t) in back[n] ?? const <((int, int), double)>[]) {
        final total = best[n]! + t;
        if (total < (best[m] ?? double.infinity) - 1e-9) {
          best[m] = total;
          open.add(m);
        }
      }
    }
    return best;
  }
}

/// Plays a [SkyWorld] move by move, looking ahead for grumblestones.
class _Bot {
  _Bot(this.world, this.map);

  final SkyWorld world;
  final _Explorer map;

  int _goal = -2;
  Map<(int, int), double> _times = {};
  _Driver? _driver;
  double _wait = 0;

  /// Next gem from left to right, then the exit (-1).
  void _aim() {
    final next = world.gemTaken.indexOf(false);
    if (next == _goal) return;
    _goal = next;
    final exit = (world.level.exitCol, SkyGrid.groundRow - 1);
    _times = map.timesTo(next < 0 ? (e) => e.to == exit : (e) => e.gems.contains(next));
  }

  bool _leads(_Edge e) => _goal < 0 ? e.to == (world.level.exitCol, SkyGrid.groundRow - 1) : e.gems.contains(_goal);

  double _cost(_Edge e) => e.time + (_leads(e) ? 0 : (_times[e.to] ?? 1e6));

  /// Rehearses [e] from exactly where the hero stands: it must land where
  /// expected and not run into a grumblestone (landing on one is fine).
  bool _works(_Edge e) {
    final b = SkyBody()..runSpeed = world.body.runSpeed;
    b
      ..place(0, 0)
      ..x = world.body.x
      ..y = world.body.y
      ..vx = world.body.vx;
    final near = [
      for (final f in world.foes)
        if (f.alive && (f.x - b.x).abs() < 130) Grumble(f.spot, f.vx)..x = f.x,
    ];
    final d = _Driver(e.move, b);
    var over = false;
    for (var t = 0.0; t < e.time + 0.25 || !over; t += SkyPhysics.dt) {
      if (!over) {
        d.before(b);
        b.step(world.level.grid, SkyPhysics.dt, d.dir, jumpHeld: true);
        if (b.y > SkyGrid.rows * _t || SkyWorld.touchesSpikes(world.level.grid, b)) return false;
        over = d.after(b);
      } else {
        b.step(world.level.grid, SkyPhysics.dt, b.grounded ? _toCenter(b) : 0, jumpHeld: true);
      }
      for (final f in near) {
        f.step(SkyPhysics.dt);
        if (b.x < f.x + Grumble.w + 1 && b.x + SkyPhysics.heroW > f.x - 1 && b.bottom > f.y && b.y < f.y + Grumble.h) {
          return b.vy > 0 && b.bottom <= f.y + 4;
        }
      }
    }
    return b.grounded && _standing(world.level.grid, b) == e.to;
  }

  /// Steering that brings a standing body to the middle of its tile.
  int _toCenter(SkyBody b) {
    final n = _standing(world.level.grid, b);
    if (n == null) return 0;
    final off = (n.$1 + 0.5) * _t - b.centerX;
    return off.abs() <= 1.2 ? 0 : off.sign.toInt();
  }

  void tick() {
    final b = world.body;
    var d = _driver;
    if (d == null) {
      world.dir = 0;
      if (b.grounded && _wait <= 0) {
        final n = _standing(world.level.grid, b)!;
        world.dir = _toCenter(b);
        if (world.dir == 0 && b.vx.abs() < 8) {
          _aim();
          final out = [...?map.edges[n]]..sort((p, q) => _cost(p).compareTo(_cost(q)));
          for (final e in out.take(12)) {
            if (_cost(e) > 1e5 || !_works(e)) continue;
            d = _driver = _Driver(e.move, b);
            break;
          }
          if (d == null) _wait = 0.1;
        }
      }
      _wait -= SkyPhysics.dt;
    }
    if (d != null) {
      d.before(b);
      world.dir = d.dir;
    }
    world
      ..jumpHeld = true
      ..tick();
    if (d != null && (world.evHurt || d.after(b))) _driver = null;
    world.clearEvents();
  }

  void run() {
    while (world.mode == SkyMode.playing) {
      tick();
    }
  }
}

void main() {
  test('the real physics makes every jump the graph allows', () {
    for (var rise = _maxRise; rise >= -_maxDrop; rise--) {
      final cols = _maxCols(rise);
      expect(cols, greaterThanOrEqualTo(4), reason: 'rise $rise');
      for (final dir in [1, -1]) {
        // Two single-tile pillars, no run-up.
        final g = SkyGrid(30);
        const from = 14;
        const row = 9;
        g
          ..set(from, row + 1, Tile.stone)
          ..set(from + dir * cols, row + 1 - rise, Tile.stone);
        var landed = false;
        for (var second = 0.2; second < 0.7 && !landed; second += 0.02) {
          final b = SkyBody()..place(from, row);
          final d = _Driver(_Move(dir, jump: true, second: second), b);
          while (b.y < SkyGrid.rows * _t) {
            d.before(b);
            b.step(g, SkyPhysics.dt, d.dir, jumpHeld: true);
            if (d.after(b)) {
              landed = b.col == from + dir * cols || _standing(g, b) == (from + dir * cols, row - rise);
              break;
            }
          }
        }
        expect(landed, isTrue, reason: 'rise $rise cols $cols dir $dir');
      }
    }
  });

  test('jump heights match the constants, and five rows are too high', () {
    final g = SkyGrid(10)..set(5, 19, Tile.stone);
    final b = SkyBody()..place(5, 18);
    final y0 = b.y;
    var top = y0;
    b.pressJump();
    for (var i = 0; i < 200; i++) {
      if (i == 40) b.pressJump();
      b.step(g, SkyPhysics.dt, 0, jumpHeld: true);
      top = math.min(top, b.y);
    }
    expect(y0 - top, greaterThan(_maxRise * _t));
    expect(y0 - top, closeTo(_apex, 3));
    expect(_apex, inInclusiveRange(_maxRise * _t + 8, (_maxRise + 2) * _t));
  });

  for (final t in ruinTemplates) {
    test('piece "${t.id}" can be crossed both ways with every gem', () {
      for (final mirrored in [false, true]) {
        final l = SkyRuinsGenerator.build([(t, mirrored)]);
        _expectGraphReaches(l, '${t.id} $mirrored');
        final map = _Explorer(l);
        expect(map.edges.keys, contains((l.exitCol, SkyGrid.groundRow - 1)));
        final got = {for (final out in map.edges.values) ...out.expand((e) => e.gems)};
        expect(got.length, l.gems.length, reason: '${t.id}: real physics gems');
      }
    });
  }

  test('all 30 joined levels: exit, way back and every gem in the graph', () {
    for (var i = 0; i < 30; i++) {
      _expectGraphReaches(_level(i), 'level ${i + 1}');
    }
  });

  test('a bot takes every gem and exits all 30 levels with the real physics', () {
    final log = StringBuffer();
    for (var i = 0; i < 30; i++) {
      final l = _level(i);
      final w = SkyWorld(l, HeroContext.starter(HeroClass.values[i % 3]).stats);
      final map = _Explorer(l, runSpeed: w.body.runSpeed);
      final quick = map.timesTo((e) => e.to == (l.exitCol, SkyGrid.groundRow - 1));
      _Bot(w, map).run();
      final straight = quick[(SkyLevel.startCol, SkyGrid.groundRow - 1)]!;
      log.write('L${i + 1}:${w.elapsed.round()}s(${straight.round()}) h${w.hearts} s${w.stomps}  ');
      expect(w.mode, SkyMode.won, reason: 'level ${i + 1} gems ${w.gems}/${l.gems.length}\n$log');
      expect(w.gems, l.gems.length);
      expect(w.stars, 3);
      expect(w.elapsed, inInclusiveRange(30, 150), reason: '$log');
    }
  });

  test('every story mission can be won by a starter hero', () {
    for (final p in StoryData.places.where((p) => p.node.gameId == 'sky_ruins')) {
      final l = SkyRuinsGenerator.generate(p.node.config);
      final w = SkyWorld(l, HeroContext.starter().stats);
      _Bot(w, _Explorer(l, runSpeed: w.body.runSpeed)).run();
      expect(w.mode, SkyMode.won, reason: p.id);
      expect(w.elapsed, lessThan(200), reason: p.id);
    }
  });
}
