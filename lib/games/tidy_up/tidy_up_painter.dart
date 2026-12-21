import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_logic.dart';

/// Pixel positions of the shelf and the messy pile.
class TidyLayout {
  TidyLayout(this.level)
    : shelfLeft = ((kGameSize.width - level.cols * cell) / 2).floorToDouble(),
      pileLeft = ((kGameSize.width - TidyUpGenerator.pileCols * cell) / 2).floorToDouble();

  static const cell = 20.0;
  static const shelfTop = 20.0;
  static const pileTop = 148.0;
  static const snapDistance = 14.0;

  final TidyLevel level;
  final double shelfLeft;
  final double pileLeft;

  Rect get shelfRect => Rect.fromLTWH(shelfLeft, shelfTop, level.cols * cell, level.rows * cell);

  Offset slotPos(TidySlot s) => Offset(shelfLeft + s.col * cell, shelfTop + s.row * cell);

  Offset home(TidyItem i) => Offset(pileLeft + i.pileCol * cell, pileTop + i.pileRow * cell);

  bool overShelf(Offset topLeft, TidyShape shape) =>
      shelfRect.inflate(4).contains(topLeft + Offset(shape.width * cell / 2, shape.height * cell / 2));

  /// The closest free slot whose top-left is within snapping distance.
  TidySlot? nearestFreeSlot(TidyLogic logic, Offset topLeft) {
    TidySlot? best;
    var bestD = snapDistance;
    for (final s in level.slots) {
      if (logic.slotFilled(s.id)) continue;
      final d = (slotPos(s) - topLeft).distance;
      if (d <= bestD) {
        bestD = d;
        best = s;
      }
    }
    return best;
  }
}

class TidyPainter extends CustomPainter {
  TidyPainter({
    required this.logic,
    required this.layout,
    required this.pos,
    required this.order,
    required this.snapFx,
    required this.dragging,
  });

  final TidyLogic logic;
  final TidyLayout layout;
  final Map<int, Offset> pos;
  final List<int> order;
  final Map<int, double> snapFx;
  final int? dragging;

  static const double c = TidyLayout.cell;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, pixelPaint(pc(P.navy)));
    _shelf(canvas);
    final filled = logic.placed.values.toSet();
    for (final s in layout.level.slots) {
      if (!filled.contains(s.id)) _slot(canvas, s);
    }
    // Placed items first, then the pile (dragged item last, on top).
    for (final id in order) {
      if (logic.isPlaced(id)) _item(canvas, id);
    }
    for (final id in order) {
      if (!logic.isPlaced(id)) _item(canvas, id);
    }
  }

  void _shelf(Canvas canvas) {
    final r = layout.shelfRect;
    final wood = pixelPaint(pc(P.brown));
    canvas
      ..drawRect(r.inflate(4), pixelPaint(pc(P.ink)))
      ..drawRect(Rect.fromLTWH(r.left - 4, r.top - 4, 2, r.height + 8), wood)
      ..drawRect(Rect.fromLTWH(r.right + 2, r.top - 4, 2, r.height + 8), wood);
    for (var row = 0; row <= layout.level.rows; row++) {
      canvas.drawRect(Rect.fromLTWH(r.left - 4, r.top + row * c - 1, r.width + 8, 2), wood);
    }
    // Soft rug under the pile.
    final pile = Rect.fromLTWH(layout.pileLeft - 2, TidyLayout.pileTop - 2, TidyUpGenerator.pileCols * c + 4, 144);
    strokeRectPx(canvas, pile, pixelPaint(pc(P.ink)));
  }

  bool _edge(TidyShape s, int col, int row, int dc, int dr) => !s.has(col + dc, row + dr);

  void _outline(Canvas canvas, TidyShape shape, Offset o, Paint p, {bool dotted = false}) {
    for (final (col, row) in shape.cells) {
      final x = o.dx + col * c;
      final y = o.dy + row * c;
      for (var i = 0; i < c; i += dotted ? 2 : 1) {
        if (_edge(shape, col, row, 0, -1)) canvas.drawRect(Rect.fromLTWH(x + i, y, 1, 1), p);
        if (_edge(shape, col, row, 0, 1)) canvas.drawRect(Rect.fromLTWH(x + i, y + c - 1, 1, 1), p);
        if (_edge(shape, col, row, -1, 0)) canvas.drawRect(Rect.fromLTWH(x, y + i, 1, 1), p);
        if (_edge(shape, col, row, 1, 0)) canvas.drawRect(Rect.fromLTWH(x + c - 1, y + i, 1, 1), p);
      }
    }
  }

  void _slot(Canvas canvas, TidySlot s) {
    final o = layout.slotPos(s);
    final (color, glyph) = kTidyKinds[s.kind];
    final fill = pixelPaint(pc(P.navy));
    for (final (col, row) in s.shape.cells) {
      canvas.drawRect(Rect.fromLTWH(o.dx + col * c + 1, o.dy + row * c + 1, c - 2, c - 2), fill);
    }
    _outline(canvas, s.shape, o, pixelPaint(pc(color)), dotted: true);
    final (gc, gr) = s.shape.cells.first;
    drawSymbol(canvas, glyph, o.dx + gc * c + 6, o.dy + gr * c + 6, color: pc(P.slate));
  }

  void _item(Canvas canvas, int id) {
    final item = logic.level.items[id];
    final o = pos[id]!;
    final (color, glyph) = kTidyKinds[item.kind];
    if (id == dragging) {
      final shadow = pixelPaint(pc(P.ink));
      for (final (col, row) in item.shape.cells) {
        canvas.drawRect(Rect.fromLTWH(o.dx + col * c + 2, o.dy + row * c + 2, c, c), shadow);
      }
    }
    final fill = pixelPaint(pc(color));
    for (final (col, row) in item.shape.cells) {
      canvas.drawRect(Rect.fromLTWH(o.dx + col * c, o.dy + row * c, c, c), fill);
    }
    final fx = snapFx[id] != null;
    _outline(canvas, item.shape, o, pixelPaint(pc(fx ? P.white : P.ink)));
    final (gc, gr) = item.shape.cells.first;
    drawSymbol(canvas, glyph, o.dx + gc * c + 6, o.dy + gr * c + 6, color: pc(P.navy));
  }

  @override
  bool shouldRepaint(TidyPainter old) => true;
}
