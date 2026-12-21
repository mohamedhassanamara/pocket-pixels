import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_logic.dart';

const Sprite kStone = ['..1111..', '.133331.', '13443331', '13433332', '13333322', '.122222.', '..1111..'];

class SandLayout {
  static const double cell = SandGardenGenerator.cell * 1.0;
  static const double left = (180 - kSandCols * SandGardenGenerator.cell) / 2.0;
  static const top = 16.0;
  static const double width = kSandCols * cell;
  static const double height = kSandRows * cell;
  static const double barTop = top + height + 10;

  static (double, double) toCells(Offset p) => ((p.dx - left) / cell, (p.dy - top) / cell);

  static bool inSand(Offset p) => p.dx >= left && p.dy >= top && p.dx < left + width && p.dy < top + height;
}

class SandPainter extends CustomPainter {
  SandPainter(this.logic);

  final SandLogic logic;

  @override
  void paint(Canvas canvas, Size size) {
    const l = SandLayout.left;
    const t = SandLayout.top;
    const c = SandLayout.cell;
    canvas
      ..drawRect(Offset.zero & size, pixelPaint(pc(P.navy)))
      ..drawRect(
        const Rect.fromLTWH(l - 3, t - 3, SandLayout.width + 6, SandLayout.height + 6),
        pixelPaint(pc(P.brown)),
      )
      ..drawRect(const Rect.fromLTWH(l, t, SandLayout.width, SandLayout.height), pixelPaint(pc(P.sand)));
    final groove = pixelPaint(pc(P.brown));
    final shine = pixelPaint(pc(P.white));
    final hint = pixelPaint(pc(P.lilac));
    final grain = pixelPaint(pc(P.orange));
    for (var y = 0; y < kSandRows; y++) {
      for (var x = 0; x < kSandCols; x++) {
        final i = y * kSandCols + x;
        final px = l + x * c;
        final py = t + y * c;
        final dir = logic.raked[i];
        if (dir >= 0) {
          _groove(canvas, px, py, dir, groove, shine);
        } else if (logic.pattern[i] && !logic.covered[i]) {
          canvas.drawRect(Rect.fromLTWH(px + 1, py + 1, 2, 2), hint);
        } else if ((x * 7 + y * 13) % 23 == 0) {
          canvas.drawRect(Rect.fromLTWH(px + 2, py + 1, 1, 1), grain);
        }
      }
    }
    for (final (x, y) in logic.stones) {
      SpriteAtlas.instance.draw(canvas, kStone, l + x * c - 2, t + y * c - 2);
    }
  }

  void _groove(Canvas canvas, double x, double y, int dir, Paint groove, Paint shine) {
    switch (dir) {
      case 0:
        canvas
          ..drawRect(Rect.fromLTWH(x, y, 4, 1), shine)
          ..drawRect(Rect.fromLTWH(x, y + 1, 4, 1), groove)
          ..drawRect(Rect.fromLTWH(x, y + 3, 4, 1), groove);
      case 1:
        canvas
          ..drawRect(Rect.fromLTWH(x, y, 1, 4), shine)
          ..drawRect(Rect.fromLTWH(x + 1, y, 1, 4), groove)
          ..drawRect(Rect.fromLTWH(x + 3, y, 1, 4), groove);
      default:
        for (var j = 0; j < 4; j++) {
          for (var k = 0; k < 4; k++) {
            final on = dir == 2 ? (k - j).isEven : (k + j).isEven;
            if (on) canvas.drawRect(Rect.fromLTWH(x + k, y + j, 1, 1), groove);
          }
        }
    }
  }

  @override
  bool shouldRepaint(SandPainter old) => true;
}
