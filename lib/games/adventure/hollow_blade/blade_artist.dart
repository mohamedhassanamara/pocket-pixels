import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_boss.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_map.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sim.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_hud.dart';

/// Palette indices of a dungeon.
class BladeLook {
  const BladeLook(this.floor, this.speck, this.wall, this.wallTop, this.liquid, this.shot);

  final int floor;
  final int speck;
  final int wall;
  final int wallTop;
  final int liquid;
  final int shot;
}

const List<BladeLook> kBladeLooks = [
  BladeLook(9, 8, 15, 8, 11, 13),
  BladeLook(14, 15, 15, 6, 11, 6),
  BladeLook(10, 11, 11, 4, 11, 4),
  BladeLook(2, 12, 1, 12, 11, 7),
  BladeLook(12, 4, 3, 4, 11, 7),
  BladeLook(1, 2, 0, 5, 5, 12),
];

class BladeArtist extends StageArtist {
  BladeArtist(this.sim);

  final BladeSim sim;
  final StageHud hud = StageHud(secret: BladeSprites.miniShard, secretGone: BladeSprites.miniShardGone);
  static final Paint _p = pixelPaint();
  static const double top = 22;
  static const double t = kBladeTile;

  void _rect(Canvas c, double x, double y, double w, double h, int color, [double alpha = 1]) {
    _p.color = alpha == 1 ? pc(color) : pc(color).withValues(alpha: alpha);
    c.drawRect(Rect.fromLTWH(x, y, w, h), _p);
  }

  void _put(Canvas c, Sprite s, double cx, double cy) => SpriteAtlas.instance.draw(
    c,
    s,
    (cx - s.spriteWidth / 2).roundToDouble(),
    (cy - s.spriteHeight / 2).roundToDouble(),
  );

  @override
  void paint(Canvas canvas, StageLook s) {
    final k = kBladeLooks[sim.world];
    _rect(canvas, 0, 0, 180, 320, 0);
    canvas
      ..save()
      ..clipRect(const Rect.fromLTWH(0, top, BladeSim.roomW, BladeSim.roomH), doAntiAlias: false)
      ..translate(0, top);
    // A new room slides in.
    final since = sim.frame - sim.slideAt;
    if (since < 12 && !s.reduceMotion && sim.slideFrom >= 0) {
      final (dx, dy) = kDirs[sim.slideFrom];
      final left = (1 - since / 12) * (1 - since / 12);
      canvas.translate((dx * BladeSim.roomW * left).roundToDouble(), (dy * BladeSim.roomH * left).roundToDouble());
    }
    _room(canvas, k, s);
    _things(canvas, k, s);
    s.fx.paint(canvas);
    if (sim.dark) _darkness(canvas);
    canvas.restore();
    _panel(canvas, k);
    hud.paint(canvas, sim, bossTop: top + BladeSim.roomH + 2);
  }

  // --- the room --------------------------------------------------------------

  void _room(Canvas c, BladeLook k, StageLook s) {
    final time = s.reduceMotion ? 0.0 : s.time;
    _rect(c, 0, 0, BladeSim.roomW, BladeSim.roomH, k.floor);
    for (var y = 0; y < BladeRoom.h; y++) {
      for (var x = 0; x < BladeRoom.w; x++) {
        final px = x * t;
        final py = y * t;
        final n = (x * 37 + y * 53 + sim.room.cx * 11 + sim.room.cy * 7) % 23;
        final edge = x == 0 || y == 0 || x == BladeRoom.w - 1 || y == BladeRoom.h - 1;
        if (!edge && n < 6) {
          _rect(c, px + 2 + n, py + 3 + n % 4, 3, 1, k.speck, 0.6);
          if (n < 3) _rect(c, px + 3 + n, py + 4 + n % 4, 1, 1, k.speck, 0.6);
        }
        if (edge) {
          _wall(c, k, px, py, y == 0);
          continue;
        }
        _tile(c, k, sim.at(x, y), x, y, px, py, time);
      }
    }
    for (var d = 0; d < 4; d++) {
      _door(c, k, d);
    }
  }

  void _wall(Canvas c, BladeLook k, double px, double py, bool upper) {
    _rect(c, px, py, t, t, k.wall);
    _rect(c, px, py, t, upper ? 5 : 2, k.wallTop);
    _rect(c, px + 1, py + 7, 5, 1, 0, 0.35);
    _rect(c, px + 7, py + 9, 4, 1, 0, 0.35);
    _rect(c, px, py + t - 1, t, 1, 0, 0.5);
  }

  void _door(Canvas c, BladeLook k, int d) {
    final door = sim.room.doors[d];
    if (door == null) return;
    final (gx, gy) = BladeRoom.gate(d);
    final px = gx * t;
    final py = gy * t;
    if (door.isOpen) {
      _rect(c, px, py, t, t, k.floor);
      _rect(c, px, py, t, t, 0, 0.35);
      return;
    }
    switch (door.kind) {
      case DoorKind.cracked:
        _rect(c, px + 3, py + 2, 1, 4, 0);
        _rect(c, px + 4, py + 5, 3, 1, 0);
        _rect(c, px + 7, py + 5, 1, 5, 0);
        _rect(c, px + 5, py + 8, 2, 1, 0);
      case DoorKind.locked:
        _rect(c, px, py, t, t, 15);
        _rect(c, px + 1, py + 1, t - 2, t - 2, 6);
        _rect(c, px + 4, py + 3, 4, 4, 0);
        _rect(c, px + 5, py + 6, 2, 3, 0);
      case DoorKind.shut || DoorKind.open:
        _rect(c, px, py, t, t, 0);
        for (var i = 0; i < 3; i++) {
          _rect(c, px + 1 + i * 4, py + 1, 2, t - 2, 3);
        }
        _rect(c, px, py + 5, t, 2, 3);
    }
  }

  void _tile(Canvas c, BladeLook k, String g, int x, int y, double px, double py, double time) {
    final cx = px + t / 2;
    final cy = py + t / 2;
    final lit = sim.room.lit.contains((x, y));
    switch (g) {
      case '#':
        _rect(c, px, py, t, t, k.wall);
        _rect(c, px, py, t, sim.at(x, y - 1) == '#' ? 1 : 4, k.wallTop);
        _rect(c, px + 2, py + 7, 4, 1, 0, 0.35);
        _rect(c, px, py + t - 1, t, 1, 0, 0.5);
      case 'x' || 'D':
        if (g == 'D' && sim.room.solved) return;
        for (var i = 0; i < 3; i++) {
          _rect(c, px + 1 + i * 4, py, 2, t, 3);
          _rect(c, px + 1 + i * 4, py, 1, t, 4);
        }
        _rect(c, px, py + 3, t, 1, 2);
        _rect(c, px, py + 8, t, 1, 2);
      case '~':
        _rect(c, px, py, t, t, k.liquid);
        final w = ((time * 2).floor() + x + y).isEven ? 0.0 : 3.0;
        _rect(c, px + 2 + w, py + 3, 4, 1, 4, 0.7);
        _rect(c, px + 6 - w, py + 8, 3, 1, 4, 0.4);
        if (sim.at(x, y - 1) != '~') _rect(c, px, py, t, 2, 0, 0.35);
      case '_':
        _rect(c, px, py, t, t, 0);
        if (sim.at(x, y - 1) != '_') _rect(c, px, py, t, 3, k.wall);
      case '^':
        for (final (ox, oy) in const [(1.0, 1.0), (7.0, 1.0), (4.0, 6.0)]) {
          _rect(c, px + ox, py + oy + 2, 4, 2, 2);
          _rect(c, px + ox + 1, py + oy, 2, 3, 4);
        }
      case 'o':
        _put(c, BladeSprites.pot, cx, cy);
      case 'c':
        _put(c, BladeSprites.rock, cx, cy);
      case 'B':
        _put(c, BladeSprites.block, cx, cy);
      case 'T':
        _rect(c, px + 1, py + 1, 10, 10, 2);
        _rect(c, px + 2, py + 2, 8, 8, 7, 0.8);
        _rect(c, px + 4, py + 4, 4, 4, 6);
      case 's':
        _put(c, lit ? BladeSprites.switchOn : BladeSprites.switchOff, cx, cy);
      case 'm':
        _put(c, lit ? BladeSprites.orbOn : BladeSprites.orbOff, cx, cy);
      case 'h':
        _put(c, BladeSprites.torch, cx, cy);
        if (lit) {
          _put(c, (time * 6).floor().isEven ? BladeSprites.flameA : BladeSprites.flameB, cx, cy - 3);
        }
      case 'g':
        _put(c, BladeSprites.post, cx, cy);
      case 'K':
        _put(c, BladeSprites.key, cx, cy + ((time * 3).floor().isEven ? 0 : 1));
      case 'k':
        if (sim.room.solved) _put(c, BladeSprites.chest, cx, cy);
      case 't':
        _put(c, BladeSprites.chest, cx, cy);
      case '*':
        _put(c, BladeSprites.shard, cx, cy + ((time * 3).floor().isEven ? 0 : -1));
      case '+':
        _put(c, StageHud.heart, cx, cy);
      case 'P':
        _put(c, identical(sim.checkRoom, sim.room) ? BladeSprites.shrineOn : BladeSprites.shrine, cx, cy);
      case 'X':
        _put(c, BladeSprites.stairs, cx, cy);
    }
  }

  // --- things ----------------------------------------------------------------

  void _shadow(Canvas c, double cx, double bottom, double w) =>
      _rect(c, (cx - w / 2).roundToDouble(), (bottom - 1).roundToDouble(), w, 2, 0, 0.3);

  void _things(Canvas c, BladeLook k, StageLook s) {
    final p = sim.push;
    if (p != null) {
      final (dx, dy) = kDirs[p.dir];
      _put(c, BladeSprites.block, (p.x + 0.5) * t + dx * p.steps, (p.y + 0.5) * t + dy * p.steps);
    }
    for (final (x, y) in sim.heartsOnFloor) {
      _put(c, StageHud.heart, x, y);
    }
    for (final b in sim.bombs) {
      _put(c, BladeSprites.bomb, b.x, b.y);
      if (b.fuse % 10 < 5) _rect(c, b.x.roundToDouble(), b.y.roundToDouble() - 7, 2, 2, 5);
    }
    for (final (x, y, left) in sim.blasts) {
      final r = 20.0 - (left - 8).abs();
      _rect(
        c,
        (x - r).roundToDouble(),
        (y - r * 0.7).roundToDouble(),
        (r * 2).roundToDouble(),
        (r * 1.4).roundToDouble(),
        6,
      );
      _rect(
        c,
        (x - r * 0.7).roundToDouble(),
        (y - r).roundToDouble(),
        (r * 1.4).roundToDouble(),
        (r * 2).roundToDouble(),
        7,
      );
    }
    final boss = sim.fight;
    if (boss != null) _bossUnder(c, boss, k);
    final hero = sim.body;
    // Nearer things are drawn later.
    final draws = <(double, VoidCallback)>[
      (hero.bottom, () => _hero(c, s)),
      for (final e in sim.beasts) (e.body.bottom, () => _beast(c, e)),
      if (boss != null) (boss.y + 11, () => _boss(c, boss, s)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, draw) in draws) {
      draw();
    }
    for (final b in sim.bolts) {
      final x = b.x.roundToDouble();
      final y = b.y.roundToDouble();
      final r = b.size / 2;
      _rect(c, (x - r - 1).floorToDouble(), (y - r).floorToDouble(), b.size + 2, b.size, 0);
      _rect(c, (x - r).floorToDouble(), (y - r - 1).floorToDouble(), b.size, b.size + 2, 0);
      _rect(c, (x - r).floorToDouble(), (y - r).floorToDouble(), b.size, b.size, b.friendly ? 13 : k.shot);
      _rect(c, x - 1, y - 1, 2, 2, 4);
    }
    final th = sim.thrown;
    if (th != null) {
      _put(c, BladeSprites.boomerang[th.steps ~/ 4 % 4], th.x, th.y);
    }
    final h = sim.hook;
    if (h != null) {
      final n = (math.max((h.$1 - hero.cx).abs(), (h.$2 - hero.cy).abs()) / 5).floor();
      for (var i = 1; i <= n; i++) {
        _rect(
          c,
          (hero.cx + (h.$1 - hero.cx) * i / n).roundToDouble() - 1,
          (hero.cy + (h.$2 - hero.cy) * i / n).roundToDouble() - 1,
          2,
          2,
          3,
        );
      }
      _rect(c, h.$1.roundToDouble() - 2, h.$2.roundToDouble() - 2, 5, 5, 4);
    }
  }

  void _hero(Canvas c, StageLook s) {
    final b = sim.body;
    final lift = sim.leap > 0 ? math.sin(sim.leap / BladeSim.leapSteps * math.pi) * 14 : 0.0;
    _shadow(c, b.cx, b.bottom + 1, 9);
    if (sim.safeSteps > 0 && sim.frame % 8 < 3) return;
    final frame = sim.walked ~/ 7 % 2;
    final spr = BladeSprites.hero[sim.dir][frame];
    final x = (b.cx - 6).roundToDouble();
    final y = (b.bottom - 13 - lift).roundToDouble();
    final (dx, dy) = kDirs[sim.dir];
    void sword() {
      if (sim.swing <= 4) return;
      // A sweep of three pictures: start side, middle, other side.
      final phase = (BladeSim.swingSteps + 4 - sim.swing) / BladeSim.swingSteps * 2 - 1;
      final a = math.atan2(dy.toDouble(), dx.toDouble()) + phase * 0.9;
      for (var i = 5; i < 17; i++) {
        final px = (b.cx + math.cos(a) * i).roundToDouble();
        final py = (b.cy - 2 + math.sin(a) * i).roundToDouble();
        _rect(c, px - 1, py - 1, 3, 3, i < 7 ? 7 : (i.isEven ? 10 : 4));
      }
      for (var i = 0; i < 4; i++) {
        final q = a - 0.25 * (i + 1);
        _rect(
          c,
          (b.cx + math.cos(q) * 16).roundToDouble(),
          (b.cy - 2 + math.sin(q) * 16).roundToDouble(),
          2,
          2,
          4,
          0.7 - i * 0.15,
        );
      }
    }

    if (sim.dir == 0) sword();
    if (sim.dash > 0) {
      _p.color = pc(4).withValues(alpha: 0.3);
      SpriteAtlas.instance.draw(c, spr, x - dx * 8, y - dy * 8, paint: _p);
    }
    SpriteAtlas.instance.draw(c, spr, x, y);
    if (sim.dir != 0) sword();
    if (sim.shield) {
      final sx = (b.cx + dx * 7).roundToDouble();
      final sy = (b.cy - 1 + dy * 5).roundToDouble();
      final wide = dy != 0 ? 8.0 : 3.0;
      final tall = dy != 0 ? 4.0 : 9.0;
      _rect(c, sx - (wide / 2).floor() - 1, sy - (tall / 2).floor() - 1, wide + 2, tall + 2, 0);
      _rect(c, sx - (wide / 2).floor(), sy - (tall / 2).floor(), wide, tall, 11);
      _rect(c, sx - 1, sy - 1, 2, 2, 7);
    }
    if (sim.flame > 0) {
      _put(c, sim.flame.isEven ? BladeSprites.flameA : BladeSprites.flameB, b.cx + dx * 13, b.cy + dy * 13);
      _rect(c, (b.cx + dx * 13).roundToDouble() - 5, (b.cy + dy * 13).roundToDouble() - 5, 11, 11, 7, 0.3);
    }
  }

  void _beast(Canvas c, Beast e) {
    if (e.hidden) return;
    final spr = BladeSprites.beasts[sim.world][e.type];
    final b = e.body;
    final scale = e.captain ? 2.0 : 1.0;
    _shadow(c, b.cx, b.bottom + 1, b.w);
    var x = b.cx - spr.spriteWidth * scale / 2;
    final y = b.bottom + 1 - spr.spriteHeight * scale - e.lift - ((e.timer ~/ 8).isEven && e.stun == 0 ? 1 : 0);
    if (e.mode == 1) x += e.timer % 4 < 2 ? -1 : 1;
    if (e.flash > 0 && e.flash % 6 < 3) return;
    SpriteAtlas.instance.draw(c, spr, x.roundToDouble(), y.roundToDouble(), scale: scale);
    if (e.kind == BeastKind.guard) {
      final (dx, dy) = kDirs[e.dir];
      final sx = (b.cx + dx * 6 * scale).roundToDouble();
      final sy = (b.cy + dy * 5 * scale).roundToDouble();
      _rect(c, sx - (dy != 0 ? 4 : 2), sy - (dy != 0 ? 2 : 4), dy != 0 ? 8 : 3, dy != 0 ? 3 : 8, 4);
      _rect(c, sx - 1, sy - 1, 2, 2, 5);
    }
    if (e.mode == 1 && e.kind != BeastKind.hop) _bang(c, b.cx, y - 9);
    if (e.stun > 0) {
      for (var i = 0; i < 2; i++) {
        final a = e.stun / 6 + i * math.pi;
        _rect(c, (b.cx + math.cos(a) * 6).roundToDouble(), (y - 2 + math.sin(a) * 2).roundToDouble(), 2, 2, 7);
      }
    }
  }

  void _bang(Canvas c, double x, double y) {
    _rect(c, x.roundToDouble() - 2, y.roundToDouble() - 1, 4, 9, 0);
    _rect(c, x.roundToDouble() - 1, y.roundToDouble(), 2, 4, 7);
    _rect(c, x.roundToDouble() - 1, y.roundToDouble() + 5, 2, 2, 7);
  }

  void _bossUnder(Canvas c, BladeBoss b, BladeLook k) {
    final blink = sim.frame % 10 < 6;
    for (final (x, y) in b.marks) {
      final hot = b.marksHot > 0;
      if (!hot && !blink) continue;
      if (b.attack == BladeAttack.slam) {
        // The shadow of what is about to land.
        const r = BladeBoss.slamSize / 2;
        _rect(c, x.roundToDouble() - r, y.roundToDouble() - r, r * 2, r * 2, hot ? k.shot : 5, hot ? 0.8 : 0.45);
        continue;
      }
      _rect(c, x.roundToDouble() - 7, y.roundToDouble() - 7, 14, 14, hot ? k.shot : 5, hot ? 1 : 0.55);
      if (hot) _rect(c, x.roundToDouble() - 3, y.roundToDouble() - 9, 6, 14, 4);
    }
    final cross = b.cross;
    if (cross != null) {
      final hot = b.mode == BladeMode.act && b.timer < 26;
      if (hot || blink) {
        _rect(c, cross.$1.roundToDouble() - 5, t, 10, BladeSim.roomH - t * 2, hot ? k.shot : 5, hot ? 1 : 0.4);
        _rect(c, t, cross.$2.roundToDouble() - 5, BladeSim.roomW - t * 2, 10, hot ? k.shot : 5, hot ? 1 : 0.4);
      }
      if (hot) {
        _rect(c, cross.$1.roundToDouble() - 2, t, 4, BladeSim.roomH - t * 2, 4);
        _rect(c, t, cross.$2.roundToDouble() - 2, BladeSim.roomW - t * 2, 4, 4);
      }
    }
    if (b.mode == BladeMode.act) _masterUnder(c, b, k);
    if (b.quakeR >= 0) {
      const n = 40;
      for (var i = 0; i < n; i++) {
        final a = i * 2 * math.pi / n;
        final x = b.x + math.cos(a) * b.quakeR;
        final y = b.y + math.sin(a) * b.quakeR;
        if (x < t || y < t || x > BladeSim.roomW - t || y > BladeSim.roomH - t) continue;
        _rect(c, x.roundToDouble() - 3, y.roundToDouble() - 3, 6, 6, k.shot);
        _rect(c, x.roundToDouble() - 1, y.roundToDouble() - 4, 2, 5, 4);
      }
    }
  }

  void _masterUnder(Canvas c, BladeBoss b, BladeLook k) {
    switch (b.attack) {
      case BladeAttack.shelves:
        for (var y = t; y < BladeSim.roomH - t; y += BladeBoss.shelfHeight) {
          if (!b.onShelf(y + 1)) continue;
          final hot = b.shelfHot;
          final blink = sim.frame % 10 < 6;
          _rect(c, t, y, BladeSim.roomW - t * 2, BladeBoss.shelfHeight, hot ? 6 : 5, hot ? 0.85 : (blink ? 0.4 : 0.2));
          if (!hot) continue;
          for (var x = t + 3; x < BladeSim.roomW - t - 4; x += 10) {
            _rect(c, x, y + 4 + (x + b.timer) % 3, 5, 12, 7);
          }
        }
      case BladeAttack.tide:
        // The splash reaches as far as the outer ring, the drops run inwards.
        for (var i = 0; i < 24; i++) {
          final a = i * math.pi / 12;
          final r = b.timer < 110 ? BladeBoss.splash + (i * 7 + 110 - b.timer) % 34 : BladeBoss.splash;
          final x = b.x + math.cos(a) * r;
          final y = b.y + math.sin(a) * r;
          _rect(c, x.roundToDouble() - 1, y.roundToDouble() - 1, 3, 3, b.timer < 110 ? 4 : k.shot, 0.8);
          _rect(
            c,
            (b.x + math.cos(a) * BladeBoss.splash).roundToDouble(),
            (b.y + math.sin(a) * BladeBoss.splash).roundToDouble(),
            2,
            2,
            5,
            0.8,
          );
        }
      case BladeAttack.gust:
        if (b.wind == 0) return;
        for (var i = 0; i < 9; i++) {
          final run = (i * 47 + b.timer * 3.0) % 150;
          final x = b.wind > 0 ? 13 + run : 157 - run;
          _rect(c, x, 20.0 + i * 13, 10, 1, 4, 0.6);
        }
      case _:
        break;
    }
  }

  void _boss(Canvas c, BladeBoss b, StageLook s) {
    if (b.hidden || (b.flash > 0 && b.flash % 6 < 3)) return;
    final spr = BladeSprites.bosses[b.world];
    final telling = b.mode == BladeMode.tell;
    var x = b.x - spr.spriteWidth / 2;
    var y = b.y - spr.spriteHeight / 2;
    if (b.mode == BladeMode.enter) y -= math.max(0, 60 - b.timer) * 1.5;
    if (telling || b.mode == BladeMode.beaten) x += b.timer % 4 < 2 ? -1 : 1;
    if (b.weak) y += (b.timer ~/ 10).isEven ? 1 : 2;
    if (b.aloft) y -= math.sin(b.timer % BladeBoss.slamBeat / BladeBoss.slamFall * math.pi) * 26;
    _shadow(c, b.x, b.y + 12, 22);
    SpriteAtlas.instance.draw(c, spr, x.roundToDouble(), y.roundToDouble());
    if (telling) _bang(c, b.x, y - 9);
    if (b.weak) {
      for (var i = 0; i < 3; i++) {
        final a = s.time * 5 + i * 2.1;
        _rect(c, (b.x + math.cos(a) * 13).roundToDouble(), (y - 3 + math.sin(a) * 3).roundToDouble(), 2, 2, 7);
      }
    }
  }

  /// Only a circle around the hero and lit torches is visible.
  void _darkness(Canvas c) {
    final lights = [
      (sim.body.cx, sim.body.cy, sim.flame > 0 ? 58.0 : 38.0),
      for (final (x, y) in sim.room.lit) ((x + 0.5) * t, (y + 0.5) * t, 40.0),
    ];
    _p.color = pc(0).withValues(alpha: 0.9);
    const cell = 6.0;
    for (var y = 0.0; y < BladeSim.roomH; y += cell) {
      var from = -1.0;
      for (var x = 0.0; x <= BladeSim.roomW; x += cell) {
        final hide =
            x < BladeSim.roomW &&
            lights.every((l) {
              final dx = x + 3 - l.$1;
              final dy = y + 3 - l.$2;
              return dx * dx + dy * dy > l.$3 * l.$3;
            });
        if (hide && from < 0) from = x;
        if (!hide && from >= 0) {
          c.drawRect(Rect.fromLTWH(from, y, x - from, cell), _p);
          from = -1;
        }
      }
    }
  }

  // --- the panel below the room ----------------------------------------------------

  void _panel(Canvas c, BladeLook k) {
    const y0 = top + BladeSim.roomH;
    _rect(c, 0, y0, 180, 320 - y0, 1);
    _rect(c, 0, y0, 180, 1, 2);
    if (sim.fight == null) {
      // Map of the wing.
      final rooms = sim.map.rooms;
      final maxX = rooms.map((r) => r.cx).reduce(math.max);
      final maxY = rooms.map((r) => r.cy).reduce(math.max);
      final ox = 90 - (maxX + 1) * 6.0;
      final oy = y0 + 6 + (22 - (maxY + 1) * 5.0).clamp(0, 22);
      for (final r in rooms) {
        if (!r.seen) continue;
        final here = identical(r, sim.room);
        final x = ox + r.cx * 12;
        final y = oy + r.cy * 10;
        _rect(c, x, y, 10, 8, here ? 7 : (r.solved ? 3 : 2));
        if (r.letter == 'P') _rect(c, x + 4, y + 3, 2, 2, 11);
        if (r.letter == 'X' || r.letter == 'Z') _rect(c, x + 4, y + 3, 2, 2, 5);
        if (r.has('*')) _rect(c, x + 7, y + 1, 2, 2, 10);
        for (final (d, x1, y1) in const [(1, 10.0, 3.0), (2, 4.0, 8.0)]) {
          final door = r.doors[d];
          if (door != null) _rect(c, x + x1, y + y1, 2, 2, door.isOpen ? 3 : 5);
        }
      }
    }
    if (sim.keys > 0) {
      _put(c, BladeSprites.miniKey, 12, y0 + 10);
      TinyDigits.draw(c, 'x${sim.keys}', 24, y0 + 8, pc(P.yellow));
    }
    // The tool in hand; tap to change it.
    _rect(c, 78, 234, 24, 24, 2);
    _rect(c, 79, 235, 22, 22, 0);
    if (sim.hasTool) {
      Mirror.upright(
        c,
        78,
        24,
        () => SpriteAtlas.instance.draw(c, BladeSprites.tools[sim.tool.index], 82, 238, scale: 2),
      );
    }
    final own = sim.tools.length;
    for (var i = 0; i < own; i++) {
      final sorted = sim.tools.toList()..sort();
      _rect(c, 90 - own * 2.0 + i * 4, 260, 3, 2, sorted[i] == sim.tool.index ? 7 : 2);
    }
  }
}
