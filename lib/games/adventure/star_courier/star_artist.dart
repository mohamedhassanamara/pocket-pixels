import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_hud.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_boss.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sprites.dart';

/// Colours and passing scenery of a sector.
class StarLook {
  const StarLook(this.sky, this.band, this.dust, this.wall, this.wallTop, this.pellet, this.far, this.near);

  final int sky;
  final int band;
  final int dust;
  final int wall;
  final int wallTop;
  final int pellet;
  final Sprite far;
  final Sprite near;
}

final List<StarLook> kStarLooks = [
  const StarLook(11, 10, 4, 3, 4, 5, StarSprites.cloud, StarSprites.cloud),
  StarLook(0, 1, 14, 15, 14, 6, StarSprites.planet, StarSprites.asteroid),
  StarLook(1, 12, 13, 12, 13, 7, StarSprites.coral, StarSprites.coral),
  StarLook(0, 11, 4, 11, 4, 13, StarSprites.planet, StarSprites.floe),
  StarLook(1, 2, 6, 2, 6, 7, StarSprites.gear, StarSprites.gear),
  const StarLook(0, 2, 12, 15, 14, 5, StarSprites.letter, StarSprites.letter),
];

class StarArtist extends StageArtist {
  StarArtist(this.sim);

  final StarSim sim;
  final StageHud hud = StageHud(secret: StarSprites.miniParcel, secretGone: StarSprites.miniParcelGone);
  static final Paint _p = pixelPaint();

  void _rect(Canvas c, double x, double y, double w, double h, int color, [double alpha = 1]) {
    _p.color = alpha == 1 ? pc(color) : pc(color).withValues(alpha: alpha);
    c.drawRect(Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), w, h), _p);
  }

  void _put(Canvas c, Sprite s, double cx, double cy, {double scale = 1, Paint? paint}) => SpriteAtlas.instance.draw(
    c,
    s,
    (cx - s.spriteWidth * scale / 2).roundToDouble(),
    (cy - s.spriteHeight * scale / 2).roundToDouble(),
    scale: scale,
    paint: paint,
  );

  @override
  void paint(Canvas canvas, StageLook s) {
    final k = kStarLooks[sim.world];
    _sky(canvas, k);
    for (final b in sim.blocks) {
      _block(canvas, b, k);
    }
    for (final i in sim.items) {
      _item(canvas, i);
    }
    final boss = sim.fight;
    if (boss != null) _boss(canvas, boss, s, k);
    for (final f in sim.foes) {
      _foe(canvas, f);
    }
    for (final shot in sim.shots) {
      _shot(canvas, shot);
    }
    _ship(canvas);
    for (final p in sim.pellets) {
      final r = p.size / 2;
      _rect(canvas, p.x - r - 1, p.y - r, p.size + 2, p.size, 0);
      _rect(canvas, p.x - r, p.y - r - 1, p.size, p.size + 2, 0);
      // Letters that will come back are white with a coloured seal.
      _rect(canvas, p.x - r, p.y - r, p.size, p.size, p.returns ? 4 : k.pellet);
      _rect(canvas, p.x - 1, p.y - 1, 2, 2, p.returns ? k.pellet : 4);
    }
    s.fx.paint(canvas);
    if (sim.flash > 0 && !s.reduceMotion) {
      final r = (40 - sim.flash) * 7.0;
      _p
        ..color = pc(4).withValues(alpha: sim.flash / 60)
        ..style = PaintingStyle.fill;
      canvas.drawRect(Rect.fromCenter(center: Offset(sim.x, sim.y), width: r * 2, height: r * 2), _p);
    }
    Mirror.whole(canvas, () => _hud(canvas));
  }

  // --- behind everything -------------------------------------------------------

  void _sky(Canvas c, StarLook k) {
    _rect(c, 0, 0, kSkyW, kSkyH, k.sky);
    final t = sim.travelled;
    // Three layers at different speeds.
    for (var i = 0; i < 3; i++) {
      final y = (i * 160 + t * 0.35) % 480 - 100;
      for (var n = 0; n < 6; n++) {
        final w = 40.0 + (i * 53 + n * 31) % 60;
        _rect(c, (i * 71 + n * 47) % 200 - 30, y + n * 9, w, 9, k.band, 0.35);
      }
    }
    for (var i = 0; i < 5; i++) {
      final y = (i * 97 + t * 0.55) % 440 - 50;
      _p.color = Colors.white.withValues(alpha: 0.35);
      _put(c, k.far, (i * 67 + 20) % 170 + 4, y, scale: 2, paint: _p);
    }
    for (var i = 0; i < 26; i++) {
      final y = (i * 41 + t * (0.8 + i % 3 * 0.35)) % (kSkyH + 10) - 5;
      _rect(c, (i * 59 + 7) % 178, y, 1, i % 3 == 2 ? 3 : 1, k.dust, 0.7);
    }
    for (var i = 0; i < 2; i++) {
      final y = (i * 230 + t * 1.3) % 460 - 40;
      _p.color = Colors.white.withValues(alpha: 0.3);
      _put(c, k.near, i.isEven ? 14 : 168, y, scale: 3, paint: _p);
    }
  }

  void _block(Canvas c, Block b, StarLook k) {
    if (!b.solid) {
      _put(c, StarSprites.rock, b.x, b.y);
      return;
    }
    final x = b.x - 10;
    final y = b.y - 10;
    _rect(c, x, y, 20, 20, k.wall);
    _rect(c, x, y, 20, 3, k.wallTop);
    _rect(c, x + 3, y + 7, 6, 2, 0, 0.35);
    _rect(c, x + 11, y + 12, 6, 2, 0, 0.35);
    _rect(c, x + 4, y + 16, 4, 1, 0, 0.35);
    _rect(c, x, y + 18, 20, 2, 0, 0.45);
  }

  void _item(Canvas c, Item i) {
    final y = i.y + (sim.frame ~/ 14 % 2);
    switch (i.loot) {
      case Loot.parcel:
        _rect(c, i.x - 7, y - 6, 14, 13, 7, sim.frame % 30 < 15 ? 0.5 : 0.2);
        _put(c, StarSprites.parcel, i.x, y);
      case Loot.capsule:
        final spr = StarSprites.capsules[sim.capsule(i).index];
        // There is a letter on it.
        Mirror.upright(c, i.x - spr.spriteWidth / 2, spr.spriteWidth.toDouble(), () => _put(c, spr, i.x, y));
      case Loot.heart:
        _rect(c, i.x - 6, y - 6, 12, 12, 4, 0.35);
        _put(c, StageHud.heart, i.x, y);
      case Loot.bomb:
        _rect(c, i.x - 7, y - 6, 14, 12, 4, 0.35);
        _put(c, StarSprites.bomb, i.x, y);
      case Loot.bit:
        _put(c, StarSprites.star, i.x, y);
    }
  }

  // --- things that fly -------------------------------------------------------------

  void _foe(Canvas c, Foe f) {
    final spr = StarSprites.foes[sim.world][f.type];
    final x = f.x + (f.flash > 0 ? 1 : 0);
    if (f.big) {
      _put(c, spr, x, f.y, scale: 3);
      return;
    }
    if (f.kind == FoeKind.mine && f.timer > f.wait(260) - 60 && f.timer % 12 < 6) {
      _rect(c, f.x - 8, f.y - 7, 16, 14, 5, 0.6);
    }
    _put(c, spr, x, f.y);
    final beat = f.timer % f.wait(95);
    if (f.kind == FoeKind.turret && beat > f.wait(60) - 25 && beat < f.wait(60) && f.timer % 8 < 4) {
      _rect(c, f.x - 2, f.y + 5, 4, 4, 7);
    }
  }

  void _shot(Canvas c, Shot s) {
    switch (s.weapon) {
      case Weapon.spread:
        _rect(c, s.x - 1, s.y - 4, 3, 7, 6);
        _rect(c, s.x, s.y - 4, 1, 5, 4);
      case Weapon.laser:
        final w = 1.0 + sim.power;
        _rect(c, s.x - w / 2 - 1, s.y - 8, w + 2, 16, 11);
        _rect(c, s.x - w / 2, s.y - 8, w, 16, 4);
      case Weapon.homing:
        if (s.power > 1.5) {
          _put(c, StarSprites.missile, s.x, s.y);
        } else {
          _rect(c, s.x - 1, s.y - 4, 3, 7, 8);
          _rect(c, s.x, s.y - 4, 1, 5, 4);
        }
    }
  }

  void _ship(Canvas c) {
    if (sim.safeSteps > 0 && sim.frame % 8 < 3 && sim.flash == 0) return;
    final spr = sim.lean < -0.4 ? StarSprites.shipLeft : (sim.lean > 0.4 ? StarSprites.shipRight : StarSprites.ship);
    final h = 4.0 + sim.frame ~/ 3 % 3 * 2;
    _rect(c, sim.x - 2, sim.y + 5, 5, h, 6);
    _rect(c, sim.x - 1, sim.y + 5, 3, h - 2, 7);
    _put(c, spr, sim.x + 0.5, sim.y);
    // The spot that can be hit.
    _rect(c, sim.x - 1, sim.y - 1, 3, 3, 5);
    _rect(c, sim.x, sim.y, 1, 1, 4);
  }

  // --- the boss ----------------------------------------------------------------------

  void _boss(Canvas c, StarBoss b, StageLook s, StarLook k) {
    if (b.beamX >= 0) {
      const w = StarBoss.beamHalf * 2;
      if (b.beamOn) {
        _rect(c, b.beamX - StarBoss.beamHalf, 0, w, kSkyH, k.pellet);
        _rect(c, b.beamX - 7, 0, 14, kSkyH, 4);
      } else if (sim.frame % 10 < 6) {
        _rect(c, b.beamX - StarBoss.beamHalf, 0, w, kSkyH, 5, 0.35);
        _rect(c, b.beamX - StarBoss.beamHalf, 0, 1, kSkyH, 5);
        _rect(c, b.beamX + StarBoss.beamHalf - 1, 0, 1, kSkyH, 5);
      }
    }
    if (b.bandY >= 0) {
      const h = StarBoss.bandHalf * 2;
      if (b.beamOn) {
        _rect(c, 0, b.bandY - StarBoss.bandHalf, kSkyW, h, k.pellet);
        _rect(c, 0, b.bandY - 11, kSkyW, 22, 4);
      } else if (sim.frame % 10 < 6) {
        _rect(c, 0, b.bandY - StarBoss.bandHalf, kSkyW, h, 5, 0.35);
        _rect(c, 0, b.bandY - StarBoss.bandHalf, kSkyW, 1, 5);
        _rect(c, 0, b.bandY + StarBoss.bandHalf - 1, kSkyW, 1, 5);
      }
    }
    if (sim.frame % 10 < 6) {
      for (final (mx, my) in b.marks) {
        _rect(c, mx - 5, my - 5, 10, 10, 5);
        _rect(c, mx - 3, my - 3, 6, 6, 7);
      }
    }
    final telling = b.mode == StarMode.tell;
    final shake = telling || b.mode == StarMode.beaten ? (b.timer % 4 < 2 ? -1.0 : 1.0) : 0.0;
    final x = b.x + shake;
    final y = b.y + (s.reduceMotion ? 0 : math.sin(s.time * 3) * 2);
    if (telling && b.attack == StarAttack.dive && sim.frame % 10 < 6) {
      _rect(c, b.x - StarBoss.half, y + 20, StarBoss.half * 2, 240, 5, 0.3);
    }
    for (final p in b.parts) {
      _rect(c, math.min(x, x + p.dx), y + p.dy * 0.6 - 2, p.dx.abs(), 4, 2);
    }
    if (!(b.second && b.flash > 0)) _put(c, StarSprites.bosses[b.world], x, y, scale: 2);
    for (final p in b.parts) {
      if (p.flash > 0 && sim.frame % 4 < 2) continue;
      _put(c, StarSprites.parts[b.world], x + p.dx, y + p.dy, scale: 2);
    }
    if (telling) {
      _rect(c, b.x - 2, y - 28, 4, 9, 0);
      _rect(c, b.x - 1, y - 27, 2, 4, 7);
      _rect(c, b.x - 1, y - 22, 2, 2, 7);
    }
    if (b.weak) {
      // Brackets around the open core.
      final r = 26.0 + sim.frame ~/ 8 % 2 * 2;
      for (final (sx, sy) in const [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)]) {
        final ex = b.x + sx * r;
        final ey = y + sy * 18;
        _rect(c, sx < 0 ? ex : ex - 8, ey, 8, 2, 7);
        _rect(c, sx < 0 ? ex : ex - 2, sy < 0 ? ey : ey - 6, 2, 8, 7);
      }
    }
  }

  void _hud(Canvas c) {
    _rect(c, 0, 0, kSkyW, sim.boss == null ? 13 : 32, 0, 0.55);
    hud.paint(c, sim);
    for (var i = 0; i < sim.bombs; i++) {
      _put(c, StarSprites.miniBomb, 42.0 + i * 6, 7);
    }
    if (sim.multiplier > 1) TinyDigits.draw(c, 'x${sim.multiplier}', 90, 4, pc(P.yellow));
    if (sim.stage.isPost) TinyDigits.draw(c, '${sim.score}', 150, 4, pc(P.white));
  }
}
