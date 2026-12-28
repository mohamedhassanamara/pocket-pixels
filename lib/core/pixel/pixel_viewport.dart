import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';

/// Default logical resolution for games (9:16).
const kGameSize = Size(180, 320);

/// Lays [child] out at [logicalSize] and scales it by the largest factor
/// that fits and maps each art pixel to whole device pixels. Leftover space is letterboxed with the background.
///
/// Inside, one logical unit is one art pixel; pointer positions are in
/// logical units too.
class PixelViewport extends StatelessWidget {
  const PixelViewport({
    required this.child,
    super.key,
    this.logicalSize = kGameSize,
    this.background,
    this.roomy = false,
  });

  final Widget child;
  final Size logicalSize;
  final Color? background;

  /// Puts the picture at the top and lets [child] paint on the empty screen
  /// around it, whose size it finds in [ViewportRoom].
  final bool roomy;

  /// Dp per art pixel: the largest size that fits where every art pixel covers
  /// a whole number of device pixels ([dpr] device pixels per dp).
  static double scaleFor(Size available, Size logical, double dpr) {
    final fit = math.min(available.width / logical.width, available.height / logical.height) * dpr;
    return math.max(1, (fit + 1e-6).floor()) / dpr;
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background ?? pc(P.navy),
      child: LayoutBuilder(
        builder: (context, c) {
          final scale = scaleFor(c.biggest, logicalSize, MediaQuery.devicePixelRatioOf(context));
          final spareX = (c.maxWidth / scale - logicalSize.width) / 2;
          final room = Rect.fromLTRB(-spareX, 0, logicalSize.width + spareX, c.maxHeight / scale);
          return Align(
            alignment: roomy ? Alignment.topCenter : Alignment.center,
            child: SizedBox(
              width: logicalSize.width * scale,
              height: logicalSize.height * scale,
              child: ClipRect(
                clipBehavior: roomy ? Clip.none : Clip.hardEdge,
                child: FittedBox(
                  // Exact scale, so FittedBox is a pure scale.
                  fit: BoxFit.fill,
                  alignment: Alignment.topLeft,
                  child: SizedBox.fromSize(
                    size: logicalSize,
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
                      child: roomy ? ViewportRoom(room: room, scale: scale, child: child) : child,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The screen a roomy [PixelViewport] has, in art pixels of its picture.
class ViewportRoom extends InheritedWidget {
  const ViewportRoom({required this.room, required this.scale, required super.child, super.key});

  final Rect room;

  /// Dp per art pixel.
  final double scale;

  static ViewportRoom? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ViewportRoom>();

  @override
  bool updateShouldNotify(ViewportRoom old) => old.room != room || old.scale != scale;
}

/// Paint helper with antialiasing off.
Paint pixelPaint([Color? color]) => Paint()
  ..isAntiAlias = false
  ..filterQuality = FilterQuality.none
  ..color = color ?? const Color(0xFFFFFFFF);

/// Draws a 1-px rectangle outline at integer coordinates.
void strokeRectPx(Canvas canvas, Rect r, Paint paint) {
  canvas
    ..drawRect(Rect.fromLTWH(r.left, r.top, r.width, 1), paint)
    ..drawRect(Rect.fromLTWH(r.left, r.bottom - 1, r.width, 1), paint)
    ..drawRect(Rect.fromLTWH(r.left, r.top, 1, r.height), paint)
    ..drawRect(Rect.fromLTWH(r.right - 1, r.top, 1, r.height), paint);
}
