import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';

/// A stepped "blinds" wipe: the new page is revealed in 8 discrete bands
/// that each grow in 6 frames. No easing, no blending.
class PixelWipe extends StatelessWidget {
  const PixelWipe({required this.animation, required this.child, super.key});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final v = animation.value;
        if (v >= 1) return child!;
        final step = (v * 6).floor() / 6;
        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: pc(P.navy)),
            ClipPath(clipper: _BlindsClipper(step), child: child),
          ],
        );
      },
    );
  }
}

class _BlindsClipper extends CustomClipper<Path> {
  _BlindsClipper(this.t);

  final double t;
  static const bands = 8;

  @override
  Path getClip(Size size) {
    final path = Path();
    final bandH = size.height / bands;
    for (var i = 0; i < bands; i++) {
      final h = (bandH * t).ceilToDouble();
      path.addRect(Rect.fromLTWH(0, i * bandH, size.width, h));
    }
    return path;
  }

  @override
  bool shouldReclip(_BlindsClipper old) => old.t != t;
}
