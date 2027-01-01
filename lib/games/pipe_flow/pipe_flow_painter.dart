import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_logic.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_sprites.dart';

/// Board geometry in game pixels; cells are never below 22 px.
class PipeLayout {
  PipeLayout(this.size) : cell = const {4: 42, 5: 34, 6: 29, 7: 25, 8: 22}[size]! {
    left = (180 - size * cell) ~/ 2;
    top = 62 + (208 - size * cell) ~/ 2;
  }

  static const hintButton = Rect.fromLTWH(60, 284, 60, 24);

  final int size;
  final int cell;
  late final int left;
  late final int top;

  Rect rect(int i) => Rect.fromLTWH(
    (left + (i % size) * cell).toDouble(),
    (top + (i ~/ size) * cell).toDouble(),
    cell.toDouble(),
    cell.toDouble(),
  );

  int? hit(Offset p) {
    final c = ((p.dx - left) / cell).floor();
    final r = ((p.dy - top) / cell).floor();
    if (c < 0 || r < 0 || c >= size || r >= size) return null;
    return r * size + c;
  }
}

class PipePainter extends CustomPainter {
  PipePainter({
    required this.logic,
    required this.layout,
    required this.shapeMode,
    required this.activeCell,
    required this.wave,
    required this.shake,
  });

  final PipeFlowLogic logic;
  final PipeLayout layout;
  final bool shapeMode;

  /// Cell to highlight after a tap or hint, or -1.
  final int activeCell;

  /// Distance from the source of the glint that runs through a solved board.
  final int wave;
  final Offset shake;

  final Paint _p = pixelPaint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    for (var i = 0; i < logic.level.cells; i++) {
      _tile(canvas, i);
    }
    if (activeCell >= 0) strokeRectPx(canvas, layout.rect(activeCell), _p..color = pc(P.white));
  }

  void _tile(Canvas canvas, int i) {
    final level = logic.level;
    final tile = level.tiles[i];
    final r = layout.rect(i);
    canvas.drawRect(r.deflate(0.5).translate(-0.5, -0.5), _p..color = pc(P.ink));
    if (tile.kind == PipeKind.empty) {
      // A flat stone: nothing flows here.
      final stone = Rect.fromCenter(center: r.center, width: r.width - 10, height: r.height - 14);
      canvas
        ..drawRect(stone.shift(const Offset(0, 2)), _p..color = pc(P.navy))
        ..drawRect(stone, _p..color = pc(P.slate));
      return;
    }
    if (tile.kind == PipeKind.bridge) {
      _pipe(canvas, r, PipeMask.ew, _waterColor(i, 1), logic.water.at(i, channel: 1));
      // A dark gap on both sides shows that the other pipe passes over.
      final gap = _width + 4.0;
      canvas.drawRect(Rect.fromLTWH(r.left + (r.width - gap) / 2, r.top, gap, r.height - 1), _p..color = pc(P.ink));
      _pipe(canvas, r, PipeMask.ns, _waterColor(i, 0), logic.water.at(i));
      return;
    }
    _pipe(canvas, r, logic.maskAt(i), _waterColor(i, 0), logic.water.at(i));
    if (logic.bolted[i] && tile.kind != PipeKind.source) _bolts(canvas, r);
    if (tile.kind == PipeKind.source) {
      _badge(canvas, r, PipeSprites.source[tile.color], tile.color, lit: true);
    } else if (tile.kind == PipeKind.outlet) {
      final wet = logic.water.watered(level, i);
      _badge(canvas, r, (wet ? PipeSprites.flower : PipeSprites.bud)[tile.color], tile.color, lit: wet);
    }
  }

  /// Outer pipe width; same parity as the cell so pipes sit dead centre.
  int get _width => const {42: 14, 34: 12, 29: 11, 25: 9, 22: 8}[layout.cell]!;

  Color _waterColor(int i, int channel) {
    final bits = logic.water.at(i, channel: channel);
    if (bits != 0 && logic.water.depth[i] == wave) return pc(P.white);
    return switch (bits) {
      0 => pc(P.navy),
      1 => pc(kWaterColors[0]),
      2 => pc(kWaterColors[1]),
      _ => pc(P.brown), // mixed water suits no flower
    };
  }

  void _pipe(Canvas canvas, Rect r, int mask, Color water, int bits) {
    _arms(canvas, r, mask, _width, _p..color = pc(P.grey));
    _arms(canvas, r, mask, _width - 4, _p..color = water);
    if (!shapeMode || logic.level.colors < 2 || bits == 0) return;
    // Pattern in the water: dots for the first colour, a line for the second.
    final w = layout.cell.isEven ? 2 : 1;
    _p.color = pc(P.white);
    if (bits & 2 != 0) _arms(canvas, r, mask, w, _p);
    if (bits & 1 != 0) {
      final c = Offset(r.left + (r.width - w) / 2, r.top + (r.height - w) / 2);
      final reach = (layout.cell / 2 - 3).floorToDouble();
      for (var dir = 0; dir < 4; dir++) {
        if (mask & PipeMask.bit(dir) == 0) continue;
        final at = c + Offset(const [0.0, 1.0, 0.0, -1.0][dir], const [-1.0, 0.0, 1.0, 0.0][dir]) * reach;
        canvas.drawRect(Rect.fromLTWH(at.dx, at.dy, w.toDouble(), w.toDouble()), _p);
      }
      canvas.drawRect(Rect.fromLTWH(c.dx, c.dy, w.toDouble(), w.toDouble()), _p);
    }
  }

  /// Bars from the middle of the cell to each open side.
  void _arms(Canvas canvas, Rect r, int mask, int width, Paint paint) {
    final a = (layout.cell - width) / 2;
    final w = width.toDouble();
    final long = a + w;
    canvas.drawRect(Rect.fromLTWH(r.left + a, r.top + a, w, w), paint);
    if (mask & 1 != 0) canvas.drawRect(Rect.fromLTWH(r.left + a, r.top, w, long), paint);
    if (mask & 2 != 0) canvas.drawRect(Rect.fromLTWH(r.left + a, r.top + a, long, w), paint);
    if (mask & 4 != 0) canvas.drawRect(Rect.fromLTWH(r.left + a, r.top + a, w, long), paint);
    if (mask & 8 != 0) canvas.drawRect(Rect.fromLTWH(r.left, r.top + a, long, w), paint);
  }

  void _bolts(Canvas canvas, Rect r) {
    _p.color = pc(P.sand);
    for (final x in [r.left + 1, r.right - 4]) {
      for (final y in [r.top + 1, r.bottom - 4]) {
        canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), _p);
      }
    }
  }

  void _badge(Canvas canvas, Rect r, Sprite art, int color, {required bool lit}) {
    final scale = layout.cell >= 34 ? 2 : 1;
    final s = 12.0 * scale;
    final x = r.left + ((r.width - s) / 2).floorToDouble();
    final y = r.top + ((r.height - s) / 2).floorToDouble();
    if (!shapeMode || logic.level.colors < 2) {
      SpriteAtlas.instance.draw(canvas, art, x, y, scale: scale.toDouble());
      return;
    }
    // Shape mode: the symbol says which water; a filled plate means it is wet.
    final plate = Rect.fromLTWH(x, y, s, s);
    canvas.drawRect(plate, _p..color = pc(lit ? kWaterColors[color] : P.navy));
    strokeRectPx(canvas, plate, _p..color = pc(lit ? P.white : P.grey));
    final inset = 2.0 * scale;
    drawSymbol(
      canvas,
      kWaterSymbols[color],
      x + inset,
      y + inset,
      scale: scale.toDouble(),
      color: pc(lit ? P.white : kWaterColors[color]),
    );
  }

  @override
  bool shouldRepaint(PipePainter old) => true;
}
