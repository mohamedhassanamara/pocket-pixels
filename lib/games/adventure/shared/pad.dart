import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/progress/models.dart';

enum PadKind {
  /// Left and right.
  sides,

  /// Eight directions.
  cross,

  /// A steering wheel: how far the thumb is from the middle.
  wheel,

  /// No pad: the whole play area takes drags and taps.
  none,
}

/// Which controls a stage shows.
class PadLayout {
  const PadLayout(this.kind, this.buttons);

  final PadKind kind;

  /// Up to four short labels, the main button first.
  final List<String> buttons;
}

/// Where everything is, after the player's size and position settings.
class PadGeometry {
  PadGeometry(this.layout, Settings s)
    : scale = const [0.85, 1.0, 1.2][s.padSize.clamp(0, 2)],
      swap = s.padSwap,
      lift = s.padLift.clamp(0, 2) * 12.0;

  final PadLayout layout;
  final double scale;
  final bool swap;
  final double lift;

  double _x(double x) => swap ? 180 - x : x;

  double get radius => 29 * scale;
  Offset get padCenter => Offset(_x(6 + radius), 314 - radius - lift);
  double get buttonSize => 30 * scale;

  Offset button(int i) {
    final b = buttonSize;
    // The main button sits under the thumb, the others around it.
    final (dx, dy) = switch (i) {
      0 => (4 + b / 2, 8 + b * 0.5 + (layout.buttons.length > 2 ? b * 0.45 : 0)),
      1 => (6 + b * 1.5, 4 + b * 0.5),
      2 => (4 + b * 0.62, 12 + b * 1.95),
      _ => (8 + b * 1.72, 10 + b * 1.55),
    };
    return Offset(_x(180 - dx), 318 - dy - lift);
  }

  /// The button under [p], or null.
  int? buttonAt(Offset p) {
    int? best;
    var bestD = buttonSize * 0.75;
    for (var i = 0; i < layout.buttons.length; i++) {
      final d = (button(i) - p).distance;
      if (d < bestD) {
        best = i;
        bestD = d;
      }
    }
    return best;
  }

  bool onPad(Offset p) => layout.kind != PadKind.none && (p - padCenter).distance < radius * 1.7;
}

/// Turns fingers and keys into a [StagePad] per step.
class PadInput {
  PadInput(this.geometry);

  final PadGeometry geometry;
  final Map<int, int> _fingers = {}; // pointer -> button, -1 pad, -2 area
  Offset? _stick;
  int _keys = 0;

  /// Steering by the tilt of the device, when that is chosen.
  double tilt = 0;
  int _keyDirs = 0;
  int _latched = 0;
  Offset _drag = Offset.zero;
  final List<Offset> _taps = [];
  final Map<int, (Offset, int)> _starts = {};
  int _step = 0;

  static final Map<LogicalKeyboardKey, int> _dirKeys = {
    LogicalKeyboardKey.arrowUp: 1,
    LogicalKeyboardKey.arrowRight: 2,
    LogicalKeyboardKey.arrowDown: 4,
    LogicalKeyboardKey.arrowLeft: 8,
    LogicalKeyboardKey.keyW: 1,
    LogicalKeyboardKey.keyD: 2,
    LogicalKeyboardKey.keyS: 4,
    LogicalKeyboardKey.keyA: 8,
  };
  static final Map<LogicalKeyboardKey, int> _buttonKeys = {
    LogicalKeyboardKey.space: 1,
    LogicalKeyboardKey.keyZ: 1,
    LogicalKeyboardKey.keyX: 2,
    LogicalKeyboardKey.keyC: 4,
    LogicalKeyboardKey.keyV: 8,
    LogicalKeyboardKey.gameButtonA: 1,
    LogicalKeyboardKey.gameButtonB: 2,
    LogicalKeyboardKey.gameButtonX: 4,
    LogicalKeyboardKey.gameButtonY: 8,
  };

  int get held {
    var bits = _keys;
    for (final v in _fingers.values) {
      if (v >= 0) bits |= 1 << v;
    }
    return bits;
  }

  Offset get stick => _stick ?? Offset.zero;

  void down(int pointer, Offset p) {
    final button = geometry.buttonAt(p);
    if (button != null) {
      _fingers[pointer] = button;
      _latched |= 1 << button;
    } else if (geometry.onPad(p)) {
      _fingers[pointer] = -1;
      _stick = p - geometry.padCenter;
    } else {
      _fingers[pointer] = -2;
      _starts[pointer] = (p, _step);
    }
  }

  void move(int pointer, Offset p, Offset delta) {
    switch (_fingers[pointer]) {
      case -1:
        _stick = p - geometry.padCenter;
      case -2:
        _drag += delta;
      case final int b:
        // A thumb may slide from one button to the next.
        final now = geometry.buttonAt(p);
        if (now != null && now != b) {
          _fingers[pointer] = now;
          _latched |= 1 << now;
        }
      case null:
        break;
    }
  }

  void up(int pointer, Offset p) {
    final was = _fingers.remove(pointer);
    if (was == -1) _stick = null;
    final start = _starts.remove(pointer);
    if (start != null && (start.$1 - p).distance < 8 && _step - start.$2 < 24) _taps.add(p);
  }

  bool key(KeyEvent e) {
    final dir = _dirKeys[e.logicalKey] ?? 0;
    final button = _buttonKeys[e.logicalKey] ?? 0;
    if (dir == 0 && button == 0) return false;
    if (e is KeyDownEvent) {
      _keyDirs |= dir;
      _keys |= button;
      _latched |= button;
    } else if (e is KeyUpEvent) {
      _keyDirs &= ~dir;
      _keys &= ~button;
    }
    return true;
  }

  void release() {
    _fingers.clear();
    _starts.clear();
    _stick = null;
    _keys = 0;
    _keyDirs = 0;
    _latched = 0;
    _drag = Offset.zero;
    _taps.clear();
  }

  /// The input for the next step; presses, drags and taps are handed out once.
  StagePad take() {
    _step++;
    var x = 0.0;
    var y = 0.0;
    final s = _stick;
    final r = geometry.radius;
    if (s != null) {
      if (geometry.layout.kind == PadKind.wheel) {
        x = (s.dx / r * 1.15).clamp(-1, 1);
      } else {
        final dead = r * 0.24;
        if (s.dx.abs() > dead && (geometry.layout.kind == PadKind.sides || s.dx.abs() > s.dy.abs() * 0.42)) {
          x = s.dx.sign;
        }
        if (geometry.layout.kind == PadKind.cross && s.dy.abs() > dead && s.dy.abs() > s.dx.abs() * 0.42) {
          y = s.dy.sign;
        }
      }
    }
    if (s == null && geometry.layout.kind == PadKind.wheel) x = tilt;
    if (_keyDirs != 0) {
      x = ((_keyDirs >> 1 & 1) - (_keyDirs >> 3 & 1)).toDouble();
      y = ((_keyDirs >> 2 & 1) - (_keyDirs & 1)).toDouble();
    }
    final pad = StagePad(
      x: x,
      y: y,
      held: held,
      pressed: _latched,
      drag: _drag,
      taps: _taps.isEmpty ? const [] : List.of(_taps),
      touching: _starts.isNotEmpty,
    );
    _latched = 0;
    _drag = Offset.zero;
    _taps.clear();
    return pad;
  }
}

/// Draws the pad half transparent over the stage.
class PadPainter {
  PadPainter(this.input);

  final PadInput input;
  static final Paint _p = pixelPaint();
  final Map<String, TextPainter> _labels = {};

  TextPainter _label(String s) => _labels[s] ??= TextPainter(
    text: TextSpan(
      text: s,
      style: pixelStyle(size: s.length > 2 ? 6 : 8, color: pc(P.white), height: 1),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  void dispose() {
    for (final l in _labels.values) {
      l.dispose();
    }
    _labels.clear();
  }

  void paint(Canvas canvas) {
    final g = input.geometry;
    final glass = pc(P.white).withValues(alpha: 0.16);
    final edge = pc(P.white).withValues(alpha: 0.4);
    final on = pc(P.yellow).withValues(alpha: 0.5);
    void box(Rect r, {bool lit = false}) {
      final q = Rect.fromLTRB(
        r.left.roundToDouble(),
        r.top.roundToDouble(),
        r.right.roundToDouble(),
        r.bottom.roundToDouble(),
      );
      canvas.drawRect(q.deflate(1), _p..color = lit ? on : glass);
      _p.color = edge;
      canvas
        ..drawRect(Rect.fromLTWH(q.left + 1, q.top, q.width - 2, 1), _p)
        ..drawRect(Rect.fromLTWH(q.left + 1, q.bottom - 1, q.width - 2, 1), _p)
        ..drawRect(Rect.fromLTWH(q.left, q.top + 1, 1, q.height - 2), _p)
        ..drawRect(Rect.fromLTWH(q.right - 1, q.top + 1, 1, q.height - 2), _p);
    }

    void arrow(Offset c, int dir) {
      _p.color = pc(P.white).withValues(alpha: 0.75);
      for (var i = 0; i < 4; i++) {
        final w = 1.0 + i * 2;
        final o = i - 2.0;
        final (dx, dy, rw, rh) = switch (dir) {
          0 => (-w / 2, o, w, 1.0),
          1 => (-o, -w / 2, 1.0, w),
          2 => (-w / 2, -o, w, 1.0),
          _ => (o, -w / 2, 1.0, w),
        };
        canvas.drawRect(Rect.fromLTWH((c.dx + dx).floorToDouble(), (c.dy + dy).floorToDouble(), rw, rh), _p);
      }
    }

    final c = g.padCenter;
    final r = g.radius;
    final s = input.stick;
    switch (g.layout.kind) {
      case PadKind.none:
        break;
      case PadKind.wheel:
        box(Rect.fromCenter(center: c, width: r * 2, height: r * 0.9));
        box(
          Rect.fromCenter(
            center: c + Offset((s == Offset.zero ? input.tilt * r : s.dx.clamp(-r, r)) * 0.8, 0),
            width: 14,
            height: r,
          ),
          lit: s.dx != 0 || input.tilt != 0,
        );
        arrow(c - Offset(r - 7, 0), 3);
        arrow(c + Offset(r - 7, 0), 1);
      case PadKind.sides:
        final w = r * 0.96;
        box(Rect.fromLTWH(c.dx - w - 1, c.dy - r * 0.6, w, r * 1.3), lit: s.dx < -r * 0.24);
        box(Rect.fromLTWH(c.dx + 1, c.dy - r * 0.6, w, r * 1.3), lit: s.dx > r * 0.24);
        arrow(c - Offset(w / 2, 0), 3);
        arrow(c + Offset(w / 2, 0), 1);
      case PadKind.cross:
        final t = r * 2 / 3;
        for (final (i, o) in const [Offset(0, -1), Offset(1, 0), Offset(0, 1), Offset(-1, 0)].indexed) {
          final lit = s != Offset.zero && (s.dx * o.dx + s.dy * o.dy) > r * 0.24;
          box(
            Rect.fromCenter(center: c + o * t, width: t, height: t),
            lit: lit,
          );
          arrow(c + o * t, i);
        }
        canvas.drawRect(Rect.fromCenter(center: c, width: t, height: t), _p..color = glass);
    }
    for (final (i, label) in g.layout.buttons.indexed) {
      final o = g.button(i);
      box(
        Rect.fromCenter(center: o, width: g.buttonSize, height: g.buttonSize),
        lit: input.held >> i & 1 == 1,
      );
      final t = _label(label);
      t.paint(canvas, Offset((o.dx - t.width / 2).roundToDouble(), (o.dy - t.height / 2).roundToDouble()));
    }
  }
}
