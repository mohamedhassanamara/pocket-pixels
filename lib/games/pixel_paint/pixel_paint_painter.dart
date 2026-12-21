import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_logic.dart';

/// 3x5 digits 1..8 in two shades ('3' grey, '4' white) for cell numbers.
Sprite _digit(int d, String ink) => [
  for (final row in const [
    ['.4.', '44.', '.4.', '.4.', '444'],
    ['44.', '..4', '.4.', '4..', '444'],
    ['44.', '..4', '.4.', '..4', '44.'],
    ['4.4', '4.4', '444', '..4', '..4'],
    ['444', '4..', '44.', '..4', '44.'],
    ['.44', '4..', '444', '4.4', '444'],
    ['444', '..4', '.4.', '.4.', '.4.'],
    ['444', '4.4', '444', '4.4', '444'],
  ][d - 1])
    row.replaceAll('4', ink),
];

final List<Sprite> kDigitsDim = [for (var d = 1; d <= 8; d++) _digit(d, '3')];
final List<Sprite> kDigitsBright = [for (var d = 1; d <= 8; d++) _digit(d, '4')];

class PaintLayout {
  PaintLayout(this.level)
    : cell = math.min(14, 172 ~/ level.size).toDouble(),
      swatch = math.min(22, 176 ~/ math.max(1, level.colors.length)).toDouble() {
    left = ((kGameSize.width - level.size * cell) / 2).floorToDouble();
    legendLeft = ((kGameSize.width - level.colors.length * swatch) / 2).floorToDouble();
  }

  final PaintLevel level;
  final double cell;
  final double swatch;
  late final double left;
  late final double legendLeft;
  static const top = 24.0;
  static const legendTop = 226.0;
  double get titleTop => 8;

  int? cellAt(Offset p) {
    final c = ((p.dx - left) / cell).floor();
    final r = ((p.dy - top) / cell).floor();
    if (c < 0 || r < 0 || c >= level.size || r >= level.size) return null;
    return r * level.size + c;
  }

  /// Legend swatches have a tall, forgiving touch area.
  int? legendHit(Offset p) {
    if (p.dy < legendTop - 8 || p.dy > legendTop + swatch + 24) return null;
    final i = ((p.dx - legendLeft) / swatch).floor();
    if (i < 0 || i >= level.colors.length) return null;
    return i;
  }
}

class PaintPainter extends CustomPainter {
  PaintPainter(this.logic, this.layout);

  final PaintLogic logic;
  final PaintLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, pixelPaint(pc(P.navy)));
    final level = logic.level;
    final n = level.size;
    final c = layout.cell;
    final frame = Rect.fromLTWH(layout.left - 2, PaintLayout.top - 2, n * c + 4, n * c + 4);
    strokeRectPx(canvas, frame, pixelPaint(pc(P.lilac)));
    final idle = pixelPaint(pc(P.ink));
    final hot = pixelPaint(pc(P.slate));
    final atlas = SpriteAtlas.instance;
    final paints = [for (final col in level.colors) pixelPaint(pc(col))];
    final digitX = ((c - 3) / 2).floorToDouble();
    final digitY = ((c - 5) / 2).floorToDouble();
    for (var i = 0; i < level.target.length; i++) {
      final t = level.target[i];
      if (t < 0) continue;
      final x = layout.left + (i % n) * c;
      final y = PaintLayout.top + (i ~/ n) * c;
      if (logic.painted[i]) {
        canvas.drawRect(Rect.fromLTWH(x, y, c, c), paints[t]);
        continue;
      }
      final sel = t == logic.selected;
      canvas.drawRect(Rect.fromLTWH(x, y, c - 1, c - 1), sel ? hot : idle);
      if (t < 8) atlas.draw(canvas, sel ? kDigitsBright[t] : kDigitsDim[t], x + digitX, y + digitY);
    }
    _legend(canvas, paints);
    _preview(canvas, paints);
  }

  void _legend(Canvas canvas, List<Paint> paints) {
    final s = layout.swatch;
    final atlas = SpriteAtlas.instance;
    for (var k = 0; k < paints.length; k++) {
      final x = layout.legendLeft + k * s;
      final box = Rect.fromLTWH(x + 1, PaintLayout.legendTop, s - 2, s - 2);
      canvas.drawRect(box, paints[k]);
      final done = logic.numberDone(k);
      if (k == logic.selected && !done) {
        strokeRectPx(canvas, box.inflate(2), pixelPaint(pc(P.white)));
      }
      final dx = (box.center.dx - 1.5).floorToDouble();
      final dy = PaintLayout.legendTop + s + 2;
      if (k < 8) atlas.draw(canvas, done ? kDigitsDim[k] : kDigitsBright[k], dx, dy);
      if (done) {
        // A small check mark in the swatch.
        final ink = pixelPaint(pc(P.navy));
        final cx = box.center.dx.floorToDouble();
        final cy = box.center.dy.floorToDouble();
        for (var j = 0; j < 3; j++) {
          canvas.drawRect(Rect.fromLTWH(cx - 3 + j, cy + j - 1, 1, 1), ink);
        }
        for (var j = 0; j < 4; j++) {
          canvas.drawRect(Rect.fromLTWH(cx + j, cy + 1 - j, 1, 1), ink);
        }
      }
    }
  }

  /// Tiny live preview of the picture, one pixel per painted cell.
  void _preview(Canvas canvas, List<Paint> paints) {
    final n = logic.level.size;
    const scale = 1.0;
    final ox = ((kGameSize.width - n * scale) / 2).floorToDouble();
    final oy = 300 - n * scale;
    strokeRectPx(canvas, Rect.fromLTWH(ox - 1, oy - 1, n * scale + 2, n * scale + 2), pixelPaint(pc(P.ink)));
    for (var i = 0; i < logic.painted.length; i++) {
      final t = logic.level.target[i];
      if (t < 0 || !logic.painted[i]) continue;
      canvas.drawRect(Rect.fromLTWH(ox + (i % n) * scale, oy + (i ~/ n) * scale, scale, scale), paints[t]);
    }
  }

  @override
  bool shouldRepaint(PaintPainter old) => true;
}
