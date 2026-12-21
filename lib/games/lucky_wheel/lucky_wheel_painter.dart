import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/games/lucky_wheel/lucky_wheel_logic.dart';

/// Colour, symbol and name of each [WheelColor].
extension WheelColorLook on WheelColor {
  int get paletteIndex => const [P.red, P.yellow, P.green, P.teal, P.lilac][index];
  int get symbol => const [0, 1, 5, 4, 2][index];
  String get label => const ['Heart', 'Star', 'Leaf', 'Drop', 'Moon'][index];
}

/// What the wheel painter shows; notifies when it has to repaint.
class WheelFace extends ChangeNotifier {
  /// Wheel coordinate under the pointer, in segments.
  double position = 0.5;
  WheelBet pick = WheelBet.colors.first;

  /// The landed segment, or null while betting or spinning.
  int? landed;

  /// Pointer lean, 0..2.
  int lean = 0;

  void changed() => notifyListeners();
}

/// Draws the wheel on the real pixel grid: every art pixel looks up its
/// segment, so the wheel turns without smooth edges.
class WheelPainter extends CustomPainter {
  WheelPainter(this.face) : super(repaint: face);

  final WheelFace face;

  static const radius = 74;
  static const cx = 90;
  static const cy = 84;
  static const _rim = 71.0;
  static const _ringOut = 70.0;
  static const _ringIn = 51.0;
  static const _hub = 33.0;

  static const List<Sprite> _pointer = [
    ['4444444', '4555554', '4555554', '4555554', '.45554.', '.45554.', '.45554.', '..454..', '..454..', '...4...'],
    ['.444444', '.455554', '4555554', '455554.', '455554.', '45554..', '45554..', '4554...', '454....', '44.....'],
    ['..44444', '.455554', '4555554', '455554.', '45554..', '4554...', '4554...', '454....', '44.....', '4......'],
  ];

  /// Angle of every pixel in segments, clockwise from the pointer; -1 outside.
  static final Float32List _angle = _buildAngles();
  static final Float32List _dist = _buildDistances();
  static final List<Float32List> _runs = [for (var i = 0; i < 16; i++) Float32List(4 * 2048)];
  static final Int32List _used = Int32List(16);

  static Float32List _buildDistances() {
    final out = Float32List(4 * radius * radius);
    for (var y = 0; y < 2 * radius; y++) {
      for (var x = 0; x < 2 * radius; x++) {
        final dx = x + 0.5 - radius;
        final dy = y + 0.5 - radius;
        out[y * 2 * radius + x] = math.sqrt(dx * dx + dy * dy);
      }
    }
    return out;
  }

  static Float32List _buildAngles() {
    final out = Float32List(4 * radius * radius);
    for (var y = 0; y < 2 * radius; y++) {
      for (var x = 0; x < 2 * radius; x++) {
        final a = math.atan2(x + 0.5 - radius, radius - y - 0.5);
        out[y * 2 * radius + x] = (a / (2 * math.pi) * Wheel.segments) % Wheel.segments;
      }
    }
    return out;
  }

  int _colorOf(int i) {
    final d = _dist[i];
    if (d > radius) return -1;
    if (d < _hub) return d > _hub - 2 ? P.sand : P.ink;
    var a = _angle[i] + face.position;
    if (a >= Wheel.segments) a -= Wheel.segments;
    final seg = a.floor() % Wheel.segments;
    if (d >= _rim) return face.pick.wins(seg) ? P.white : P.slate;
    if (d >= _ringOut) return P.navy;
    // A one pixel line between segments.
    if ((a - a.floor()) * d * 2 * math.pi / Wheel.segments < 1) return P.navy;
    if (d >= _ringIn) return Wheel.colorAt(seg).paletteIndex;
    if (d >= _ringIn - 1) return P.navy;
    return seg == face.landed ? P.forest : P.ink;
  }

  void _flush(Canvas canvas, Paint paint, int color) {
    if (_used[color] == 0) return;
    paint.color = pc(color);
    canvas.drawRawPoints(ui.PointMode.lines, Float32List.sublistView(_runs[color], 0, _used[color]), paint);
    _used[color] = 0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final line = pixelPaint()..strokeWidth = 1;
    const w = 2 * radius;
    const left = cx - radius;
    const top = cy - radius;
    for (var y = 0; y < w; y++) {
      var start = 0;
      var color = -1;
      for (var x = 0; x <= w; x++) {
        final c = x == w ? -1 : _colorOf(y * w + x);
        if (c == color) continue;
        if (color >= 0) {
          if (_used[color] == _runs[color].length) _flush(canvas, line, color);
          final at = _used[color];
          _runs[color]
            ..[at] = left + start.toDouble()
            ..[at + 1] = top + y + 0.5
            ..[at + 2] = left + x.toDouble()
            ..[at + 3] = top + y + 0.5;
          _used[color] = at + 4;
        }
        color = c;
        start = x;
      }
    }
    for (var c = 0; c < 16; c++) {
      _flush(canvas, line, c);
    }
    for (var s = 0; s < Wheel.segments; s++) {
      final a = (s + 0.5 - face.position) * 2 * math.pi / Wheel.segments;
      final sx = math.sin(a);
      final sy = -math.cos(a);
      drawSymbol(
        canvas,
        Wheel.colorAt(s).symbol,
        (cx + sx * 61 - 4).roundToDouble(),
        (cy + sy * 61 - 4).roundToDouble(),
        color: pc(P.navy),
      );
      final m = Wheel.multipliers[s];
      TinyDigits.draw(
        canvas,
        '$m',
        (cx + sx * 43).roundToDouble(),
        (cy + sy * 43 - 2.5).roundToDouble(),
        pc(m == 24 ? P.yellow : (m == 6 ? P.orange : P.white)),
      );
    }
    final landed = face.landed;
    if (landed != null) {
      final c = Wheel.colorAt(landed);
      drawSymbol(canvas, c.symbol, cx - 8, cy - 16, scale: 2, color: pc(c.paletteIndex));
    }
    SpriteAtlas.instance.draw(canvas, _pointer[face.lean], cx - 3, 4, scale: 1);
  }

  @override
  bool shouldRepaint(WheelPainter old) => old.face != face;
}
