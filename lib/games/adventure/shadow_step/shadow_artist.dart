import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_boss.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_guard.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_map.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_sim.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/sprite_tools.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_hud.dart';

/// Colours of a house.
class ShadowLook {
  const ShadowLook(this.floor, this.speck, this.wall, this.top, this.front);

  final int floor;
  final int speck;
  final int wall;
  final int top;

  /// The face of a wall that looks at the viewer.
  final int front;
}

const List<ShadowLook> kShadowLooks = [
  ShadowLook(9, 0, 15, 8, 15),
  ShadowLook(2, 1, 1, 11, 11),
  ShadowLook(15, 1, 1, 3, 2),
  ShadowLook(3, 2, 11, 4, 11),
  ShadowLook(1, 2, 0, 6, 15),
  ShadowLook(2, 1, 0, 5, 5),
];

class ShadowArtist extends StageArtist {
  ShadowArtist(this.sim);

  final ShadowSim sim;
  final StageHud hud = StageHud(secret: ShadowSprites.miniToy, secretGone: ShadowSprites.miniToyGone);
  static final Paint _p = pixelPaint();
  static final Paint _ghost = Paint()
    ..isAntiAlias = false
    ..color = Colors.white.withValues(alpha: 0.5);
  static final Paint _flash = Paint()
    ..isAntiAlias = false
    ..colorFilter = ColorFilter.mode(pc(P.white), BlendMode.srcATop);
  static final List<Facing> _guards = [
    for (final pair in ShadowSprites.guards)
      for (final s in pair) Facing(s),
  ];
  static final List<Facing> _hound = [for (final s in ShadowSprites.hound) Facing(s)];
  static final List<Facing> _side = [for (final s in ShadowSprites.right) Facing(s)];
  static final Facing _gosling = Facing(ShadowSprites.gosling);

  static const double _top = 13;
  static const double _end = 246;
  double _cam = 0;

  void _rect(Canvas c, double x, double y, double w, double h, int color, [double alpha = 1]) {
    _p.color = alpha == 1 ? pc(color) : pc(color).withValues(alpha: alpha);
    c.drawRect(Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), w, h), _p);
  }

  /// Draws by the bottom centre.
  void _put(Canvas c, Sprite s, double cx, double bottom, {double scale = 1, Paint? paint}) =>
      SpriteAtlas.instance.draw(
        c,
        s,
        (cx - s.spriteWidth * scale / 2).roundToDouble(),
        (bottom - s.spriteHeight * scale).roundToDouble(),
        scale: scale,
        paint: paint,
      );

  @override
  void paint(Canvas canvas, StageLook s) {
    final k = kShadowLooks[sim.dark];
    final map = sim.map;
    final top = sim.boss != null ? 32.0 : _top;
    _cam = (sim.body.cy - 140).clamp(-top, math.max(-top, map.height * kFloorTile - _end)).roundToDouble();
    canvas
      ..save()
      ..clipRect(const Rect.fromLTWH(0, 0, 180, _end), doAntiAlias: false);
    _rect(canvas, 0, 0, 180, _end, 0);
    canvas
      ..save()
      ..translate(0, -_cam);
    final y0 = math.max(0, (_cam / kFloorTile).floor());
    final y1 = math.min(map.height - 1, ((_cam + _end) / kFloorTile).floor());
    for (var y = y0; y <= y1; y++) {
      for (var x = 0; x < kRoomWide; x++) {
        _tile(canvas, k, x, y, s);
      }
    }
    _floorThings(canvas, s);
    final boss = sim.fight;
    if (boss != null) _senses(canvas, boss, s);
    for (final g in map.guards) {
      if ((g.y - _cam - 120).abs() < 210) _view(canvas, g);
    }
    for (final g in map.guards) {
      if ((g.y - _cam - 120).abs() < 170) _guard(canvas, g, s);
    }
    if (map.boss != null) _boss(canvas, s);
    _hero(canvas, s);
    for (final p in sim.thrown) {
      final lift = math.sin(p.age / 24 * math.pi) * 12;
      _put(canvas, ShadowSprites.pebble, p.x, p.y + 2 - lift);
    }
    for (final (x, y, r, age) in sim.noises) {
      _ring(canvas, x, y, r * (0.3 + 0.7 * age / 26), 4, 0.7 - age / 40);
    }
    s.fx.paint(canvas);
    canvas
      ..restore()
      ..restore();
    _rect(canvas, 0, _end, 180, 320 - _end, 1);
    _rect(canvas, 0, _end, 180, 2, k.top);
    Mirror.whole(canvas, () => _hud(canvas, s));
  }

  void _ring(Canvas c, double x, double y, double r, int color, double alpha) {
    _p.color = pc(color).withValues(alpha: alpha.clamp(0, 1));
    final n = math.max(12, (r / 2.2).round());
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      c.drawRect(Rect.fromLTWH((x + math.cos(a) * r).roundToDouble(), (y + math.sin(a) * r).roundToDouble(), 2, 2), _p);
    }
  }

  // --- the house ------------------------------------------------------------------------

  void _tile(Canvas c, ShadowLook k, int x, int y, StageLook s) {
    final map = sim.map;
    final g = map.at(x, y);
    final l = x * kFloorTile;
    final t = y * kFloorTile;
    if (g == '#') {
      _rect(c, l, t, 12, 12, k.wall);
      final open = map.at(x, y + 1) != '#';
      if (open) {
        _rect(c, l, t + 4, 12, 8, k.front);
        _rect(c, l, t + 4, 12, 1, 0, 0.35);
        if (x.isEven) _rect(c, l + 3, t + 8, 5, 1, 0, 0.3);
      }
      if (map.at(x, y - 1) != '#' && y > 0) _rect(c, l, t, 12, 2, k.top);
      if (map.at(x - 1, y) != '#' && x > 0) _rect(c, l, t, 1, 12, k.top, 0.6);
      if (map.at(x + 1, y) != '#' && x < 14) _rect(c, l + 11, t, 1, 12, k.top, 0.6);
      return;
    }
    _rect(c, l, t, 12, 12, k.floor);
    if ((x + y).isEven) _rect(c, l, t, 12, 12, k.speck, 0.16);
    if ((x * 7 + y * 13) % 9 == 0) _rect(c, l + 4, t + 6, 2, 1, k.speck, 0.6);
    if (map.at(x, y - 1) == '#') _rect(c, l, t, 12, 3, 0, 0.3);
    switch (g) {
      case 'c':
        SpriteAtlas.instance.draw(c, ShadowSprites.crateSolid, l, t);
      case 'b':
        SpriteAtlas.instance.draw(c, ShadowSprites.hides[sim.dark], l, t);
      case 's':
        _rect(c, l, t, 12, 12, 0, 0.72);
      case 'D':
        SpriteAtlas.instance.draw(c, ShadowSprites.door, l, t);
      case 'k':
        _rect(c, l + 1, t + 9, 10, 3, 0, 0.4);
      case 'E':
        _rect(c, l, t, 12, 12, sim.treasure ? 8 : 5);
        for (var i = 0; i < 3; i++) {
          _rect(c, l + 1 + i * 4, t + 1, 2, 10, sim.treasure ? 9 : 1, 0.7);
        }
      case '=':
        final on = ShadowMap.barrierOn(sim.frame);
        final soon = !on && sim.frame % (kBarrierOn + kBarrierOff) > kBarrierOn + kBarrierOff - 24;
        _rect(c, l, t + 5, 2, 3, 3);
        _rect(c, l + 10, t + 5, 2, 3, 3);
        if (on) {
          _rect(c, l, t + 5, 12, 3, 5);
          _rect(c, l, t + 6, 12, 1, 4);
          _rect(c, l, t + 2, 12, 9, 5, 0.25);
        } else if (soon && (sim.frame ~/ 4).isEven) {
          _rect(c, l, t + 6, 12, 1, 5, 0.7);
        }
      case _:
        break;
    }
  }

  void _floorThings(Canvas c, StageLook s) {
    final map = sim.map;
    final hop = (s.time * 3).floor().isEven ? 0.0 : 1.0;
    double cx((int, int) t) => (t.$1 + 0.5) * kFloorTile;
    double cy((int, int) t) => (t.$2 + 1) * kFloorTile;
    for (final f in map.flags) {
      _put(c, sim.checked(f) ? ShadowSprites.flagOn : ShadowSprites.flag, cx(f), cy(f), scale: 1.5);
    }
    if (!sim.stage.isPost) {
      for (final (i, t) in map.secrets.indexed) {
        if (sim.secrets >> i & 1 == 1) continue;
        final old = sim.run.found >> i & 1 == 1;
        _put(c, ShadowSprites.toy, cx(t), cy(t) - hop, paint: old ? _ghost : null);
      }
    }
    final chest = map.treasure;
    if (chest != null && !sim.treasure) {
      _rect(c, cx(chest) - 9, cy(chest) - 14, 18, 16, 7, 0.2 + hop * 0.1);
      _put(c, ShadowSprites.chest, cx(chest), cy(chest) - hop);
    }
    for (final l in map.loot) {
      _rect(c, cx(l) - 8, cy(l) - 14, 16, 16, 7, 0.2 + hop * 0.1);
      _put(c, ShadowSprites.toy, cx(l), cy(l) - hop, scale: 1.25);
    }
  }

  // --- those who watch ---------------------------------------------------------------------

  /// The part of the floor a guard sees, stopped by walls and crates.
  void _view(Canvas c, Guard g) {
    final path = Path()..moveTo(g.x, g.y);
    const rays = 12;
    for (var i = 0; i <= rays; i++) {
      final a = g.angle - g.kind.wide + g.kind.wide * 2 * i / rays;
      final r = _reach(g.x, g.y, a, g.range);
      path.lineTo(g.x + math.cos(a) * r, g.y + math.sin(a) * r);
    }
    path.close();
    final color = switch (g.mood) {
      GuardMood.chase => P.red,
      GuardMood.curious || GuardMood.look => P.orange,
      _ => g.sure > 0.05 ? P.orange : P.yellow,
    };
    _p.color = pc(color).withValues(alpha: 0.32 + g.sure * 0.25);
    c.drawPath(path, _p);
  }

  double _reach(double x, double y, double a, double range) {
    final dx = math.cos(a);
    final dy = math.sin(a);
    for (var r = 4.0; r < range; r += 3) {
      if (sim.map.opaque(((x + dx * r) / kFloorTile).floor(), ((y + dy * r) / kFloorTile).floor())) return r;
    }
    return range;
  }

  void _guard(Canvas c, Guard g, StageLook s) {
    final left = math.cos(g.angle) < -0.2;
    final walks = g.mood != GuardMood.look && g.kind != GuardKind.lamp;
    final step = walks && (sim.frame ~/ 10 + g.homeX).isEven ? 1 : 0;
    if (g.kind == GuardKind.lamp) {
      _put(c, ShadowSprites.lamp, g.x, g.y + 5);
    } else {
      _rect(c, g.x - 5, g.y + 4, 10, 3, 0, 0.35);
      final look = g.kind == GuardKind.hound ? _hound[step] : _guards[sim.dark * 2 + step];
      _put(c, look.of(left: left), g.x, g.y + 6);
    }
    if (g.sure > 0.03 || g.mood != GuardMood.round) {
      final y = g.y - 16;
      if (g.mood == GuardMood.chase) {
        _rect(c, g.x - 3, y - 4, 6, 11, 5);
        _rect(c, g.x - 1, y - 3, 2, 6, 4);
        _rect(c, g.x - 1, y + 4, 2, 2, 4);
      } else {
        // Fills up: a full bar means it knows.
        _rect(c, g.x - 6, y + 3, 12, 4, 0);
        _rect(c, g.x - 5, y + 4, (10 * g.sure).roundToDouble(), 2, g.sure > 0.55 ? 6 : 7);
        if (g.mood == GuardMood.curious || g.mood == GuardMood.look) {
          Mirror.upright(c, g.x.roundToDouble() - 2, 5, () {
            _rect(c, g.x - 2, y - 7, 5, 2, 7);
            _rect(c, g.x + 1, y - 6, 2, 4, 7);
            _rect(c, g.x - 1, y - 3, 2, 2, 7);
            _rect(c, g.x - 1, y, 2, 2, 7);
          });
        }
      }
    }
  }

  // --- the owner of the hall ------------------------------------------------------------------

  void _boss(Canvas c, StageLook s) {
    final (bx, by) = sim.map.boss!;
    final x = (bx + 0.5) * kFloorTile;
    final y = (by + 1) * kFloorTile;
    final b = sim.fight;
    final tell = b?.mode == HeistMode.tell;
    final shake = tell && !s.reduceMotion && sim.frame % 4 < 2 ? 1.0 : 0.0;
    final hop = (s.time * 3).floor().isEven ? 0.0 : 1.0;
    final sprite = ShadowSprites.bosses[sim.world];
    _rect(c, x - 13, y - 2, 26, 4, 0, 0.4);
    if (b?.mode == HeistMode.beaten && b!.timer > 80 && b.timer % 6 < 3) return;
    _put(c, sprite, x + shake, y - hop, scale: 1.25, paint: (b?.flash ?? 0) > 10 ? _flash : null);
    if (b == null) return;
    if (tell || (b.mode == HeistMode.act && b.sense == Sense.listen)) _sign(c, b, x, y - 48);
  }

  /// Shows what comes: a beam, an ear, a light, a ring, tiles or feet.
  void _sign(Canvas c, ShadowBoss b, double x, double y0) {
    final y = math.max(y0, _cam + 34);
    final on = b.mode == HeistMode.act;
    _rect(c, x - 11, y, 22, 20, on ? 5 : ((b.timer ~/ 6).isEven ? 5 : 1));
    _rect(c, x - 9, y + 2, 18, 16, 0);
    switch (b.sense) {
      case Sense.beam:
        for (var i = 0; i < 6; i++) {
          _rect(c, x - 7 + i * 2, y + 9 - i, 2, 2.0 + i * 2, 7);
        }
      case Sense.listen:
        // An ear: stand still.
        _rect(c, x - 4, y + 4, 7, 2, 14);
        _rect(c, x + 2, y + 5, 3, 6, 14);
        _rect(c, x - 5, y + 5, 2, 8, 14);
        _rect(c, x - 1, y + 10, 4, 2, 14);
        _rect(c, x - 3, y + 13, 4, 3, 14);
        _rect(c, x - 1, y + 7, 2, 3, 13);
      case Sense.spots:
        _ring(c, x - 1, y + 9, 5, 7, 1);
      case Sense.pulse:
        _ring(c, x - 1, y + 9, 6, 13, 1);
        _ring(c, x - 1, y + 9, 2, 13, 1);
      case Sense.tiles:
        for (var i = 0; i < 4; i++) {
          _rect(c, x - 6 + (i % 2) * 6, y + 4 + i ~/ 2 * 6, 6, 6, (i == 0 || i == 3) ? 5 : 2);
        }
      case Sense.runners:
        for (var i = 0; i < 3; i++) {
          _rect(c, x - 7, y + 4 + i * 5, 14, 2, i == 1 ? 2 : 6);
        }
      case Sense.fidget:
        // Two feet, one up: keep moving.
        final up = (b.timer ~/ 8).isEven ? 3.0 : 0.0;
        _rect(c, x - 6, y + 5 + up, 4, 6, 8);
        _rect(c, x - 6, y + 12 + up, 4, 2, 8);
        _rect(c, x + 2, y + 8 - up, 4, 6, 8);
        _rect(c, x + 2, y + 15 - up, 4, 2, 8);
      case Sense.curtain:
        _rect(c, x - 1, y + 3, 3, 14, 7);
        for (var i = 0; i < 3; i++) {
          _rect(c, x - 7 + i, y + 7 + i, 2, 7.0 - i * 2, 4);
          _rect(c, x + 6 - i, y + 7 + i, 2, 7.0 - i * 2, 4);
        }
      case Sense.flare:
        // Light, and a crate with its shadow.
        _rect(c, x - 8, y + 3, 16, 14, 7);
        _rect(c, x - 3, y + 6, 6, 5, 14);
        _rect(c, x - 3, y + 11, 6, 6, 1);
    }
  }

  void _senses(Canvas c, ShadowBoss b, StageLook s) {
    if (b.mode != HeistMode.act) return;
    switch (b.sense) {
      case Sense.beam:
        for (final a in [b.angle, if (b.second) b.angle + math.pi]) {
          final path = Path()..moveTo(b.x, b.y);
          for (var i = 0; i <= 8; i++) {
            final t = a - 0.17 + 0.34 * i / 8;
            final r = _reach(b.x, b.y, t, 190);
            path.lineTo(b.x + math.cos(t) * r, b.y + math.sin(t) * r);
          }
          _p.color = pc(P.yellow).withValues(alpha: 0.5);
          c.drawPath(path..close(), _p);
        }
      case Sense.listen:
        _ring(c, b.x, b.y, 14.0 + b.timer % 30 * 3, 14, 0.5);
      case Sense.spots:
        for (final (x, y) in b.lights) {
          for (var row = -9; row < 9; row++) {
            final w = math.sqrt(math.max(0, 81 - row * row)) * ShadowBoss.spotSize / 9;
            _rect(c, x - w, y + row * ShadowBoss.spotSize / 9, w * 2, 2.2, 7, 0.45);
          }
        }
      case Sense.pulse:
        for (var i = 0; i < 64; i++) {
          final a = i * math.pi / 32;
          if (_reach(b.x, b.y, a, b.ring) < b.ring) continue;
          _rect(c, b.x + math.cos(a) * b.ring - 2, b.y + math.sin(a) * b.ring - 2, 5, 5, 13, 0.85);
        }
      case Sense.tiles:
        final t = b.timer % (ShadowBoss.tileWarn + ShadowBoss.tileOn);
        final blink = !b.lit && (t ~/ 7).isOdd;
        for (var y = 0; y < 5; y++) {
          for (var x = 0; x < 5; x++) {
            if (!b.inHalf(x * 36.0 + 5, y * 36.0 + 5)) continue;
            _rect(c, x * 36, y * 36, 36, 36, b.lit ? 5 : 7, b.lit ? 0.5 : (blink ? 0.3 : 0.12));
          }
        }
      case Sense.runners:
        for (var y = 1; y < 15; y++) {
          final py = (y + 0.5) * kFloorTile;
          if (!b.inLane(py)) continue;
          _rect(c, 12, y * kFloorTile, 156, 12, b.lit ? 5 : 7, b.lit ? 0.3 : ((b.timer ~/ 7).isOdd ? 0.3 : 0.12));
          if (!b.lit) continue;
          final hop = (b.timer ~/ 4).isEven ? 0.0 : 2.0;
          for (var i = 0; i < 3; i++) {
            final x = b.runnerX + (i - 1) * 11;
            if (x < 14 || x > 166) continue;
            _put(c, _gosling.of(left: b.half.isOdd), x, py + 5 - hop);
          }
        }
      case Sense.fidget:
        // Drum beats run outwards along the floor.
        for (var i = 0; i < 3; i++) {
          _ring(c, b.x, b.y, 12.0 + (b.timer + i * 20) % 60 * 2, 8, 0.6);
        }
      case Sense.curtain:
        const w = ShadowBoss.curtainSize;
        _rect(c, b.curtain - w, 12, w * 2, ShadowBoss.depth - 12, 7, 0.45);
        for (var y = 14.0; y < ShadowBoss.depth - 8; y += 10) {
          _rect(c, b.curtain - 1 + (y ~/ 10 + b.timer ~/ 5) % 3, y, 2, 7, 4, 0.8);
        }
      case Sense.flare:
        final blink = (b.timer ~/ 7).isOdd;
        for (var y = 1; y < 15; y++) {
          for (var x = 1; x < kRoomWide - 1; x++) {
            if (sim.map.opaque(x, y)) continue;
            final seen = sim.map.clear(b.x, b.y, (x + 0.5) * kFloorTile, (y + 0.5) * kFloorTile);
            if (seen) {
              _rect(c, x * kFloorTile, y * kFloorTile, 12, 12, 7, b.flares ? 0.6 : (blink ? 0.22 : 0.12));
            } else if (!b.flares) {
              _rect(c, x * kFloorTile + 5, y * kFloorTile + 5, 2, 2, 8);
            }
          }
        }
    }
    if (b.sure > 0.05) {
      _rect(c, sim.body.cx - 9, sim.body.cy - 20, 18, 5, 0);
      _rect(c, sim.body.cx - 8, sim.body.cy - 19, (16 * b.sure).roundToDouble(), 3, 5);
    }
  }

  // --- Miso --------------------------------------------------------------------------------------

  void _hero(Canvas c, StageLook s) {
    final x = sim.body.cx;
    final y = sim.body.cy;
    if (sim.safeSteps > 0 && (sim.safeSteps ~/ 4).isEven) return;
    if (sim.inBush) {
      _put(c, ShadowSprites.eyes, x, y);
      return;
    }
    final step = sim.moving && (sim.walked / 8).floor().isEven ? 1 : 0;
    final sprite = sim.lookX != 0
        ? _side[step].of(left: sim.lookX < 0)
        : (sim.lookY < 0 ? ShadowSprites.up[step] : ShadowSprites.down[step]);
    _rect(c, x - 5, y + 3, 10, 3, 0, 0.35);
    _put(c, sprite, x, y + 5, paint: sim.inShade ? _ghost : null);
    if (sim.treasure && sim.fight == null) _put(c, ShadowSprites.chest, x, y - 5, scale: 0.75);
  }

  void _hud(Canvas c, StageLook s) {
    _rect(c, 0, 0, 180, sim.boss == null ? 13 : 32, 0, 0.7);
    hud.paint(c, sim);
    for (var i = 0; i < 3; i++) {
      if (i < sim.pebbles) {
        SpriteAtlas.instance.draw(c, ShadowSprites.pebble, 40.0 + i * 8, 4);
      } else {
        _rect(c, 41.0 + i * 8, 6, 3, 2, 2);
      }
    }
    if (sim.map.treasure != null) {
      SpriteAtlas.instance.draw(c, ShadowSprites.chest, 82, 1, paint: sim.treasure ? null : _dim);
    }
    final lock = sim.lock;
    if (lock != null) {
      _pick(c, lock);
    } else if (sim.atLock) {
      _rect(c, 62, 50, 56, 18, 0, 0.8);
      SpriteAtlas.instance.draw(c, ShadowSprites.door, 68, 53);
      _rect(c, 88, 58, 6, 2, 4);
      _rect(c, 98, 53, 12, 12, 7);
      _rect(c, 103, 55, 2, 8, 0);
      _rect(c, 101, 57, 6, 2, 0);
    }
  }

  static final Paint _dim = Paint()
    ..isAntiAlias = false
    ..color = Colors.white.withValues(alpha: 0.25);

  void _pick(Canvas c, LockPick l) {
    final dx = l.shake > 0 && l.shake.isEven ? 2.0 : 0.0;
    _rect(c, 28 + dx, 44, 124, 42, 4);
    _rect(c, 30 + dx, 46, 120, 38, 0);
    for (var i = 0; i < LockPick.allPins; i++) {
      _rect(c, 66.0 + i * 18 + dx, 50, 12, 10, i < l.pins ? 8 : 2);
    }
    _rect(c, 38 + dx, 68, 104, 8, 2);
    _rect(c, 38 + 104 * 0.34 + dx, 68, 104 * 0.32, 8, 9);
    _rect(c, 38 + 104 * l.mark - 2 + dx, 65, 4, 14, l.good ? 7 : 4);
  }
}
