import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';

/// Vertical bars snapped to whole art pixels.
class PixelBarChart extends StatelessWidget {
  const PixelBarChart({required this.values, required this.max, super.key, this.color, this.height = 72});

  final List<num> values;
  final num max;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(painter: _BarPainter(values, max, color ?? pc(P.lilac)), size: Size.infinite),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter(this.values, this.max, this.color);

  final List<num> values;
  final num max;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const px = kPx;
    final base = pixelPaint(pc(P.slate));
    canvas.drawRect(Rect.fromLTWH(0, size.height - px, size.width, px), base);
    if (values.isEmpty) return;
    final slot = (size.width / values.length / px).floor() * px;
    final barW = math.max(px, slot - px);
    final fill = pixelPaint(color);
    for (var i = 0; i < values.length; i++) {
      final h = ((values[i] / math.max(1, max)) * (size.height - px) / px).floor() * px;
      canvas.drawRect(Rect.fromLTWH(i * slot, size.height - px - h, barW, h), fill);
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.values != values || old.max != max || old.color != color;
}
