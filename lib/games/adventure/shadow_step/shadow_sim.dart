import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_boss.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_extras.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_guard.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_map.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_rooms.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/tile_world.dart';

/// Picking a lock: a mark runs to and fro, press while it is in the middle.
class LockPick {
  int pins = 0;
  int timer = 0;
  int shake = 0;

  static const int allPins = 3;
  static const int swing = 72;

  /// Place of the mark, 0 to 1.
  double get mark {
    final t = timer % swing / swing;
    return t < 0.5 ? t * 2 : 2 - t * 2;
  }

  bool get good => (mark - 0.5).abs() < 0.16;

  /// A press by a person may be a little off.
  bool get nearly => (mark - 0.5).abs() < 0.24;
}

/// A pebble on its way.
class Pebble {
  Pebble(this.x, this.y, this.dx, this.dy);

  double x;
  double y;
  final double dx;
  final double dy;
  int age = 0;
}

class ShadowSim extends StageSim {
  ShadowSim(super.run) {
    ghost = stage.mode?.id == 'ghost';
    final master = stage.mode?.id == 'master';
    world = stage.isPost ? stage.variant % 6 : stage.world;
    map = mapOf(run);
    dark = master ? 5 : world;
    final (sx, sy) = map.start;
    body = Body((sx + 0.5) * kFloorTile - 4, (sy + 0.5) * kFloorTile - 4, 8, 8);
    _safeX = body.x;
    _safeY = body.y;
    _flagX = body.x;
    _flagY = body.y;
    pebbles = _pocket;
    _hearts = maxHearts;
    final (fx, fy) = map.flags.firstOrNull ?? (0, 0);
    if (run.from == 1 && fy > 0) {
      _setFlag(fx, fy);
      body
        ..x = _safeX = _flagX
        ..y = _safeY = _flagY;
    }
  }

  static ShadowMap mapOf(StageRun run) => ShadowMap(
    ShadowRooms.routes[routeOf(run)],
    skills: run.master ? kMasterGuards : const {},
    gates: run.master ? kMasterGates : 0,
    seed: run.stage.index,
    hounds: run.options.containsKey('hounds'),
  );

  /// Pebbles after every checkpoint.
  int get _pocket => ghost ? 0 : run.options['pebbles']?.toInt() ?? 3;

  /// Counters for the rules of challenge rooms.
  int _thrownSoFar = 0;
  int _caughtSoFar = 0;
  int _heardSoFar = 0;
  int _slips = 0;

  @override
  Map<String, int> get counts => {
    'alerts': hits,
    'pebbles': _thrownSoFar,
    'caught': _caughtSoFar,
    'heard': _heardSoFar,
    'slips': _slips,
  };

  void _setFlag(int x, int y) {
    _flagX = (x + 0.5) * kFloorTile - 4;
    _flagY = y * kFloorTile + 1;
  }

  /// The route of a stage: the campaign, a stage of it again, or a master map.
  static int routeOf(StageRun run) => switch (run.stage.mode?.id) {
    'ghost' => run.stage.variant * 5 + 3,
    'master' => 30 + run.stage.variant,
    _ => run.stage.index,
  };

  late final bool ghost;
  late final int world;
  late final int dark;
  late final ShadowMap map;
  late final Body body;
  late final TileCollider _collider = TileCollider(kFloorTile, solid: map.solid);

  late int _hearts;
  bool treasure = false;
  late int pebbles;

  /// Direction the hero looks.
  double lookX = 0;
  double lookY = -1;
  bool moving = false;
  bool running = false;
  double walked = 0;

  /// Nobody notices the hero for a moment after it was caught.
  int safeSteps = 0;
  late double _safeX;
  late double _safeY;
  late double _flagX;
  late double _flagY;
  LockPick? lock;
  final List<Pebble> thrown = [];

  /// Circles of noise, for the eye: place, reach and age.
  final List<(double, double, double, int)> noises = [];
  ShadowBoss? fight;

  static const double sneak = 48 / 60;
  static const double run_ = 84 / 60;

  @override
  int get hearts => _hearts;
  @override
  int get maxHearts => run.options['hearts']?.toInt() ?? 3;
  @override
  (String, double)? get boss => fight?.bar;
  @override
  double get progress => 1 - (body.cy / (map.height * kFloorTile)).clamp(0, 1);

  bool checked((int, int) flag) => _flagY <= flag.$2 * kFloorTile + 1;
  (int, int) get tile => ((body.cx / kFloorTile).floor(), (body.cy / kFloorTile).floor());
  String get _ground => map.at(tile.$1, tile.$2);
  bool get inBush => _ground == 'b';
  bool get inShade => _ground == 's';

  /// Whether a chasing guard is close enough to look into the bush.
  bool get hidden =>
      inBush && !map.guards.any((g) => g.mood == GuardMood.chase && (g.x - body.cx).abs() + (g.y - body.cy).abs() < 40);

  @override
  void step(StagePad pad) {
    if (safeSteps > 0) safeSteps--;
    if (lock != null) {
      _pick(pad);
    } else {
      _move(pad);
      if (pad.aDown) _act();
    }
    _pebbles();
    for (var i = noises.length - 1; i >= 0; i--) {
      final (x, y, r, age) = noises[i];
      if (age > 26) {
        noises.removeAt(i);
      } else {
        noises[i] = (x, y, r, age + 1);
      }
    }
    _touch();
    if (won) return;
    map.guards.forEach(_guard);
    fight?.step();
  }

  // --- the hero -----------------------------------------------------------------------

  void _move(StagePad pad) {
    var dx = pad.x;
    var dy = pad.y;
    moving = dx != 0 || dy != 0;
    running = moving && pad.b;
    if (!moving) return;
    if (dx != 0 && dy != 0) {
      dx *= 0.7071;
      dy *= 0.7071;
    }
    lookX = pad.x;
    lookY = pad.y;
    final v = running ? run_ : sneak;
    final (x, y) = (body.x, body.y);
    _collider
      ..moveX(body, dx * v)
      ..moveY(body, dy * v);
    // Slides around corners when it nearly fits.
    if (body.x == x && body.y == y) _nudge(pad);
    walked += v;
    if (running && walked % 26 < v) {
      noise(body.cx, body.cy, 46);
    }
  }

  void _nudge(StagePad pad) {
    final (tx, ty) = tile;
    if (pad.y != 0 && pad.x == 0) {
      final off = (tx + 0.5) * kFloorTile - body.cx;
      if (!map.solid(tx, ty + pad.y.toInt()) && off.abs() > 0.1) {
        _collider.moveX(body, off.clamp(-sneak, sneak));
      }
    } else if (pad.x != 0 && pad.y == 0) {
      final off = (ty + 0.5) * kFloorTile - body.cy;
      if (!map.solid(tx + pad.x.toInt(), ty) && off.abs() > 0.1) {
        _collider.moveY(body, off.clamp(-sneak, sneak));
      }
    }
  }

  /// Whether the hero stands at a lock.
  bool get atLock => [
    for (final (dx, dy) in const [(0, -1), (0, 1)]) map.at(tile.$1 + dx, tile.$2 + dy),
  ].contains('D');

  void _act() {
    if (atLock) {
      lock = LockPick();
      cue(Sfx.select);
      return;
    }
    if (pebbles <= 0) {
      cue(Sfx.tick);
      return;
    }
    pebbles--;
    _thrownSoFar++;
    final l = math.sqrt(lookX * lookX + lookY * lookY);
    thrown.add(Pebble(body.cx, body.cy, lookX / l * 2.6, lookY / l * 2.6));
    cue(Sfx.whoosh);
  }

  void _pick(StagePad pad) {
    final l = lock!;
    moving = false;
    l.timer++;
    if (l.shake > 0) l.shake--;
    if (pad.x != 0 || pad.y > 0) {
      lock = null;
      return;
    }
    if (!pad.aDown) return;
    if (l.good || pad.thumbs && l.nearly) {
      l.pins++;
      cue(l.pins == 1 ? Sfx.chime1 : (l.pins == 2 ? Sfx.chime2 : Sfx.chime4), haptic: Haptic.light);
      if (l.pins < LockPick.allPins) return;
      lock = null;
      final (tx, ty) = tile;
      for (final dy in const [-1, 1]) {
        for (var x = 0; x < kRoomWide; x++) {
          if (map.at(x, ty + dy) == 'D') map.cells[ty + dy][x] = '.';
        }
      }
      puff((tx + 0.5) * kFloorTile, (ty - 0.5) * kFloorTile, 7, count: 12, sfx: Sfx.levelUp);
      score += 50;
    } else {
      l
        ..pins = math.max(0, l.pins - 1)
        ..shake = 14;
      _slips++;
      cue(Sfx.fail);
      noise(body.cx, body.cy, 44);
    }
  }

  void _pebbles() {
    for (final p in thrown.toList()) {
      final nx = p.x + p.dx;
      final ny = p.y + p.dy;
      p.age++;
      final stop = map.opaque((nx / kFloorTile).floor(), (ny / kFloorTile).floor());
      if (!stop) {
        p
          ..x = nx
          ..y = ny;
      }
      if (!stop && p.age < 24) continue;
      thrown.remove(p);
      puff(p.x, p.y, 3, count: 5, sfx: Sfx.tick);
      noise(p.x, p.y, 74);
    }
  }

  void _touch() {
    final (tx, ty) = tile;
    bool near((int, int) t) =>
        ((t.$1 + 0.5) * kFloorTile - body.cx).abs() < 9 && ((t.$2 + 0.5) * kFloorTile - body.cy).abs() < 9;
    if (!stage.isPost) {
      for (final (i, s) in map.secrets.indexed) {
        if (secrets >> i & 1 == 1 || !near(s)) continue;
        secrets |= 1 << i;
        score += 150;
        puff(body.cx, body.cy, 13, count: 18, sfx: Sfx.star, freeze: 4);
        say(body.cx, body.cy - 14, 'A TOY!', color: 7);
      }
    }
    if (!treasure && map.treasure != null && near(map.treasure!)) {
      treasure = true;
      score += 300;
      puff(body.cx, body.cy, 7, count: 26, sfx: Sfx.levelUp, freeze: 6);
      say(body.cx, body.cy - 14, 'NOW OUT!', color: 8);
    }
    for (final l in map.loot.toList()) {
      if (!near(l) || fight == null) continue;
      map.loot.remove(l);
      score += 200;
      puff(body.cx, body.cy, 7, count: 20, sfx: Sfx.star, freeze: 4);
      fight!.robbed();
    }
    // Every room remembers where the hero came in.
    for (final f in map.flags) {
      if (ty > f.$2 + 1 || _flagY <= f.$2 * kFloorTile + 1) continue;
      _setFlag(f.$1, f.$2);
      _hearts = maxHearts;
      pebbles = _pocket;
      puff(_flagX + 4, _flagY, 8, count: 16, sfx: Sfx.levelUp);
      say(body.cx, body.cy - 18, 'CHECKPOINT', color: 8);
    }
    // Right behind a doorway; behind the light of a barred one.
    final door = map.at(tx, ty) == '.' ? ty : -1;
    final barred = run.master && map.at(tx, ty + 1) == '=' ? ty + 1 : -1;
    final doorway = [door, barred].any((y) => y > 0 && map.at(5, y) == '#' && map.at(9, y) == '#');
    if (doorway && tx == 7 && body.y < _safeY - 12) {
      _safeX = body.x;
      _safeY = body.y;
    }
    if (_ground == '=' && ShadowMap.barrierOn(frame) && safeSteps == 0) {
      say(body.cx, body.cy - 14, 'ALARM!', color: 5);
      hits++;
      caught();
      return;
    }
    if (map.boss != null && fight == null && body.cy < ShadowBoss.depth - 6) {
      fight = ShadowBoss(this, world);
      _safeX = 7.5 * kFloorTile - 4;
      _safeY = ShadowBoss.depth - 10;
      cue(Sfx.chime1, shake: 2);
    }
    if (map.at(tx, ty - 1) == 'E' && body.cy < (ty + 0.7) * kFloorTile) {
      if (treasure) {
        won = true;
        cue(Sfx.success);
        score = ghost ? math.max(1, 3 - hits) : score;
      } else if (frame % 60 == 0) {
        say(body.cx, body.cy - 12, 'TREASURE FIRST', color: 6);
      }
    }
  }

  /// Everybody within [reach] hears it.
  void noise(double x, double y, double reach) {
    noises.add((x, y, reach, 0));
    for (final g in map.guards) {
      if (g.kind == GuardKind.lamp || g.mood == GuardMood.chase) continue;
      final d = math.sqrt((g.x - x) * (g.x - x) + (g.y - y) * (g.y - y));
      if (d > reach * g.ears) continue;
      if (g.mood == GuardMood.round || g.mood == GuardMood.back) _heardSoFar++;
      _wonder(g, x, y);
    }
  }

  void _wonder(Guard g, double x, double y) {
    if (g.mood == GuardMood.round || g.mood == GuardMood.back) cue(Sfx.chime1);
    g
      ..mood = GuardMood.curious
      ..timer = 0
      ..goalX = x
      ..goalY = y;
  }

  // --- the guards ------------------------------------------------------------------------

  void _guard(Guard g) {
    // Far away nothing can happen but the round.
    final close = (g.y - body.cy).abs() < 150;
    final sees = close && safeSteps == 0 && !hidden && g.sees(map, body.cx, body.cy, dark: inShade);
    if (sees) {
      final d = math.sqrt((g.x - body.cx) * (g.x - body.cx) + (g.y - body.cy) * (g.y - body.cy));
      g.sure = math.min(1, g.sure + g.skill.eye / (15 + d * 0.45));
    } else if (g.mood != GuardMood.chase) {
      g.sure = math.max(0, g.sure - 1 / 110);
    }
    if (g.sure >= 1 && g.mood != GuardMood.chase) {
      hits++;
      say(g.x, g.y - 16, '!', color: 5);
      cue(Sfx.fail, haptic: Haptic.heavy, shake: 2, freeze: 6);
      if (g.kind == GuardKind.lamp) {
        g.sure = 0;
        final near = map.guards.where((o) => o.kind != GuardKind.lamp && (o.x - g.x).abs() + (o.y - g.y).abs() < 130);
        if (near.isEmpty) {
          caught();
          return;
        }
        for (final o in near) {
          _wonder(o, body.cx, body.cy);
        }
      } else {
        g
          ..mood = GuardMood.chase
          ..timer = 0;
      }
    }
    (int, int) spot(double x, double y) => ((x / kFloorTile).floor(), (y / kFloorTile).floor());
    switch (g.mood) {
      case GuardMood.round:
        g
          ..clock += 1
          ..pose(g.clock);
        if (g.sure > 0.55 && g.kind != GuardKind.lamp) _wonder(g, body.cx, body.cy);
      case GuardMood.curious:
        g.timer++;
        if (g.walk(map, spot(g.goalX, g.goalY), 0.55) || g.timer > 420) {
          g
            ..mood = GuardMood.look
            ..timer = 0;
        }
      case GuardMood.look:
        g
          ..timer += 1
          ..angle += math.sin(g.timer / 16) * 0.05;
        if (g.timer > 130) {
          g
            ..mood = GuardMood.back
            ..timer = 0;
        }
      case GuardMood.chase:
        if (sees || (!hidden && map.clear(g.x, g.y, body.cx, body.cy) && (g.y - body.cy).abs() < 60)) {
          g
            ..timer = 0
            ..goalX = body.cx
            ..goalY = body.cy;
        } else {
          g.timer++;
        }
        g.walk(map, spot(g.goalX, g.goalY), 1.02);
        if ((g.x - body.cx).abs() < 9 && (g.y - body.cy).abs() < 9 && safeSteps == 0 && !hidden) {
          caught();
        } else if (g.timer > 150) {
          g
            ..mood = GuardMood.look
            ..sure = 0
            ..timer = 0;
        }
      case GuardMood.back:
        // Back to where its round stopped.
        final (x, y, angle) = (g.x, g.y, g.angle);
        g.pose(g.clock);
        final (hx, hy, home) = (g.x, g.y, g.tile);
        g
          ..x = x
          ..y = y
          ..angle = angle;
        if (g.walk(map, home, 0.6) || ((hx - x).abs() < 1 && (hy - y).abs() < 1)) g.mood = GuardMood.round;
    }
  }

  /// Sent out of the room; after three times back to the flag.
  void caught() {
    if (safeSteps > 0 || won) return;
    _hearts--;
    _caughtSoFar++;
    if (fight != null) hits++;
    lock = null;
    thrown.clear();
    puff(body.cx, body.cy, 4, count: 20, sfx: Sfx.fail, shake: 3, freeze: 8);
    if (_hearts <= 0) {
      falls++;
      _hearts = maxHearts;
      _safeX = _flagX;
      _safeY = _flagY;
      pebbles = _pocket;
      if (fight != null) {
        fight = null;
        final again = ShadowMap(ShadowRooms.routes[routeOf(run)]).loot;
        map.loot
          ..clear()
          ..addAll(again);
      }
    }
    body
      ..x = _safeX
      ..y = _safeY;
    safeSteps = mercy(80);
    fight?.calm();
    for (final g in map.guards) {
      g
        ..mood = GuardMood.round
        ..sure = 0
        ..timer = 0;
    }
  }

  void bossBeaten() {
    treasure = true;
    won = true;
  }

  /// Test hook: into the hall of the boss.
  void toBoss() {
    body
      ..x = 7.5 * kFloorTile - 4
      ..y = ShadowBoss.depth - 12;
  }
}
