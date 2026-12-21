import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_logic.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_sprites.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_view.dart';

/// Where things sit on the 180x320 screen.
class RuneLayout {
  RuneLayout(this.level)
    : left = ((kGameSize.width - level.width * tile) / 2).floorToDouble(),
      top = (boardTop + (boardHeight - level.height * tile) / 2).floorToDouble();

  static const double tile = 16;
  static const double boardTop = 28;
  static const double boardHeight = 184;

  final RuneLevel level;
  final double left;
  final double top;

  Offset cell(int i) => Offset(left + (i % level.width) * tile, top + (i ~/ level.width) * tile);

  /// 0 up, 1 right, 2 down, 3 left, 4 undo, 5 restart.
  static const List<Rect> buttons = [
    Rect.fromLTWH(76, 219, 28, 28),
    Rect.fromLTWH(106, 249, 28, 28),
    Rect.fromLTWH(76, 279, 28, 28),
    Rect.fromLTWH(46, 249, 28, 28),
    Rect.fromLTWH(6, 249, 30, 28),
    Rect.fromLTWH(144, 249, 30, 28),
  ];

  static int? button(Offset p) {
    for (var i = 0; i < buttons.length; i++) {
      if (buttons[i].inflate(1).contains(p)) return i;
    }
    return null;
  }
}

class RunePainter extends CustomPainter {
  RunePainter(this.s);

  final RuneGateViewState s;

  static final Paint _fill = pixelPaint();
  static final Paint _edge = pixelPaint();
  static final SpriteAtlas _atlas = SpriteAtlas.instance;
  static const _delta = [Offset(0, -1), Offset(1, 0), Offset(0, 1), Offset(-1, 0)];

  void _put(Canvas canvas, Sprite sprite, int cell) {
    final o = s.layout.cell(cell);
    _atlas.draw(canvas, sprite, o.dx, o.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _board(canvas);
    _stones(canvas);
    _beams(canvas);
    _hero(canvas);
    _controls(canvas);
  }

  void _board(Canvas canvas) {
    final l = s.logic.level;
    final state = s.logic.state;
    for (var i = 0; i < l.cells; i++) {
      final o = s.layout.cell(i);
      if (l.walls.contains(i)) {
        _atlas.draw(canvas, RuneSprites.wall, o.dx, o.dy);
        continue;
      }
      final checker = (i % l.width + i ~/ l.width).isEven;
      canvas.drawRect(Rect.fromLTWH(o.dx, o.dy, 16, 16), _fill..color = pc(checker ? P.ink : P.navy));
    }
    void mark(int cell, int group, double dy) {
      final o = s.layout.cell(cell);
      _atlas.draw(canvas, RuneSprites.marks[group], o.dx + 6, o.dy + dy);
    }

    l.plates.forEach((cell, g) {
      _put(canvas, RuneSprites.plates[g], cell);
      mark(cell, g, 6);
    });
    l.levers.forEach((cell, g) {
      _put(canvas, (state.levers >> g & 1 == 1 ? RuneSprites.leversOn : RuneSprites.leversOff)[g], cell);
      mark(cell, g, 10);
    });
    l.doors.forEach((cell, g) {
      final open = RuneRules.doorOpen(l, state, cell);
      _put(canvas, (open ? RuneSprites.doorways : RuneSprites.doors)[g], cell);
      mark(cell, g, 6);
    });
    l.lamps.forEach((cell, dir) => _put(canvas, RuneSprites.lamps[dir], cell));
    for (final c in l.crystals) {
      _put(canvas, s.logic.beam.lit.contains(c) ? RuneSprites.crystalOn : RuneSprites.crystalOff, c);
    }
    for (var t = 0; t < l.turners.length; t++) {
      _put(canvas, state.turned >> t & 1 == 1 ? RuneSprites.turnerDown : RuneSprites.turnerUp, l.turners[t]);
    }
    _put(canvas, s.logic.gateOpen ? RuneSprites.gateOpen : RuneSprites.gateShut, l.gate);
    if (s.flashing) {
      final o = s.layout.cell(l.gate);
      strokeRectPx(canvas, Rect.fromLTWH(o.dx - 1, o.dy - 1, 18, 18), _edge..color = pc(P.white));
    }
  }

  Offset _slide(int from, int to) {
    final b = s.layout.cell(to);
    if (s.animT <= 0) return b;
    final a = s.layout.cell(from);
    final t = ((1 - s.animT / RuneGateViewState.animTime) * 4).floor().clamp(0, 3) / 4;
    return Offset((a.dx + (b.dx - a.dx) * t).roundToDouble(), (a.dy + (b.dy - a.dy) * t).roundToDouble());
  }

  void _stones(Canvas canvas) {
    final l = s.logic.level;
    final now = s.logic.state;
    for (var i = 0; i < now.stones.length; i++) {
      final o = _slide(s.from?.stones[i] ?? now.stones[i], now.stones[i]);
      final sprite = switch (l.stoneKinds[i]) {
        StoneKind.boulder => RuneSprites.boulder,
        StoneKind.slantUp => RuneSprites.slideUp,
        StoneKind.slantDown => RuneSprites.slideDown,
      };
      _atlas.draw(canvas, sprite, o.dx, o.dy);
    }
  }

  /// Light runs from cell edge to cell centre and out again.
  void _beams(Canvas canvas) {
    final shimmer = !s.scope.reduceMotion && (s.loopTime * 4).floor().isEven;
    final outer = pc(P.yellow);
    final core = pc(shimmer ? P.white : P.yellow);
    void half(Offset centre, Offset toward, double length) {
      final a = centre + toward * (8 - length);
      final b = centre + toward * 8;
      final r = Rect.fromPoints(a, b);
      final across = toward.dx == 0 ? const Offset(1, 0) : const Offset(0, 1);
      canvas
        ..drawRect(
          Rect.fromLTRB(
            r.left - across.dx * 2,
            r.top - across.dy * 2,
            r.right + across.dx * 2,
            r.bottom + across.dy * 2,
          ),
          _fill..color = outer,
        )
        ..drawRect(
          Rect.fromLTRB(r.left - across.dx, r.top - across.dy, r.right + across.dx, r.bottom + across.dy),
          _fill..color = core,
        );
    }

    for (final step in s.logic.beam.steps) {
      final centre = s.layout.cell(step.cell) + const Offset(8, 8);
      final stops = step.exit < 0;
      half(centre, _delta[step.enter] * -1, stops ? 2 : 8);
      if (!stops) half(centre, _delta[step.exit], 8);
    }
  }

  void _hero(Canvas canvas) {
    final look = s.hero.look;
    final now = s.logic.state.hero;
    final o = _slide(s.from?.hero ?? now, now);
    final walking = s.animT > 0;
    final Sprite frame;
    if (s.faceLeft) {
      frame = walking ? look.walkLeft : look.idleLeft;
    } else {
      frame = walking ? look.walk : look.idle;
    }
    _atlas.draw(canvas, frame, o.dx, o.dy);
  }

  void _controls(Canvas canvas) {
    for (var b = 0; b < RuneLayout.buttons.length; b++) {
      final r = RuneLayout.buttons[b];
      final down = s.pressed == b;
      final enabled = b < 4 || s.logic.canUndo;
      final face = down ? r.shift(const Offset(0, 2)) : r;
      if (!down) canvas.drawRect(r.shift(const Offset(0, 2)), _fill..color = pc(P.navy));
      canvas.drawRect(face, _fill..color = pc(b < 4 ? P.blue : (b == 4 ? P.orange : P.red)));
      strokeRectPx(canvas, face, _edge..color = pc(enabled ? P.white : P.slate));
      final icon = b < 4 ? RuneSprites.arrows[b] : (b == 4 ? RuneSprites.undo : RuneSprites.restart);
      drawTinted(
        canvas,
        icon,
        (face.center.dx - 8).floorToDouble(),
        (face.center.dy - 8).floorToDouble(),
        pc(enabled ? P.white : P.slate),
        scale: 2,
      );
    }
  }

  @override
  bool shouldRepaint(RunePainter old) => true;
}
