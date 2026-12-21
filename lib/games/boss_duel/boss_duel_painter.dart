import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/boss_duel/boss_duel_logic.dart';

/// Control and arena geometry, shared by painting and hit testing.
abstract final class DuelLayout {
  static const Rect left = Rect.fromLTWH(3, 242, 56, 36);
  static const Rect jump = Rect.fromLTWH(62, 242, 56, 36);
  static const Rect right = Rect.fromLTWH(121, 242, 56, 36);
  static const Rect strike = Rect.fromLTWH(3, 281, 115, 36);
  static const Rect potion = Rect.fromLTWH(121, 281, 56, 36);
  static const lanes = [36.0, 90.0, 144.0];
  static const horizon = 98.0;
  static const ground = 212.0;
}

abstract final class DuelSprites {
  static const Sprite arrow = [
    '....4...',
    '...44...',
    '..444444',
    '.4444444',
    '.4444444',
    '..444444',
    '...44...',
    '....4...',
  ];
  static final Sprite arrowRight = mirrorSprite(arrow);
  static const Sprite arrowUp = [
    '...44...',
    '..4444..',
    '.444444.',
    '44444444',
    '..4444..',
    '..4444..',
    '..4444..',
    '..4444..',
  ];
  static const Sprite sword = [
    '......44',
    '.....443',
    '....443.',
    '7..443..',
    '.7443...',
    '..77....',
    '.f.7....',
    'f...7...',
  ];
  static const Sprite potion = [
    '..ffff..',
    '...44...',
    '...44...',
    '..4554..',
    '.455554.',
    '45545554',
    '45555554',
    '.444444.',
  ];
  static const Sprite puff = [
    '...444..',
    '.444444.',
    '44444433',
    '44444433',
    '44444433',
    '34444333',
    '.3333333',
    '..333...',
  ];
  static const Sprite puffSmall = ['.44.', '4443', '4433', '.33.'];
  static const Sprite slash = [
    '........44..',
    '......4444..',
    '....44444...',
    '...4444.....',
    '..4444......',
    '.4444.......',
    '.444........',
    '444.........',
    '44..........',
    '4...........',
  ];
  static const Sprite dizzy = ['..7..', '.777.', '77777', '.777.', '.7.7.'];
}

/// Draws the whole fight. Repaints on every tick of the frame notifier.
class DuelPainter extends CustomPainter {
  DuelPainter({
    required this.duel,
    required this.look,
    required this.reduceMotion,
    required this.clock,
    required this.shake,
    required this.hurtFlash,
    required this.bossFlash,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final Duel duel;
  final HeroLook look;
  final bool reduceMotion;
  final double Function() clock;
  final Offset Function() shake;

  /// Seconds left of the hero or boss blink.
  final double Function() hurtFlash;
  final double Function() bossFlash;

  static final Paint _p = pixelPaint();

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
      ..translate(o.dx, o.dy);
    _arena(canvas);
    _boss(canvas, t);
    _danger(canvas, t);
    _hero(canvas, t);
    _props(canvas, t);
    canvas.restore();
    _bars(canvas);
    _buttons(canvas);
  }

  void _arena(Canvas c) {
    final b = duel.boss;
    _rect(c, b.wall, -4, -4, 188, DuelLayout.horizon + 4);
    // Brick hints on the back wall.
    final brick = b.wall == P.ink ? P.navy : P.ink;
    for (var y = 28; y < 90; y += 12) {
      for (var x = (y ~/ 12).isEven ? 4 : 18; x < 180; x += 28) {
        _rect(c, brick, x.toDouble(), y.toDouble(), 9, 1);
      }
    }
    _rect(c, P.navy, -4, DuelLayout.horizon, 188, 230);
    _rect(c, b.floor, -4, DuelLayout.horizon, 188, 3);
    // Floor flagstones widen towards the hero.
    var y = DuelLayout.horizon + 10;
    for (var i = 0; i < 6; i++) {
      _rect(c, P.ink, -4, y, 188, 2);
      for (var x = 90.0 % (22 + i * 6); x < 180; x += 22 + i * 6) {
        _rect(c, P.ink, x + (i.isEven ? 0 : 11 + i * 3), y, 2, 12.0 + i * 3);
      }
      y += 12 + i * 3;
    }
    _rect(c, b.floor, -4, 220, 188, 2);
  }

  void _boss(Canvas c, double t) {
    final d = duel;
    final h = d.boss.sprite.length * 2.0;
    var y = DuelLayout.horizon + 4 - h;
    var x = 58.0;
    if (d.mode == DuelMode.won) {
      _poof(c, t, y);
      return;
    }
    var sprite = d.boss.sprite;
    switch (d.mode) {
      case DuelMode.intro:
        final p = reduceMotion ? 1.0 : (d.modeProgress * 1.6).clamp(0.0, 1.0);
        y -= ((1 - p) * 80).roundToDouble();
      case DuelMode.tell:
        sprite = d.boss.tellSprite;
        // Leans back, then lunges in the last fifth.
        y += d.modeProgress > 0.8 ? 6 : -4;
      case DuelMode.roar:
        sprite = d.boss.tellSprite;
        if (!reduceMotion) x += (t * 20).floor().isEven ? -2 : 2;
      case DuelMode.open:
        y += 4;
        if (!reduceMotion) x += (t * 4).floor().isEven ? -2 : 0;
      case DuelMode.gap || DuelMode.lost || DuelMode.won:
        if (d.sinceImpact < 0.2) {
          sprite = d.boss.tellSprite;
          y += 6;
        } else {
          y += (t * 2.5).floor().isEven ? 0 : 2;
        }
    }
    _rect(c, P.ink, 66, DuelLayout.horizon + 3, 48, 4);
    final blink = bossFlash() > 0 && !reduceMotion && (t * 24).floor().isEven;
    if (!blink) SpriteAtlas.instance.draw(c, sprite, x, y, scale: 2);
    if (d.mode == DuelMode.open) {
      for (var i = 0; i < 3; i++) {
        final k = ((t * 3).floor() + i) % 3;
        SpriteAtlas.instance.draw(c, DuelSprites.dizzy, 66.0 + i * 20, 26 + (k == 0 ? 0 : 3), scale: 2);
      }
    }
    if (d.mode == DuelMode.open && strikeShown) {
      SpriteAtlas.instance.draw(c, DuelSprites.slash, 72, DuelLayout.horizon - 40, scale: 3);
    }
  }

  bool get strikeShown => duel.strikeLeft > duel.strikeTime * 0.55 && duel.stance == Stance.center;

  void _poof(Canvas c, double t, double top) {
    final frame = (t * 6).floor();
    for (var i = 0; i < 7; i++) {
      final dx = const [0, 26, 48, 10, 36, 22, 54][i].toDouble();
      final dy = const [10, 0, 14, 34, 30, 48, 44][i].toDouble();
      final big = reduceMotion || (frame + i) % 3 != 0;
      SpriteAtlas.instance.draw(c, big ? DuelSprites.puff : DuelSprites.puffSmall, 58 + dx, top + dy, scale: 2);
    }
  }

  void _danger(Canvas c, double t) {
    final a = duel.attack;
    if (a == null) return;
    final late = duel.modeProgress > 0.7;
    final on = reduceMotion || late || (t * 10).floor().isEven;
    for (var lane = 0; lane < 3; lane++) {
      if (!a.hitsLane(lane)) continue;
      final x = DuelLayout.lanes[lane] - 25;
      final h = a == Attack.sweep ? 6.0 : 14.0;
      final y = DuelLayout.ground + 6 - h;
      _rect(c, on ? P.red : P.brown, x, y, 50, h);
      // Hatching, so the zone reads without colour.
      for (var i = 2.0; i < 48; i += 8) {
        _rect(c, P.yellow, x + i, y + 2, 4, h - 4);
      }
    }
  }

  void _hero(Canvas c, double t) {
    final d = duel;
    if (d.mode == DuelMode.lost) {
      // Lying down for a nap.
      c
        ..save()
        ..translate(DuelLayout.lanes[1] - 16, DuelLayout.ground + 2)
        ..rotate(-1.5707963267948966);
      SpriteAtlas.instance.draw(c, look.idle, 0, 0, scale: 2);
      c.restore();
      return;
    }
    var x = DuelLayout.lanes[1];
    var y = DuelLayout.ground;
    var sprite = look.idle;
    // Quick slide out and back.
    final k = d.stance == Stance.center ? 0.0 : (d.stanceTime / 0.08).clamp(0.0, 1.0);
    switch (d.stance) {
      case Stance.left:
        x += ((DuelLayout.lanes[0] - DuelLayout.lanes[1]) * k).roundToDouble();
        sprite = look.walkLeft;
      case Stance.right:
        x += ((DuelLayout.lanes[2] - DuelLayout.lanes[1]) * k).roundToDouble();
        sprite = look.walk;
      case Stance.air:
        y -= (34 * k).roundToDouble();
        sprite = look.walk;
      case Stance.center:
        if (strikeShown && d.mode == DuelMode.open) {
          y = DuelLayout.horizon + 50;
          sprite = look.walk;
        } else if (strikeShown) {
          y -= 8;
        }
    }
    _rect(c, P.ink, x - 11, DuelLayout.ground - 1, 22, 3);
    if (hurtFlash() > 0 && (reduceMotion ? hurtFlash() > 0.3 : (t * 20).floor().isEven)) return;
    SpriteAtlas.instance.draw(c, sprite, x - 16, y - 32, scale: 2);
  }

  void _props(Canvas c, double t) {
    final d = duel;
    final prop = d.boss.prop;
    final a = d.attack;
    if (a != null) {
      final p = d.modeProgress;
      final drop = p < 0.75 ? 0.0 : (p - 0.75) / 0.25;
      if (a == Attack.sweep) {
        final x = -2 + (drop * 60).roundToDouble();
        final hop = reduceMotion ? 0.0 : ((t * 10).floor().isEven ? 2.0 : 0.0);
        SpriteAtlas.instance.draw(c, prop, x, DuelLayout.ground - 22 - hop, scale: 3);
        return;
      }
      final wobble = reduceMotion || drop > 0 ? 0.0 : ((t * 12).floor().isEven ? 1.0 : -1.0);
      for (var lane = 0; lane < 3; lane++) {
        if (!a.hitsLane(lane)) continue;
        SpriteAtlas.instance.draw(
          c,
          prop,
          DuelLayout.lanes[lane] - 12 + wobble,
          122 + (drop * 48).roundToDouble(),
          scale: 3,
        );
      }
      return;
    }
    // Just after the hit: the prop bursts, or rolls away.
    final last = d.lastAttack;
    if (last == null || d.sinceImpact > 0.18) return;
    if (last == Attack.sweep) {
      final x = 60 + (d.sinceImpact / 0.18 * 124).roundToDouble();
      SpriteAtlas.instance.draw(c, prop, x, DuelLayout.ground - 22, scale: 3);
      return;
    }
    for (var lane = 0; lane < 3; lane++) {
      if (!last.hitsLane(lane)) continue;
      SpriteAtlas.instance.draw(c, DuelSprites.puff, DuelLayout.lanes[lane] - 12, DuelLayout.ground - 20, scale: 3);
    }
  }

  void _bars(Canvas c) {
    final d = duel;
    _bar(c, 4, 14, 172, 8, d.bossHp / d.bossMaxHp, P.red);
    // Phase marks at 66% and 33%.
    _rect(c, P.white, 4 + 57, 14, 1, 8);
    _rect(c, P.white, 4 + 115, 14, 1, 8);
    SpriteAtlas.instance.draw(c, Sprites.heart, 4, 229);
    final ratio = d.hp / d.maxHp;
    _bar(c, 14, 228, 112, 8, ratio, ratio > 0.35 ? P.green : P.orange);
  }

  void _bar(Canvas c, double x, double y, double w, double h, double v, int color) {
    _rect(c, P.slate, x, y, w, h);
    _rect(c, P.navy, x + 1, y + 1, w - 2, h - 2);
    final fill = ((w - 2) * v.clamp(0.0, 1.0)).ceilToDouble();
    if (fill > 0) _rect(c, color, x + 1, y + 1, fill, h - 2);
  }

  void _buttons(Canvas c) {
    final d = duel;
    final a = d.spec.hints ? d.attack : null;
    bool lit(Stance s) => a != null && a != Attack.pincer && a.safe.contains(s);
    _button(c, DuelLayout.left, P.blue, down: d.stance == Stance.left, lit: lit(Stance.left));
    _button(c, DuelLayout.jump, P.blue, down: d.stance == Stance.air, lit: lit(Stance.air));
    _button(c, DuelLayout.right, P.blue, down: d.stance == Stance.right, lit: lit(Stance.right));
    final open = d.mode == DuelMode.open;
    _button(c, DuelLayout.strike, open ? P.red : P.slate, down: d.strikeLeft > 0, lit: open);
    _button(c, DuelLayout.potion, d.canDrink ? P.forest : P.slate, down: false, lit: false);
    final atlas = SpriteAtlas.instance;
    atlas
      ..draw(c, DuelSprites.arrow, 23, 252, scale: 2)
      ..draw(c, DuelSprites.arrowUp, 82, 252, scale: 2)
      ..draw(c, DuelSprites.arrowRight, 141, 252, scale: 2)
      ..draw(c, DuelSprites.sword, 14, 291, scale: 2)
      ..draw(c, DuelSprites.potion, 127, 291, scale: 2);
  }

  void _button(Canvas c, Rect r, int color, {required bool down, required bool lit}) {
    _p.color = pc(P.ink);
    c.drawRect(r, _p);
    final face = down ? r.translate(0, 2) : r;
    _p.color = pc(color);
    c.drawRect(Rect.fromLTWH(face.left, face.top, face.width, face.height - 3), _p);
    _p.color = pc(lit ? P.yellow : P.white);
    strokeRectPx(c, Rect.fromLTWH(face.left, face.top, face.width, face.height - 3), _p);
    if (lit) strokeRectPx(c, Rect.fromLTWH(face.left + 1, face.top + 1, face.width - 2, face.height - 5), _p);
  }

  @override
  bool shouldRepaint(DuelPainter old) => true;
}
