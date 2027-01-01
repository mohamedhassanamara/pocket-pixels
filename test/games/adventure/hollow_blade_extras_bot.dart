import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:pocket_pixels/games/adventure/hollow_blade/blade_boss.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_map.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

typedef Pads = Iterable<StagePad>;
typedef Spot = (int, int);

const int kSword = 1;
const int kShieldButton = 2;
const int kDashButton = 4;
const int kToolButton = 8;

StagePad press(int button, {int x = 0, int y = 0}) =>
    StagePad(x: x.toDouble(), y: y.toDouble(), held: button, pressed: button);

StagePad go(int x, int y) => StagePad(x: x.toDouble(), y: y.toDouble());

enum How { walk, cut, bomb, hook, leap }

class _Edge {
  const _Edge(this.from, this.to, this.dir, this.how, this.cost);

  final Spot from;
  final Spot to;
  final int dir;
  final How how;
  final int cost;
}

/// Plays a wing with nothing but the pad, in the real rules: finds its way by
/// the map, fetches keys, does the puzzles, fights and beats the boss.
class BladeBot {
  BladeBot(this.s, {this.shards = false, this.sword = true, this.dash = true, this.useTools = true, this.hunt = false});

  final BladeSim s;

  /// Fetches every shard on the way.
  final bool shards;
  final bool sword;
  final bool dash;
  final bool useTools;

  /// Beats every creature on the way.
  final bool hunt;
  final Map<BladeRoom, int> _tries = {};

  bool _own(Tool t) => useTools && s.tools.contains(t.index);
  Spot get _at => ((s.body.cx / kBladeTile).floor(), (s.body.cy / kBladeTile).floor());

  Pads play() sync* {
    while (!s.won && !s.failed) {
      final before = s.frame;
      if (s.fight != null) {
        yield* _boss();
      } else {
        yield* _next();
      }
      if (s.frame == before) yield StagePad.none;
    }
  }

  // --- where to -------------------------------------------------------------------

  bool _passes(Door d, int keys) =>
      d.isOpen ||
      switch (d.kind) {
        DoorKind.open => true,
        DoorKind.locked => keys > 0,
        DoorKind.cracked => _own(Tool.bombs),
        DoorKind.shut => true,
      };

  /// Doors to go through to the nearest room that passes [test].
  List<Door>? _way(bool Function(BladeRoom r) test, {int? keys}) {
    final from = <BladeRoom, Door?>{s.room: null};
    final queue = Queue.of([s.room]);
    while (queue.isNotEmpty) {
      final r = queue.removeFirst();
      if (test(r)) {
        final out = <Door>[];
        var at = r;
        for (var d = from[at]; d != null; d = from[at]) {
          out.insert(0, d);
          at = d.other(at);
        }
        return out;
      }
      for (final d in r.doors) {
        if (d == null || from.containsKey(d.other(r)) || !_passes(d, keys ?? s.keys)) continue;
        from[d.other(r)] = d;
        queue.add(d.other(r));
      }
    }
    return null;
  }

  bool _hasKey(BladeRoom r) => r.has('Kk');

  Pads _next() sync* {
    final room = s.room;
    if (room.has('t')) {
      yield* _bump(room.find('t').first);
      return;
    }
    if (s.hearts * 2 <= s.maxHearts) {
      final rest = room.find('+P').firstOrNull;
      if (rest != null && (room.has('+') || !identical(s.checkRoom, room))) {
        yield* _walkTo(rest);
        return;
      }
    }
    final prey = hunt && (_tries[room] ?? 0) < 12 ? _near(999) : null;
    if (prey != null) {
      _tries[room] = (_tries[room] ?? 0) + 1;
      yield* _duel(prey, 200);
      return;
    }
    List<Door>? way;
    if (shards) way = _way((r) => r.has('*'), keys: 0);
    way ??= _way((r) => 'XZ'.contains(r.letter));
    // Never spends a key without need: a lock on the way means keys first.
    way ??= _way(_hasKey, keys: 0) ?? _way(_hasKey);
    if (way == null) return;
    if (way.isEmpty) {
      if (shards && room.has('*')) {
        yield* _fetch(room.find('*').first);
        return;
      }
      if (room.has('X')) {
        yield* _walkTo(room.find('X').first);
        return;
      }
      if (room.has('K')) {
        yield* _walkTo(room.find('K').first);
        return;
      }
      if (room.has('k')) {
        if (!room.solved) {
          yield* _solve();
          return;
        }
        {
          yield* _bump(room.find('k').first);
          return;
        }
      }
      return;
    }
    final door = way.first;
    if (!door.isOpen && door.kind == DoorKind.shut) {
      if (identical(door.guard, room)) {
        yield* _solve();
        return;
      }
      return;
    }
    yield* _leave(room.doors.indexOf(door), door);
  }

  Pads _leave(int d, Door door) sync* {
    final room = s.room;
    final (gx, gy) = BladeRoom.gate(d);
    final (dx, dy) = kDirs[d];
    final inside = (gx - dx, gy - dy);
    if (!door.isOpen) {
      yield* _walkTo(inside);
      if (_at != inside || !identical(room, s.room)) return;
      if (door.kind == DoorKind.cracked) {
        yield* _blow(d);
      } else {
        for (var i = 0; i < 30 && !door.isOpen; i++) {
          yield go(dx, dy);
        }
      }
      return;
    }
    yield* _walkTo((gx, gy), through: true);
    for (var i = 0; i < 20 && identical(room, s.room) && _at == (gx, gy); i++) {
      yield go(dx, dy);
    }
  }

  /// Walks against a chest.
  Pads _bump(Spot t) sync* {
    final room = s.room;
    final glyph = s.at(t.$1, t.$2);
    yield* _follow((p) => _beside(p, t));
    if (!_beside(_at, t)) return;
    for (var i = 0; i < 30 && identical(room, s.room) && s.at(t.$1, t.$2) == glyph; i++) {
      yield go(t.$1 - _at.$1, t.$2 - _at.$2);
    }
  }

  bool _beside(Spot a, Spot b) => (a.$1 - b.$1).abs() + (a.$2 - b.$2).abs() == 1;

  Pads _fetch(Spot t) sync* {
    if (_plan((p) => p == t) != null) {
      if (_plan(_gate, from: t) != null) {
        yield* _walkTo(t);
      } else {
        // The hook leads there, but nothing leads back.
        yield* _shoot(t, Tool.boomerang, 7, 'x', () => s.at(t.$1, t.$2) != '*', edge: true);
      }
      return;
    }
    if (!s.room.solved && s.room.has('D')) {
      yield* _solve();
      return;
    }
    if (_own(Tool.boomerang)) yield* _shoot(t, Tool.boomerang, 5, 'x', () => s.at(t.$1, t.$2) != '*');
  }

  // --- the floor ----------------------------------------------------------------------

  bool _free(int x, int y) {
    if (x < 0 || y < 0 || x >= BladeRoom.w || y >= BladeRoom.h) return false;
    return !s.blocked(x, y) && !'~_^'.contains(s.at(x, y));
  }

  bool _gate(Spot p) => p.$1 == 0 || p.$2 == 0 || p.$1 == BladeRoom.w - 1 || p.$2 == BladeRoom.h - 1;

  Iterable<_Edge> _edges(Spot p) sync* {
    final (x, y) = p;
    for (var d = 0; d < 4; d++) {
      final (dx, dy) = kDirs[d];
      final n = (x + dx, y + dy);
      final g = s.at(n.$1, n.$2);
      if (_free(n.$1, n.$2)) {
        yield _Edge(p, n, d, How.walk, 2);
        continue;
      }
      if (g == 'o' && sword) yield _Edge(p, n, d, How.cut, 5);
      if (g == 'c' && _own(Tool.bombs)) yield _Edge(p, n, d, How.bomb, 24);
      if (_own(Tool.boots) && '~_'.contains(g)) {
        final far = (x + dx * 3, y + dy * 3);
        final mid = s.at(x + dx * 2, y + dy * 2);
        if (_free(far.$1, far.$2) && !_gate(far) && ('~_'.contains(mid) || _free(x + dx * 2, y + dy * 2))) {
          yield _Edge(p, far, d, How.leap, 6);
        }
      }
      if (_own(Tool.grapple) && '~_'.contains(g)) {
        for (var i = 2; i <= 8; i++) {
          final (tx, ty) = (x + dx * i, y + dy * i);
          final t = s.at(tx, ty);
          if (t == 'g') {
            if (_free(tx - dx, ty - dy)) yield _Edge(p, (tx - dx, ty - dy), d, How.hook, 8);
            break;
          }
          if ('#xcoBsht'.contains(t) || tx <= 0 || ty <= 0 || tx >= BladeRoom.w - 1 || ty >= BladeRoom.h - 1) break;
        }
      }
    }
  }

  List<_Edge>? _plan(bool Function(Spot p) goal, {Spot? from}) {
    final start = from ?? _at;
    final cost = {start: 0};
    final back = <Spot, _Edge>{};
    final open = SplayTreeMap<int, List<Spot>>()..[0] = [start];
    while (open.isNotEmpty) {
      final c = open.firstKey()!;
      final list = open[c]!;
      final p = list.removeLast();
      if (list.isEmpty) open.remove(c);
      if (cost[p]! < c) continue;
      if (goal(p)) {
        final out = <_Edge>[];
        for (var e = back[p]; e != null; e = back[e.from]) {
          out.add(e);
        }
        return out.reversed.toList();
      }
      for (final e in _edges(p)) {
        // Turning costs a little: straight lines can be dashed.
        final turn = back[p] != null && back[p]!.dir != e.dir ? 1 : 0;
        final n = c + e.cost * 2 + turn;
        if (n >= (cost[e.to] ?? 1 << 30)) continue;
        cost[e.to] = n;
        back[e.to] = e;
        (open[n] ??= []).add(e.to);
      }
    }
    return null;
  }

  Pads _walkTo(Spot goal, {bool through = false}) => _follow((p) => p == goal, through: through);

  /// Goes to the nearest place that passes [goal]; ends in the middle of it
  /// unless [through].
  Pads _follow(bool Function(Spot p) goal, {bool through = false, bool duel = true}) sync* {
    final room = s.room;
    for (var guard = 0; guard < 400; guard++) {
      final way = _plan(goal);
      if (way == null) return;
      if (way.isEmpty) {
        if (!through) yield* _centre();
        return;
      }
      final e = way.first;
      final (dx, dy) = kDirs[e.dir];
      switch (e.how) {
        case How.walk:
          var n = 0;
          while (n < way.length && way[n].dir == e.dir && way[n].how == How.walk) {
            n++;
          }
          final here = _at;
          for (var i = 0; i < 60 && _at == here && identical(room, s.room); i++) {
            if (duel && sword) {
              final foe = _near(23);
              if (foe != null) {
                yield* _duel(foe, 90);
                break;
              }
            }
            final off = dx != 0 ? (here.$2 + 0.5) * kBladeTile - s.body.cy : (here.$1 + 0.5) * kBladeTile - s.body.cx;
            if (off.abs() > 1.2) {
              yield dx != 0 ? go(0, off.sign.toInt()) : go(off.sign.toInt(), 0);
            } else if (dash && n >= 4 && s.dashWait == 0 && s.dash == 0) {
              yield press(kDashButton, x: dx, y: dy);
            } else {
              yield go(dx, dy);
            }
          }
        case How.cut:
          yield* _centre();
          yield* _face(e.dir);
          yield press(kSword);
          for (var i = 0; i < 16 && s.swing > 0; i++) {
            yield StagePad.none;
          }
        case How.bomb:
          yield* _blow(e.dir);
        case How.hook:
          yield* _centre();
          yield* _use(Tool.grapple, e.dir);
          for (var i = 0; i < 110 && s.hook != null; i++) {
            yield StagePad.none;
          }
        case How.leap:
          yield* _centre();
          yield* _use(Tool.boots, e.dir);
          for (var i = 0; i < 40 && s.leap > 0; i++) {
            yield StagePad.none;
          }
      }
      if (!identical(room, s.room) || s.fight != null || s.won) return;
    }
  }

  Pads _centre() sync* {
    final (x, y) = _at;
    final room = s.room;
    for (var i = 0; i < 30 && identical(room, s.room); i++) {
      final gx = (x + 0.5) * kBladeTile - s.body.cx;
      final gy = (y + 0.5) * kBladeTile - s.body.cy;
      if (gx.abs() < 1.2 && gy.abs() < 1.2) return;
      yield go(gx.abs() < 1.2 ? 0 : gx.sign.toInt(), gy.abs() < 1.2 ? 0 : gy.sign.toInt());
    }
  }

  Pads _face(int d) sync* {
    for (var i = 0; i < 24 && s.dir != d; i++) {
      yield go(kDirs[d].$1, kDirs[d].$2);
    }
  }

  Pads _hold(Tool t) sync* {
    for (var i = 0; i < 6 && s.tool != t; i++) {
      yield const StagePad(taps: [Offset(90, 246)]);
    }
  }

  Pads _use(Tool t, int d) sync* {
    yield* _hold(t);
    yield* _face(d);
    for (var i = 0; i < 20 && (s.dash > 0 || s.leap > 0); i++) {
      yield StagePad.none;
    }
    yield press(kToolButton);
  }

  /// Bombs what is ahead and keeps out of the blast.
  Pads _blow(int d) sync* {
    yield* _centre();
    yield* _use(Tool.bombs, d);
    if (s.bombs.isEmpty) return;
    final b = s.bombs.first;
    yield* _follow(
      (p) => ((p.$1 + 0.5) * kBladeTile - b.x).abs() > 26 || ((p.$2 + 0.5) * kBladeTile - b.y).abs() > 26,
      duel: false,
    );
    for (var i = 0; i < 70 && s.bombs.isNotEmpty; i++) {
      yield StagePad.none;
    }
  }

  /// Hits [t] from afar: stands in line with it, at most [range] tiles off.
  /// With [edge] it first goes as close to the water as the shield allows.
  Pads _shoot(Spot t, Tool tool, int range, String stops, bool Function() done, {bool edge = false}) sync* {
    int? dirTo(Spot p) {
      for (var d = 0; d < 4; d++) {
        final (dx, dy) = kDirs[d];
        for (var i = 1; i <= range; i++) {
          final q = (p.$1 + dx * i, p.$2 + dy * i);
          if (q == t) return d;
          if ('#cosgBhtm$stops'.contains(s.at(q.$1, q.$2))) break;
        }
      }
      return null;
    }

    yield* _follow((p) => !_gate(p) && dirTo(p) != null);
    final d = dirTo(_at);
    if (d == null) return;
    final foe = _near(40);
    if (foe != null && sword) {
      yield* _duel(foe, 90);
      return;
    }
    if (edge) {
      yield* _face(d);
      for (var i = 0; i < 24; i++) {
        yield StagePad(x: kDirs[d].$1.toDouble(), y: kDirs[d].$2.toDouble(), held: kShieldButton);
      }
    }
    yield* _use(tool, d);
    for (var i = 0; i < 80 && !done(); i++) {
      yield StagePad.none;
    }
  }

  // --- puzzles ------------------------------------------------------------------------

  Pads _solve() sync* {
    final room = s.room;
    if (!room.isPuzzle) {
      final foe = _near(999);
      if (foe != null) {
        yield* _duel(foe, 240);
        return;
      }
      return;
    }
    if (room.has('T') || room.has('B')) {
      final pushes = _pushes();
      if (pushes != null && pushes.isNotEmpty) {
        yield* _pushBlock(pushes.first);
        return;
      }
    }
    final left = [
      for (final t in room.find('smh'))
        if (!room.lit.contains(t)) t,
    ];
    if (left.isEmpty) return;
    var best = left.first;
    var bestCost = 1 << 30;
    for (final t in left) {
      final way = _plan((p) => _beside(p, t) || (s.at(t.$1, t.$2) != 'h' && (p.$1 == t.$1 || p.$2 == t.$2)));
      final cost = way?.fold<int>(0, (a, e) => a + e.cost) ?? (1 << 29);
      if (cost < bestCost) (best, bestCost) = (t, cost);
    }
    bool done() => room.lit.contains(best);
    final g = s.at(best.$1, best.$2);
    if (g == 'm') {
      yield* _shoot(best, Tool.rod, 12, '', done);
      return;
    }
    if (g == 's' && _own(Tool.boomerang)) {
      yield* _shoot(best, Tool.boomerang, 5, 'x', done);
      return;
    }
    yield* _follow((p) => _beside(p, best));
    if (!_beside(_at, best)) return;
    final d = kDirs.indexOf((best.$1 - _at.$1, best.$2 - _at.$2));
    if (g == 'h') {
      yield* _use(Tool.lantern, d);
    } else {
      yield* _face(d);
      yield press(kSword);
      for (var i = 0; i < 16; i++) {
        yield StagePad.none;
      }
    }
  }

  Pads _pushBlock((Spot, int) move) sync* {
    final room = s.room;
    final ((bx, by), d) = move;
    final (dx, dy) = kDirs[d];
    yield* _walkTo((bx - dx, by - dy));
    if (_at != (bx - dx, by - dy)) return;
    for (var i = 0; i < 40 && s.push == null && identical(room, s.room); i++) {
      yield go(dx, dy);
    }
    for (var i = 0; i < 20 && s.push != null && identical(room, s.room); i++) {
      yield go(dx, dy);
    }
  }

  /// The pushes that bring every block onto a plate.
  List<(Spot, int)>? _pushes() {
    final room = s.room;
    final plates = {
      for (var y = 0; y < BladeRoom.h; y++)
        for (var x = 0; x < BladeRoom.w; x++)
          if (_isPlate(x, y)) (x, y),
    };
    Set<Spot> flood(Set<Spot> boxes, Spot from) {
      final seen = {from};
      final queue = [from];
      for (var i = 0; i < queue.length; i++) {
        for (final (dx, dy) in kDirs) {
          final q = (queue[i].$1 + dx, queue[i].$2 + dy);
          if (_gate(q) || boxes.contains(q) || seen.contains(q)) continue;
          if (!_free(q.$1, q.$2) && s.at(q.$1, q.$2) != 'B') continue;
          seen.add(q);
          queue.add(q);
        }
      }
      return seen;
    }

    int id(Spot p) => p.$2 * 20 + p.$1;
    final start =
        '${room.letter}${s.run.master}${room.find('B').map(id)}${flood(room.find('B').toSet(), _at).map(id).reduce(math.min)}';
    if (_known.containsKey(start)) return _known[start];
    final seen = <String>{};
    final queue = Queue<(Set<Spot>, Spot, List<(Spot, int)>)>()..add((room.find('B').toSet(), _at, const []));
    while (queue.isNotEmpty && seen.length < 40000) {
      final (boxes, at, moves) = queue.removeFirst();
      if (plates.every(boxes.contains)) return _known[start] = moves;
      final area = flood(boxes, at);
      final key = '${boxes.map(id).toList()..sort()}${area.map(id).reduce(math.min)}';
      if (!seen.add(key)) continue;
      for (final b in boxes) {
        for (final (d, (dx, dy)) in kDirs.indexed) {
          final to = (b.$1 + dx, b.$2 + dy);
          if (!area.contains((b.$1 - dx, b.$2 - dy)) || boxes.contains(to) || _gate(to)) continue;
          final g = s.at(to.$1, to.$2);
          if (g != '.' && g != 'T' && g != 'B') continue;
          queue.add((
            {...boxes}
              ..remove(b)
              ..add(to),
            b,
            [...moves, (b, d)],
          ));
        }
      }
    }
    return null;
  }

  /// Pushes worked out before: runs are repeated many times.
  static final Map<String, List<(Spot, int)>> _known = {};

  bool _isPlate(int x, int y) => s.plates.contains((x, y));

  // --- fighting -------------------------------------------------------------------------

  Beast? _near(double reach) {
    Beast? best;
    var least = reach;
    for (final e in s.beasts) {
      if (e.hidden) continue;
      final d = _dist(e.body.cx, e.body.cy);
      if (d < least) (best, least) = (e, d);
    }
    return best;
  }

  double _dist(double x, double y) => math.sqrt((x - s.body.cx) * (x - s.body.cx) + (y - s.body.cy) * (y - s.body.cy));

  int _toward(double dx, double dy) => dx.abs() > dy.abs() ? (dx > 0 ? 1 : 3) : (dy > 0 ? 2 : 0);

  /// Fights one creature for up to [steps] steps.
  Pads _duel(Beast e, int steps) sync* {
    final room = s.room;
    final end = s.frame + steps;
    var last = -1;
    while (s.frame < end && s.beasts.contains(e) && identical(room, s.room) && s.fight == null) {
      if (s.frame == last) yield StagePad.none;
      last = s.frame;
      final dx = e.body.cx - s.body.cx;
      final dy = e.body.cy - s.body.cy;
      final d = math.max(dx.abs(), dy.abs());
      final side = math.min(dx.abs(), dy.abs());
      final half = e.body.w / 2;
      final way = _toward(dx, dy);
      // Shields and captains are stunned first.
      final shut = (e.kind == BeastKind.guard || e.captain) && e.stun == 0 && _own(Tool.boomerang);
      if (shut && d < 60 && side < 8 && s.thrown == null && s.swing == 0) {
        yield* _use(Tool.boomerang, way);
        continue;
      }
      if (e.hidden) {
        yield StagePad.none;
        continue;
      }
      final calm = !shut && (e.kind != BeastKind.hop || e.lift < 5);
      if (sword && calm && d < 13 + half && side < 6 + half) {
        if (s.dir != way) {
          yield go(kDirs[way].$1, kDirs[way].$2);
        } else if (s.swing == 0 && e.flash == 0) {
          yield press(kSword);
        } else {
          // Steps back between two blows.
          yield d < 9 + half ? _away(way) : StagePad.none;
        }
        continue;
      }
      final tile = ((e.body.cx / kBladeTile).floor(), (e.body.cy / kBladeTile).floor());
      final plan = _plan((p) => p == tile || _beside(p, tile));
      if (plan == null || (plan.isNotEmpty && plan.first.how != How.walk)) {
        if (plan == null) {
          yield StagePad.none;
        } else {
          yield* _follow((p) => p == plan.first.to, duel: false);
        }
        continue;
      }
      if (plan.length <= 1) {
        yield d < 10 + half
            ? go(-dx.sign.toInt(), -dy.sign.toInt())
            : go(dx.abs() > 3 ? dx.sign.toInt() : 0, dy.abs() > 3 ? dy.sign.toInt() : 0);
        continue;
      }
      yield* _step(plan);
    }
  }

  /// Backwards from a creature, but never out through the door: that would
  /// bring everybody back to life.
  StagePad _away(int way) {
    final (dx, dy) = (-kDirs[way].$1, -kDirs[way].$2);
    final x = s.body.cx + dx * 14;
    final y = s.body.cy + dy * 14;
    if (x > 16 && x < 164 && y > 16 && y < 140) return go(dx, dy);
    return dx != 0 ? go(0, s.body.cy < 78 ? 1 : -1) : go(s.body.cx < 90 ? 1 : -1, 0);
  }

  /// One step along a plan of plain steps.
  Pads _step(List<_Edge> way) sync* {
    final (dx, dy) = kDirs[way.first.dir];
    final (hx, hy) = _at;
    final off = dx != 0 ? (hy + 0.5) * kBladeTile - s.body.cy : (hx + 0.5) * kBladeTile - s.body.cx;
    yield off.abs() > 1.2 ? (dx != 0 ? go(0, off.sign.toInt()) : go(off.sign.toInt(), 0)) : go(dx, dy);
  }

  /// Steps to a point in the hall of the boss, straight.
  StagePad _drift(double x, double y, {double near = 2}) {
    final dx = x - s.body.cx;
    final dy = y - s.body.cy;
    return go(dx.abs() > near ? dx.sign.toInt() : 0, dy.abs() > near ? dy.sign.toInt() : 0);
  }

  int _thrownFor = -1;

  Pads _boss() sync* {
    while (s.fight != null && !s.won && !s.failed) {
      final b = s.fight!;
      if (b.mode == BladeMode.beaten) {
        yield StagePad.none;
        continue;
      }
      final dx = b.x - s.body.cx;
      final dy = b.y - s.body.cy;
      if (b.weak) {
        yield* _punish(b, dx, dy);
        continue;
      }
      final tool = b.plan.weakTo;
      final waits = b.mode == BladeMode.wait || b.mode == BladeMode.enter;
      if (!_own(tool) || tool == Tool.boots) {
        yield* _dodge(b);
        continue;
      }
      final (gx, gy) = b.goal;
      switch (tool) {
        case Tool.bombs:
          if (b.mode == BladeMode.wait && b.timer > 1 && s.bombs.isEmpty && _thrownFor != s.frame - b.timer) {
            // The fuse is longer than the warning: placed on the way there.
            if (_dist(gx, gy) < 30) {
              _thrownFor = s.frame - b.timer;
              yield* _use(Tool.bombs, _toward(gx - s.body.cx, gy - s.body.cy));
            } else {
              yield _drift(gx, gy + 20);
            }
          } else {
            yield* _dodge(b);
          }
        case Tool.lantern:
          if (b.mode == BladeMode.tell) {
            if (_dist(b.x, b.y) < 34 && math.min(dx.abs(), dy.abs()) < 15) {
              yield* _use(tool, _toward(dx, dy));
            } else {
              yield _drift(b.x, b.y);
            }
          } else if (waits) {
            yield _drift(gx, gy + 27);
          } else {
            yield* _dodge(b);
          }
        case _:
          if (b.mode == BladeMode.tell) {
            final lined = math.min(dx.abs(), dy.abs()) < 12;
            final busy = s.thrown != null || s.hook != null || s.bolts.any((o) => o.friendly);
            if (lined && !busy) {
              yield* _use(tool, _toward(dx, dy));
            } else if (busy) {
              yield StagePad.none;
            } else {
              yield dx.abs() < dy.abs() ? go(dx.sign.toInt(), 0) : go(0, dy.sign.toInt());
            }
          } else if (waits) {
            yield _drift(gx, math.min(gy + 34, 134));
          } else {
            yield* _dodge(b);
          }
      }
    }
  }

  Pads _punish(BladeBoss b, double dx, double dy) sync* {
    if (!sword) {
      final d = math.max(dx.abs(), dy.abs());
      final lined = math.min(dx.abs(), dy.abs()) < 12;
      final reach = switch (s.tool) {
        Tool.lantern => 30.0,
        Tool.bombs => 34.0,
        _ => 60.0,
      };
      final busy = s.thrown != null || s.hook != null || s.flame > 0 || s.bombs.isNotEmpty;
      if (lined && d < reach && !busy) {
        yield* _use(s.tool, _toward(dx, dy));
      } else if (d >= reach || !lined) {
        yield _drift(b.x, b.y);
      } else {
        yield StagePad.none;
      }
      return;
    }
    final far = math.max(dx.abs(), dy.abs()) > 24;
    final way = _toward(dx, dy);
    if (far && dash && s.dashWait == 0 && s.swing == 0 && math.max(dx.abs(), dy.abs()) > 62) {
      yield press(kDashButton, x: dx.abs() > 14 ? dx.sign.toInt() : 0, y: dy.abs() > 14 ? dy.sign.toInt() : 0);
    } else if (far) {
      yield go(dx.abs() > 8 ? dx.sign.toInt() : 0, dy.abs() > 8 ? dy.sign.toInt() : 0);
    } else if (s.dir != way && s.swing == 0) {
      yield go(kDirs[way].$1, kDirs[way].$2);
    } else {
      yield s.swing == 0 && b.flash == 0 ? press(kSword) : StagePad.none;
    }
  }

  /// Keeps its distance and steps out of the way of what comes.
  Pads _dodge(BladeBoss b) sync* {
    final x = s.body.cx;
    final y = s.body.cy;
    var bestScore = double.infinity;
    var best = StagePad.none;
    for (var dx = -1; dx <= 1; dx++) {
      for (var dy = -1; dy <= 1; dy++) {
        final n = dx != 0 && dy != 0 ? 0.707 : 1.0;
        var score = 0.0;
        for (var t = 4; t <= 32; t += 4) {
          final px = (x + dx * n * 1.1 * t).clamp(17.0, 163.0);
          final py = (y + dy * n * 1.1 * t).clamp(17.0, 139.0);
          score += _danger(b, px, py, t) * (40 - t);
        }
        // A quiet place: low in the middle.
        score += ((x + dx * 20 - 90).abs() + (y + dy * 20 - 112).abs()) * 0.02;
        if (score < bestScore) {
          bestScore = score;
          best = go(dx, dy);
        }
      }
    }
    // Rings and rows are dashed through.
    if (dash && s.dashWait == 0 && b.quakeR >= 0) {
      final gap = _dist(b.x, b.y) - b.quakeR;
      if (gap > 0 && gap < 14) {
        yield press(kDashButton, x: (b.x - x).sign.toInt(), y: (b.y - y).sign.toInt());
        return;
      }
    }
    yield best;
  }

  double _danger(BladeBoss b, double x, double y, int t) {
    var out = 0.0;
    for (final o in s.bolts) {
      if (o.friendly) continue;
      final dx = o.x + o.vx * t / 60 - x;
      final dy = o.y + o.vy * t / 60 - y;
      final d = math.max(dx.abs(), dy.abs());
      if (d < 11) out += 3;
    }
    final act = b.mode == BladeMode.act;
    final tell = b.mode == BladeMode.tell;
    for (final (mx, my) in b.marks) {
      final r = b.attack == BladeAttack.slam ? 24.0 : 14.0;
      if ((mx - x).abs() < r && (my - y).abs() < r) out += 2;
    }
    final c = b.cross;
    if (c != null && ((c.$1 - x).abs() < 12 || (c.$2 - y).abs() < 12)) out += 2;
    if (b.attack == BladeAttack.shelves && act) {
      final at = b.timer % BladeBoss.shelfBeat + t;
      final hot = at >= BladeBoss.shelfWarn && at < BladeBoss.shelfBeat;
      if (hot && b.onShelf(y)) out += 3;
      if (at >= BladeBoss.shelfBeat && !b.onShelf(y)) out += 0.5;
    }
    final d = math.max((b.x - x).abs(), (b.y - y).abs());
    if (act && b.attack == BladeAttack.tide && d < 46) out += 2;
    if (act && b.attack == BladeAttack.rush && d < 30) out += 3;
    if (tell && b.attack == BladeAttack.rush && (b.x - x).abs() > 20 && (b.y - y).abs() > 20) out -= 0.1;
    if (act && b.attack == BladeAttack.dig && d < 34) out += 2;
    if (act && d < 24) out += 2;
    return out;
  }
}

/// How a run went.
class BladeResult {
  BladeResult(this.sim, this.hitAt);

  final BladeSim sim;

  /// Frames at which the hero was hurt.
  final List<int> hitAt;

  @override
  String toString() {
    final s = sim;
    return '${s.won ? 'won' : 'lost'} ${s.time.toStringAsFixed(1)} s, ${s.hits} hits, ${s.falls} falls, '
        'room ${s.room.letter} ${s.fight?.bar} ${s.counts} rule broken ${s.ruleBroken}';
  }
}

/// A move put in place of what the bot would do.
class Fix {
  const Fix(this.at, this.steps, this.x, this.y, {required this.dash});

  final int at;
  final int steps;
  final int x;
  final int y;
  final bool dash;

  StagePad? pad(int frame) => frame < at || frame >= at + steps
      ? null
      : StagePad(
          x: x.toDouble(),
          y: y.toDouble(),
          held: dash ? kDashButton : 0,
          pressed: dash && frame == at ? kDashButton : 0,
        );
}

/// Drops sword and dash presses that cannot act in this very step. The game
/// would remember them for a moment, which helps thumbs but not a bot that
/// plans by the frame.
StagePad _atOnce(BladeSim s, StagePad p) {
  var pressed = p.pressed;
  if (s.hooked || s.swing > 1 || s.dash > 1 || s.leap > 1) pressed &= ~kSword;
  if (s.hooked || s.dashWait > 1 || s.leap > 0) pressed &= ~kDashButton;
  return StagePad(x: p.x, y: p.y, held: p.held, pressed: pressed, drag: p.drag, taps: p.taps, touching: p.touching);
}

typedef MakeBot = BladeBot Function(BladeSim s);

BladeResult playBlade(
  BladeSim Function() fresh,
  MakeBot bot, {
  List<Fix> fixes = const [],
  int maxSteps = 60 * 240,
  int? maxHits,
}) {
  final s = fresh();
  final pads = bot(s).play().iterator;
  final hitAt = <int>[];
  while (!s.won && !s.failed && s.frame < maxSteps) {
    StagePad? pad;
    for (final f in fixes) {
      pad ??= f.pad(s.frame);
    }
    if (pad == null) {
      if (!pads.moveNext()) break;
      pad = pads.current;
    }
    final before = s.hits;
    s
      ..advance(_atOnce(s, pad))
      ..cues.clear();
    if (s.hits > before) hitAt.add(s.frame);
    if (maxHits != null && s.hits > maxHits) break;
  }
  return BladeResult(s, hitAt);
}

/// Plays, and whenever the hero is hurt once too often goes back a moment and
/// tries another move there. The run that comes out is a plain list of pad
/// inputs in the real rules.
(BladeResult, List<Fix>) practise(
  BladeSim Function() fresh,
  MakeBot bot, {
  int maxHits = 0,
  int rounds = 60,
  int maxSteps = 60 * 240,
}) {
  var fixes = <Fix>[];
  var r = playBlade(fresh, bot, fixes: fixes, maxHits: maxHits, maxSteps: maxSteps);
  for (var n = 0; n < rounds && !r.sim.won; n++) {
    if (r.hitAt.length <= maxHits) break;
    final at = r.hitAt.last;
    List<Fix>? best;
    BladeResult? bestRun;
    var bestAt = at;
    search:
    for (final back in const [8, 16, 26, 38, 54, 74]) {
      final start = at - back;
      if (start < 1) continue;
      for (final steps in const [14, 26, 42]) {
        for (final dash in [if (bot(r.sim).dash) true, false]) {
          for (final (x, y) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)]) {
            if (dash && x == 0 && y == 0) continue;
            final next = [
              for (final f in fixes)
                if (f.at + f.steps <= start) f,
              Fix(start, steps, x, y, dash: dash),
            ];
            final t = playBlade(fresh, bot, fixes: next, maxHits: maxHits, maxSteps: at + 100);
            final until = t.sim.won ? 1 << 30 : (t.hitAt.length > maxHits ? t.hitAt.last : at + 100);
            if (until > bestAt) {
              best = next;
              bestRun = t;
              bestAt = until;
              if (until >= at + 100) break search;
            }
          }
        }
      }
    }
    if (best == null || bestRun == null) break;
    fixes = best;
    r = playBlade(fresh, bot, fixes: fixes, maxHits: maxHits, maxSteps: maxSteps);
  }
  return (r, fixes);
}
