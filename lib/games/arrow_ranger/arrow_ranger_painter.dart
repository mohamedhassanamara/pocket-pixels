import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_logic.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_sprites.dart';

/// Upgrade card rectangles, shared by painting and hit testing.
abstract final class PickLayout {
  static const List<Rect> cards = [
    Rect.fromLTWH(6, 84, 168, 46),
    Rect.fromLTWH(6, 136, 168, 46),
    Rect.fromLTWH(6, 188, 168, 46),
  ];
}

/// Records the meadow, path and gate once per level.
ui.Picture recordMeadow(int seed) {
  final recorder = ui.PictureRecorder();
  final c = Canvas(recorder);
  final p = pixelPaint();
  void rect(int color, double x, double y, double w, double h) {
    p.color = pc(color);
    c.drawRect(Rect.fromLTWH(x, y, w, h), p);
  }

  final rng = SeededRng(seed ^ 0x77);
  rect(P.forest, -4, -4, 188, 328);
  // A dirt path wanders down to the gate.
  var x = 70.0;
  for (var y = 0.0; y < RangerWorld.gateY; y += 4) {
    x = (x + rng.range(-2, 2)).clamp(52, 88);
    final toGate = y > 200 ? (68 - x) * (y - 200) / 50 : 0;
    rect(P.brown, (x + toGate).roundToDouble(), y, 44, 4);
  }
  for (var i = 0; i < 26; i++) {
    final fx = rng.range(2, 172).toDouble();
    final fy = rng.range(18, 236).toDouble();
    SpriteAtlas.instance.draw(c, rng.chance(0.3) ? RangerSprites.flower : RangerSprites.tuft, fx, fy);
  }
  for (var i = 0; i < 6; i++) {
    final left = i.isEven;
    final tx = left ? rng.range(-6, 6) : rng.range(162, 174);
    SpriteAtlas.instance.draw(c, RangerSprites.tree, tx.toDouble(), 24.0 + i * 34);
  }
  // Wall and gate.
  const top = RangerWorld.gateY;
  rect(P.slate, -4, top, 188, 80);
  rect(P.grey, -4, top, 188, 5);
  for (var bx = 0.0; bx < 180; bx += 12) {
    rect(P.grey, bx + 1, top - 5, 7, 5);
  }
  for (var row = 0; row < 7; row++) {
    for (var bx = row.isEven ? 0.0 : 9.0; bx < 180; bx += 18) {
      rect(P.ink, bx, top + 10 + row * 9, 1, 8);
    }
    rect(P.ink, -4, top + 9 + row * 9, 188, 1);
  }
  rect(P.brown, 72, top + 28, 36, 46);
  for (var k = 0; k < 4; k++) {
    rect(P.navy, 72.0 + k * 12, top + 28, 1, 46);
  }
  rect(P.yellow, 86, top + 48, 3, 3);
  return recorder.endRecording();
}

class RangerPainter extends CustomPainter {
  RangerPainter({
    required this.world,
    required this.look,
    required this.meadow,
    required this.reduceMotion,
    required this.clock,
    required this.shake,
    required super.repaint,
  });

  final RangerWorld world;
  final HeroLook look;
  final ui.Picture meadow;
  final bool reduceMotion;
  final double Function() clock;
  final Offset Function() shake;

  static final Paint _p = pixelPaint();
  static final Paint _white = pixelPaint()..colorFilter = const ColorFilter.mode(Color(0xFFFFFFFF), BlendMode.srcIn);

  void _rect(Canvas c, int color, double x, double y, double w, double h) {
    _p.color = pc(color);
    c.drawRect(Rect.fromLTWH(x, y, w, h), _p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock();
    final o = shake();
    canvas
      ..save()
      ..translate(o.dx, o.dy)
      ..drawPicture(meadow);
    _foes(canvas, t);
    if (world.drawing) _aimLine(canvas);
    _arrows(canvas);
    _puffs(canvas);
    _hero(canvas);
    canvas.restore();
    _hud(canvas);
    if (world.mode == RangerMode.pick) _cards(canvas);
  }

  void _foes(Canvas c, double t) {
    for (final f in world.foes) {
      if (!f.active) continue;
      final frames = RangerSprites.foes[f.kind]!;
      final sprite = frames[(f.age * 5).floor() % 2];
      final w = sprite.spriteWidth;
      final h = sprite.spriteHeight;
      final x = (f.x - w / 2).roundToDouble();
      final y = (f.y - h / 2).roundToDouble();
      _rect(c, P.ink, x + 2, y + h - 1, w - 4, 2);
      final flash = f.hurt > 0 && !reduceMotion;
      SpriteAtlas.instance.draw(c, sprite, x, y, paint: flash ? _white : null);
      if (f.slow > 0) _rect(c, P.teal, x + w / 2 - 3, y + h, 6, 2);
      if (f.hp < f.maxHp) {
        _rect(c, P.navy, x, y - 4, w.toDouble(), 3);
        _rect(c, P.red, x + 1, y - 3, ((w - 2) * f.hp / f.maxHp).ceilToDouble(), 1);
      }
    }
  }

  void _aimLine(Canvas c) {
    final full = world.charge >= 1;
    final dx = math.sin(world.aim);
    final dy = -math.cos(world.aim);
    for (var d = 16.0; d < 270; d += 9) {
      final x = RangerWorld.bowX + dx * d;
      final y = RangerWorld.bowY + dy * d;
      if (y < 0 || x < 0 || x > 180) break;
      final s = full ? 3.0 : 2.0;
      _rect(c, full ? P.yellow : P.white, x.roundToDouble(), y.roundToDouble(), s, s);
    }
  }

  void _arrows(Canvas c) {
    for (final a in world.arrows) {
      if (!a.active) continue;
      final v = math.sqrt(a.dx * a.dx + a.dy * a.dy);
      final ux = a.dx / v;
      final uy = a.dy / v;
      for (var k = 0; k < 6; k++) {
        final color = k == 0
            ? P.white
            : k == 5
            ? P.red
            : P.sand;
        final s = k == 0 || k == 5 ? 3.0 : 2.0;
        _rect(c, color, (a.x - ux * k * 2).roundToDouble() - 1, (a.y - uy * k * 2).roundToDouble() - 1, s, s);
      }
    }
  }

  void _puffs(Canvas c) {
    for (final p in world.puffs) {
      if (p.left <= 0) continue;
      final small = p.left < 0.12;
      final s = small ? RangerSprites.puffSmall : RangerSprites.puff;
      final scale = p.big ? 2.0 : 1.0;
      SpriteAtlas.instance.draw(
        c,
        s,
        (p.x - s.spriteWidth * scale / 2).roundToDouble(),
        (p.y - s.spriteHeight * scale / 2).roundToDouble(),
        scale: scale,
      );
    }
  }

  void _hero(Canvas c) {
    final left = world.aim < -0.05;
    final sprite = world.drawing ? (left ? look.walkLeft : look.walk) : (left ? look.idleLeft : look.idle);
    // The hero stands on a little platform on the wall.
    _rect(c, P.brown, 76, RangerWorld.bowY + 11, 28, 4);
    SpriteAtlas.instance.draw(c, sprite, RangerWorld.bowX - 8, RangerWorld.bowY - 5);
    if (world.drawing) {
      _rect(c, P.navy, 79, RangerWorld.bowY - 10, 22, 4);
      _rect(
        c,
        world.charge >= 1 ? P.yellow : P.white,
        80,
        RangerWorld.bowY - 9,
        (20 * world.charge).roundToDouble(),
        2,
      );
    }
  }

  void _hud(Canvas c) {
    _rect(c, P.navy, 0, 0, 180, 14);
    _rect(c, P.navy, 4, 303, 172, 14);
    final v = world.gate / world.gateMax;
    _rect(c, P.slate, 44, 306, 82, 8);
    _rect(c, v > 0.4 ? P.green : P.orange, 45, 307, (80 * v).ceilToDouble(), 6);
  }

  void _cards(Canvas c) {
    _rect(c, P.navy, 0, 56, 180, 184);
    _rect(c, P.yellow, 0, 56, 180, 1);
    _rect(c, P.yellow, 0, 239, 180, 1);
    for (var i = 0; i < world.offers.length; i++) {
      final r = PickLayout.cards[i];
      _rect(c, P.ink, r.left, r.top, r.width, r.height);
      _p.color = pc(P.blue);
      strokeRectPx(c, r, _p);
      SpriteAtlas.instance.draw(c, RangerSprites.upgrades[world.offers[i]]!, r.left + 7, r.top + 11, scale: 3);
    }
  }

  @override
  bool shouldRepaint(RangerPainter old) => true;
}
