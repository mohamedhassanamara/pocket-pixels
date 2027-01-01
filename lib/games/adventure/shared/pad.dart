import 'dart:math' as math;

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
  const PadLayout(
    this.kind,
    this.buttons, {
    this.words = const [],
    this.lanes = false,
    this.exact = false,
    this.keep = Rect.zero,
    this.wide = false,
    this.repeat = false,
  });

  final PadKind kind;

  /// Up to four short labels, the main button first.
  final List<String> buttons;

  /// What each button does, in up to five letters.
  final List<String> words;

  /// Up and down change lanes: they need a clear push, so that walking with a
  /// slightly slanted thumb stays in its lane.
  final bool lanes;

  /// Buttons only react on their picture, because the area around them is used
  /// for dragging.
  final bool exact;

  /// A place in the play area that takes taps, even close to a button.
  final Rect keep;

  /// The whole lower half beside the pad is the main button, so that nobody
  /// has to look for it.
  final bool wide;

  /// Holding the main button presses it again and again.
  final bool repeat;
}

/// Where everything is, after the player's size and position settings.
///
/// Sizes are meant for thumbs, so they are chosen in dp and not in art pixels,
/// which are much smaller on some phones than on others.
class PadGeometry {
  PadGeometry(this.layout, Settings s, {this.room = const Rect.fromLTWH(0, 0, 180, 320), this.unit = 2})
    : scale = _fit(layout, room, const [0.85, 1.0, 1.2][s.padSize.clamp(0, 2)] * 2 / unit),
      swap = s.padSwap,
      lift = s.padLift.clamp(0, 2) * 24 / unit;

  final PadLayout layout;

  /// The screen around the picture, and the dp of an art pixel.
  final Rect room;
  final double unit;
  final double scale;
  final bool swap;
  final double lift;

  static const double _radius = 33;
  static const double _button = 30;

  /// The main button is bigger than the others.
  static const double _main = 1.25;
  static const double _step = 1.17;

  static double _fit(PadLayout layout, Rect room, double wish) {
    final pad = layout.kind == PadKind.none ? 0 : _radius * 2;
    final buttons = _button * (layout.buttons.length > 1 ? _main / 2 + _step + 0.5 : _main);
    return math.min(wish, (room.width - 14) / (pad + buttons));
  }

  double _x(double x) => swap ? 180 - x : x;

  /// Free space beside the controls; more where there is plenty, because the
  /// very edge is hard to reach and belongs to system gestures.
  double get _side => ((room.width - 180) / 2).clamp(4, 8);

  double get radius => _radius * scale;
  Offset get padCenter => Offset(_x(room.left + _side + radius), room.bottom - 5 - radius - lift);
  double get buttonSize => _button * scale;
  double sizeOf(int i) => i == 0 ? buttonSize * _main : buttonSize;

  /// The main button in the corner, the second beside it, the third above it.
  Offset button(int i) {
    final half = sizeOf(0) / 2;
    final d = buttonSize * _step;
    final (dx, dy) = switch (i) {
      0 => (0.0, 0.0),
      1 => (d, 0.0),
      2 => (0.0, d),
      _ => (d, d),
    };
    return Offset(_x(room.right - _side - half - dx), room.bottom - 5 - half - dy - lift);
  }

  Rect area(int i) => Rect.fromCenter(center: button(i), width: sizeOf(i), height: sizeOf(i));

  static double _gap(Rect r, Offset p) => Offset(
    math.max(0, math.max(r.left - p.dx, p.dx - r.right)),
    math.max(0, math.max(r.top - p.dy, p.dy - r.bottom)),
  ).distance;

  /// The button meant by a touch at [p], or null. Below, beside and between
  /// the buttons the nearest one counts, so a thumb never falls into a gap.
  int? buttonAt(Offset p) {
    if (layout.buttons.isEmpty) return null;
    int? best;
    var bestD = double.infinity;
    var all = area(0);
    for (var i = 0; i < layout.buttons.length; i++) {
      all = all.expandToInclude(area(i));
      final d = _gap(area(i), p);
      if (d < bestD) {
        best = i;
        bestD = d;
      }
    }
    if (bestD == 0) return best;
    if (layout.exact || layout.keep.contains(p)) return null;
    final inX = swap ? p.dx < all.right : p.dx > all.left;
    if (inX && p.dy > all.top || bestD < buttonSize * 0.5) return best;
    return layout.wide && _x(p.dx) > 96 && p.dy > 160 ? 0 : null;
  }

  /// Whether a thumb rolling to [p] has clearly arrived on button [i].
  bool rolledOnto(int i, Offset p) => (button(i) - p).distance < sizeOf(i) * 0.45;

  /// The lower corner on the side of the pad steers, wherever the thumb lands.
  bool onPad(Offset p) =>
      layout.kind != PadKind.none && _x(p.dx) < 84 && p.dy > padCenter.dy - radius * 2.2 && !layout.keep.contains(p);

  /// Where the middle of the pad is for a thumb landing at [p]: on or beside
  /// the picture it stays put and the arrows work at once; further away the
  /// pad comes to the thumb.
  Offset anchorFor(Offset p) {
    final d = p - padCenter;
    final near = layout.kind == PadKind.cross ? d.distance < radius * 1.4 : d.dx.abs() < radius * 1.5;
    return near ? padCenter : p;
  }
}

/// Turns fingers and keys into a [StagePad] per step.
class PadInput {
  PadInput(this.geometry);

  /// Changes only when the screen does.
  PadGeometry geometry;

  /// Called when a finger lands on a button.
  void Function()? onPress;
  int _since = 0;
  final Map<int, int> _fingers = {}; // pointer -> button, -1 pad, -2 area
  int? _thumb; // the pointer that steers
  Offset? _stick;
  late Offset _anchor = geometry.padCenter;
  int _dx = 0;
  int _dy = 0;
  (int, int)? _flick;
  int _keys = 0;

  /// Steering by the tilt of the device, when that is chosen.
  double tilt = 0;
  int _keyDirs = 0;
  int _latched = 0;
  Offset _drag = Offset.zero;
  final List<Offset> _taps = [];
  final Map<int, (Offset, int)> _starts = {};
  final Map<int, (Offset, int)> _padTaps = {};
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

  /// The middle of the pad right now; it follows the thumb.
  Offset get center => _stick == null ? geometry.padCenter : _anchor;

  /// The direction the pad gives right now, -1, 0 or 1 per axis.
  (int, int) get direction => (_dx, _dy);

  void _steer(Offset p) {
    final r = geometry.radius;
    var s = p - _anchor;
    // The pad trails a thumb that slides too far, so turning back is quick.
    final kind = geometry.layout.kind;
    final far = kind == PadKind.cross ? s.distance : s.dx.abs();
    final most = r * (kind == PadKind.wheel ? 0.95 : 0.85);
    if (_stick != null && far > most) {
      _anchor += s * (1 - most / far);
      s = p - _anchor;
    }
    _stick = s;
    _aim(s, r);
    if (_dx != 0 || _dy != 0) _flick = (_dx, _dy);
  }

  /// Turns the stick into a direction. A direction is a little harder to enter
  /// than to keep, so a resting thumb does not flicker.
  void _aim(Offset s, double r) {
    final layout = geometry.layout;
    final ax = s.dx.abs();
    final ay = s.dy.abs();
    final dead = r * (_dx != 0 || _dy != 0 ? 0.16 : 0.24);
    var x = false;
    var y = false;
    switch (layout.kind) {
      case PadKind.none || PadKind.wheel:
        break;
      case PadKind.sides:
        x = ax > dead;
      case PadKind.cross when layout.lanes:
        x = ax > dead && ax > ay * 0.6;
        y = ay > dead && ay > ax * (_dy != 0 ? 1.0 : 1.25);
      case PadKind.cross:
        final slant = _dx != 0 && _dy != 0 ? 0.38 : 0.5;
        x = ax > dead && ax > ay * slant;
        y = ay > dead && ay > ax * slant;
    }
    _dx = x ? s.dx.sign.toInt() : 0;
    _dy = y ? s.dy.sign.toInt() : 0;
  }

  void _letGo() {
    _thumb = null;
    _stick = null;
    _dx = 0;
    _dy = 0;
  }

  void down(int pointer, Offset p) {
    final button = geometry.buttonAt(p);
    if (button != null) {
      _fingers[pointer] = button;
      _latched |= 1 << button;
      onPress?.call();
    } else if (geometry.onPad(p)) {
      _fingers[pointer] = -1;
      _letGo();
      _thumb = pointer;
      _anchor = geometry.anchorFor(p);
      // Away from the picture a short touch is still a tap.
      if (_anchor == p) _padTaps[pointer] = (p, _step);
      _steer(p);
    } else {
      _fingers[pointer] = -2;
      _starts[pointer] = (p, _step);
    }
  }

  void move(int pointer, Offset p, Offset delta) {
    switch (_fingers[pointer]) {
      case -1:
        if (pointer == _thumb) _steer(p);
      case -2:
        _drag += delta;
      case final int b:
        // A thumb may slide from one button to the next, but only on purpose.
        final now = geometry.buttonAt(p);
        if (now != null && now != b && geometry.rolledOnto(now, p)) {
          _fingers[pointer] = now;
          _latched |= 1 << now;
          onPress?.call();
        }
      case null:
        break;
    }
  }

  void up(int pointer, Offset p) {
    _fingers.remove(pointer);
    if (pointer == _thumb) _letGo();
    final start = _starts.remove(pointer) ?? _padTaps.remove(pointer);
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
    _padTaps.clear();
    _letGo();
    _flick = null;
    _keys = 0;
    _keyDirs = 0;
    _latched = 0;
    _drag = Offset.zero;
    _taps.clear();
  }

  /// The input for the next step; presses, drags and taps are handed out once.
  StagePad take() {
    _step++;
    // A flick between two steps still counts for one.
    final (fx, fy) = _dx == 0 && _dy == 0 ? _flick ?? (0, 0) : (_dx, _dy);
    _flick = null;
    var x = fx.toDouble();
    var y = fy.toDouble();
    final s = _stick;
    if (s != null && geometry.layout.kind == PadKind.wheel) {
      // Gentle around the middle, full lock at the end.
      final t = (s.dx / geometry.radius * 1.15).clamp(-1.0, 1.0);
      x = t.sign * math.pow(t.abs(), 1.35);
    }
    if (s == null && geometry.layout.kind == PadKind.wheel) x = tilt;
    if (_keyDirs != 0) {
      x = ((_keyDirs >> 1 & 1) - (_keyDirs >> 3 & 1)).toDouble();
      y = ((_keyDirs >> 2 & 1) - (_keyDirs & 1)).toDouble();
    }
    _since = held & 1 == 0 ? 0 : _since + 1;
    if (geometry.layout.repeat && _since > 18 && _since % 7 == 0) _latched |= 1;
    final pad = StagePad(
      x: x,
      y: y,
      held: held,
      pressed: _latched,
      drag: _drag,
      taps: _taps.isEmpty ? const [] : List.of(_taps),
      touching: _starts.isNotEmpty,
      thumbs: true,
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

  TextPainter _label(String s, double size) => _labels['$s $size'] ??= TextPainter(
    text: TextSpan(
      text: s,
      style: pixelStyle(size: size, color: pc(P.white), height: 1),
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

    final r = g.radius;
    final at = input.center;
    final c = Offset(at.dx.clamp(g.room.left + r, g.room.right - r), at.dy.clamp(r, g.room.bottom - r));
    final s = input.stick;
    final (dx, dy) = input.direction;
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
        box(Rect.fromLTWH(c.dx - w - 1, c.dy - r * 0.6, w, r * 1.3), lit: dx < 0);
        box(Rect.fromLTWH(c.dx + 1, c.dy - r * 0.6, w, r * 1.3), lit: dx > 0);
        arrow(c - Offset(w / 2, 0), 3);
        arrow(c + Offset(w / 2, 0), 1);
      case PadKind.cross:
        final t = r * 2 / 3;
        for (final (i, o) in const [Offset(0, -1), Offset(1, 0), Offset(0, 1), Offset(-1, 0)].indexed) {
          final lit = dx * o.dx + dy * o.dy > 0;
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
      final size = g.sizeOf(i);
      box(g.area(i), lit: input.held >> i & 1 == 1);
      final word = i < g.layout.words.length ? g.layout.words[i] : null;
      void write(String text, double y, double font) {
        final t = _label(text, font);
        t.paint(canvas, Offset((o.dx - t.width / 2).roundToDouble(), (o.dy + y - t.height / 2).roundToDouble()));
      }

      // The word is what people look for; the letter is for the instructions.
      write(label, word == null ? 0 : -size * 0.2, size * 0.2);
      if (word != null) write(word, size * 0.14, math.min(size * 0.24, size * 0.88 / word.length));
    }
  }
}
