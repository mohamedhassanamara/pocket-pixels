import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/view_flip.dart';

const kPixelFont = 'PressStart2P';

/// One menu "pixel" in logical dp. Borders are 1 px, shadows 2 px.
const double kPx = 3;

/// Text in the bundled pixel font. Respects system text scale (clamped).
class PixelText extends StatelessWidget {
  const PixelText(
    this.text, {
    super.key,
    this.size = 8,
    this.color,
    this.align,
    this.maxLines,
    this.height = 1.5,
    this.shadow = false,
  });

  final String text;
  final double size;
  final Color? color;
  final TextAlign? align;
  final int? maxLines;
  final double height;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final words = Text(
      text,
      textAlign: align,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5),
      style: pixelStyle(size: size, color: color ?? pc(P.white), height: height).copyWith(
        shadows: shadow ? [Shadow(color: pc(P.navy), offset: Offset(size / 8, size / 8))] : null,
      ),
    );
    final flip = ViewFlip.maybeOf(context);
    return flip == null ? words : Transform.flip(flipX: flip.x, flipY: flip.y, child: words);
  }
}

TextStyle pixelStyle({double size = 8, Color? color, double height = 1.5}) =>
    TextStyle(fontFamily: kPixelFont, fontSize: size, height: height, color: color ?? pc(P.white), letterSpacing: 0);
