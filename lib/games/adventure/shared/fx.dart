import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

class _Bit {
  _Bit(this.x, this.y, this.vx, this.vy, this.color, this.life);

  double x;
  double y;
  double vx;
  double vy;
  final int color;
  double life;
}

class _Word {
  _Word(this.x, this.y, this.painter);

  final double x;
  double y;
  final TextPainter painter;
  double life = 0.8;
}

/// Short-lived pixels and texts, in world coordinates.
class StageFx {
  final List<_Bit> _bits = [];
  final List<_Word> _words = [];
  int _n = 0;

  static final Paint _p = pixelPaint();

  @visibleForTesting
  int get count => _bits.length + _words.length;

  void add(Cue c) {
    final text = c.text;
    if (text != null) {
      if (_words.length > 8) _words.removeAt(0).painter.dispose();
      _words.add(
        _Word(
          c.x,
          c.y,
          TextPainter(
            text: TextSpan(
              text: text,
              style: pixelStyle(size: 7, color: pc(c.color), height: 1),
            ),
            textDirection: TextDirection.ltr,
          )..layout(),
        ),
      );
      return;
    }
    for (var i = 0; i < c.count && _bits.length < 160; i++) {
      final a = (i + (_n % 7) / 7) * 2 * math.pi / c.count;
      final v = 26.0 + (_n * 37 + i * 53) % 34;
      _bits.add(_Bit(c.x, c.y, math.cos(a) * v, math.sin(a) * v - 12, c.color, 0.32 + (i * 29 % 20) / 100));
    }
    _n++;
  }

  void update(double dt) {
    for (final b in _bits) {
      b
        ..x += b.vx * dt
        ..y += b.vy * dt
        ..vy += 120 * dt
        ..life -= dt;
    }
    _bits.removeWhere((b) => b.life <= 0);
    for (final w in _words) {
      w
        ..y -= 18 * dt
        ..life -= dt;
      if (w.life <= 0) w.painter.dispose();
    }
    _words.removeWhere((w) => w.life <= 0);
  }

  void paint(Canvas canvas) {
    for (final b in _bits) {
      final s = b.life > 0.25 ? 3.0 : (b.life > 0.12 ? 2.0 : 1.0);
      canvas.drawRect(
        Rect.fromLTWH((b.x - s / 2).roundToDouble(), (b.y - s / 2).roundToDouble(), s, s),
        _p..color = pc(b.color),
      );
    }
    for (final w in _words) {
      final at = Offset((w.x - w.painter.width / 2).roundToDouble(), w.y.roundToDouble());
      Mirror.upright(canvas, at.dx, w.painter.width, () => w.painter.paint(canvas, at));
    }
  }

  void dispose() {
    for (final w in _words) {
      w.painter.dispose();
    }
    _words.clear();
  }
}
