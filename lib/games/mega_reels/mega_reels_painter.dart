import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_logic.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_sprites.dart';

/// Draws the five reels, the winning line and the small legend.
class MegaPainter extends CustomPainter {
  MegaPainter({
    required this.positions,
    required this.win,
    required this.showGifts,
    required this.previewLines,
    required this.free,
  });

  final List<double> positions;
  final LineWin? win;
  final bool showGifts;

  /// Draws the first N lines while the player picks them.
  final int previewLines;
  final bool free;

  static const double cellW = 34;
  static const double cellH = 32;
  static const double left = 5;
  static const double top = 34;

  static const List<int> _lineColors = [P.yellow, P.pink, P.green, P.orange, P.teal, P.lilac, P.red, P.white, P.sand];

  static final Paint _fill = pixelPaint();

  static void _rect(Canvas c, double x, double y, double w, double h, int color) =>
      c.drawRect(Rect.fromLTWH(x, y, w, h), _fill..color = pc(color));

  static double _cx(int reel) => left + reel * cellW + cellW / 2;
  static double _cy(int row) => top + row * cellH + cellH / 2;

  @override
  void paint(Canvas canvas, Size size) {
    const w = cellW * MegaModel.reels;
    const h = cellH * MegaModel.rows;
    _rect(canvas, left - 4, top - 5, w + 8, h + 10, free ? P.pink : P.blue);
    _rect(canvas, left - 2, top - 3, w + 4, h + 6, P.navy);
    const window = Rect.fromLTWH(left, top, w, h);
    canvas
      ..save()
      ..clipRect(window);
    for (var reel = 0; reel < MegaModel.reels; reel++) {
      _reel(canvas, reel);
    }
    canvas.restore();
    for (var l = 0; l < previewLines; l++) {
      _line(canvas, l);
    }
    final shown = win;
    if (shown != null) {
      _line(canvas, shown.line, shown.count);
      for (var reel = 0; reel < shown.count; reel++) {
        _boxed(canvas, reel, MegaModel.paylines[shown.line][reel], _lineColors[shown.line % _lineColors.length]);
      }
    }
    if (showGifts) _gifts(canvas);
    SpriteAtlas.instance
      ..draw(canvas, MegaSprites.wild, 10, 165)
      ..draw(canvas, MegaSprites.scatter, 10, 180);
  }

  void _reel(Canvas canvas, int reel) {
    final x = left + reel * cellW;
    _rect(canvas, x, top, cellW - 1, cellH * MegaModel.rows, P.ink);
    final pos = positions[reel];
    final base = pos.floor();
    for (var k = -2; k <= 2; k++) {
      final y = (top + cellH * (1 + base + k - pos)).roundToDouble();
      _symbol(canvas, MegaModel.at(reel, base + k + MegaModel.stops, 1), x, y);
    }
  }

  void _symbol(Canvas canvas, MegaSymbol s, double x, double y) =>
      SpriteAtlas.instance.draw(canvas, MegaSprites.symbols[s.index], x + 5, y + 4, scale: 2);

  /// The symbol again on top of the line, in a two-pixel frame.
  void _boxed(Canvas canvas, int reel, int row, int color) {
    final x = left + reel * cellW;
    final y = top + row * cellH;
    final box = Rect.fromLTWH(x + 2, y + 1, 30, 30);
    canvas.drawRect(box, _fill..color = pc(P.navy));
    strokeRectPx(canvas, box, _fill..color = pc(color));
    strokeRectPx(canvas, box.deflate(1), _fill);
    _symbol(canvas, MegaModel.at(reel, positions[reel].round() % MegaModel.stops + MegaModel.stops, row), x, y);
  }

  void _gifts(Canvas canvas) {
    for (var reel = 0; reel < MegaModel.reels; reel++) {
      for (var row = 0; row < MegaModel.rows; row++) {
        final stop = positions[reel].round() % MegaModel.stops + MegaModel.stops;
        if (MegaModel.at(reel, stop, row) == MegaSymbol.scatter) _boxed(canvas, reel, row, P.pink);
      }
    }
  }

  /// A payline as stepped pixels, with a dark edge so it reads on any symbol.
  /// It ends with the last reel that pays, so it never points at other symbols.
  void _line(Canvas canvas, int line, [int reels = MegaModel.reels]) {
    final rows = MegaModel.paylines[line];
    final color = _lineColors[line % _lineColors.length];
    // Lines that share a row are nudged apart a little.
    final nudge = previewLines > 0 ? (line % 5 - 2) * 2.0 : 0.0;
    for (final edge in const [true, false]) {
      final grow = edge ? 1.0 : 0.0;
      final c = edge ? P.navy : color;
      _rect(canvas, left, _cy(rows[0]) + nudge - 1 - grow, cellW / 2, 2 + 2 * grow, c);
      if (reels == MegaModel.reels) {
        _rect(canvas, _cx(4), _cy(rows[4]) + nudge - 1 - grow, cellW / 2 - 1, 2 + 2 * grow, c);
      }
      for (var reel = 0; reel < reels - 1; reel++) {
        final from = _cy(rows[reel]) + nudge;
        final to = _cy(rows[reel + 1]) + nudge;
        final step = (to - from) * 2 / cellW;
        for (var i = 0; i < cellW ~/ 2; i++) {
          final a = (from + step * i).roundToDouble();
          final b = (from + step * (i + 1)).roundToDouble();
          final y = math.min(a, b);
          _rect(canvas, _cx(reel) + i * 2 - grow, y - 1 - grow, 2 + 2 * grow, (a - b).abs() + 2 + 2 * grow, c);
        }
      }
    }
  }

  @override
  bool shouldRepaint(MegaPainter old) => true;
}
