import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_logic.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_sprites.dart';

/// Draws the prize legend and the card with whatever foil is left on it.
class ScratchPainter extends CustomPainter {
  ScratchPainter({
    required this.theme,
    required this.card,
    required this.foil,
    required this.origin,
    required this.showWin,
    required this.bright,
  });

  final ScratchTheme theme;

  /// Null before the first card of a theme: a sample card under full foil.
  final ScratchCard? card;
  final ScratchFoil foil;
  final Offset origin;
  final bool showWin;
  final bool bright;

  static final Paint _fill = pixelPaint();

  static int themeColor(ScratchTheme t) => switch (t) {
    ScratchTheme.garden => P.green,
    ScratchTheme.ocean => P.teal,
    ScratchTheme.space => P.lilac,
  };

  static List<Sprite> art(ScratchTheme t) => switch (t) {
    ScratchTheme.garden => ScratchSprites.garden,
    ScratchTheme.ocean => ScratchSprites.ocean,
    ScratchTheme.space => ScratchSprites.space,
  };

  static void _rect(Canvas c, double x, double y, double w, double h, int color) =>
      c.drawRect(Rect.fromLTWH(x, y, w, h), _fill..color = pc(color));

  @override
  void paint(Canvas canvas, Size size) {
    final sprites = art(theme);
    final atlas = SpriteAtlas.instance;
    for (var i = 0; i < sprites.length; i++) {
      atlas.draw(canvas, sprites[i], 2 + (i % 4) * 44, 30 + (i ~/ 4) * 13);
    }
    // Card body with a ticket edge.
    const board = ScratchFoil.pitch * 3 - 2;
    final body = Rect.fromLTWH(4, origin.dy - 4, 172, board + 8);
    canvas.drawRect(body, _fill..color = pc(themeColor(theme)));
    for (var y = body.top + 3; y < body.bottom - 3; y += 8) {
      _rect(canvas, 4, y, 2, 4, P.navy);
      _rect(canvas, 174, y, 2, 4, P.navy);
    }
    _rect(canvas, origin.dx - 2, origin.dy - 2, board + 4, board + 4, P.navy);
    _rect(canvas, 9, origin.dy, 16, board.toDouble(), P.navy);
    _rect(canvas, 155, origin.dy, 16, board.toDouble(), P.navy);
    for (var i = 0; i < 4; i++) {
      final y = origin.dy + 10 + i * 30;
      atlas
        ..draw(canvas, sprites[i], 12, y)
        ..draw(canvas, sprites[i + 4], 158, y);
    }
    for (var c = 0; c < ScratchModel.cells; c++) {
      _cell(canvas, c, sprites);
    }
  }

  void _cell(Canvas canvas, int c, List<Sprite> sprites) {
    const s = ScratchFoil.cellSize;
    final x = origin.dx + (c % 3) * ScratchFoil.pitch;
    final y = origin.dy + (c ~/ 3) * ScratchFoil.pitch;
    final printed = card;
    if (printed != null && foil.touched(c)) {
      _rect(canvas, x, y, s.toDouble(), s.toDouble(), P.ink);
      SpriteAtlas.instance.draw(canvas, sprites[printed.cells[c]], x + 5, y + 5, scale: 3);
      if (showWin && printed.cells[c] == printed.prize) {
        final box = Rect.fromLTWH(x, y, s.toDouble(), s.toDouble());
        strokeRectPx(canvas, box, _fill..color = pc(bright ? P.yellow : P.orange));
        strokeRectPx(canvas, box.deflate(1), _fill);
      }
    }
    if (foil.open(c)) return;
    if (!foil.touched(c)) {
      _rect(canvas, x, y, s.toDouble(), s.toDouble(), P.grey);
    }
    for (var f = 0; f < ScratchFoil.grid * ScratchFoil.grid; f++) {
      if (foil.gone(c, f)) continue;
      final fx = x + (f % ScratchFoil.grid) * ScratchFoil.flake;
      final fy = y + (f ~/ ScratchFoil.grid) * ScratchFoil.flake;
      if (foil.touched(c)) _rect(canvas, fx, fy, 4, 4, P.grey);
      if ((f % ScratchFoil.grid + f ~/ ScratchFoil.grid) % 4 == 0) _rect(canvas, fx + 1, fy + 1, 2, 2, P.slate);
    }
  }

  @override
  bool shouldRepaint(ScratchPainter old) => true;
}
