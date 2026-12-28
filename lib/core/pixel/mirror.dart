import 'dart:ui';

/// Mirrored stages: the rules never notice, only the picture and the input are
/// turned round. Whatever has to stay readable is turned back here.
abstract final class Mirror {
  static const double _width = 180;

  /// Set while a mirrored stage is being painted.
  static bool on = false;

  /// Paints [draw] mirrored.
  static void paint(Canvas canvas, void Function() draw) {
    on = true;
    canvas
      ..save()
      ..translate(_width, 0)
      ..scale(-1, 1);
    try {
      draw();
    } finally {
      canvas.restore();
      on = false;
    }
  }

  /// Draws something readable, such as text, between [left] and
  /// `left + width`: at the mirrored place, but the right way round.
  static void upright(Canvas canvas, double left, double width, void Function() draw) {
    if (!on) return draw();
    canvas
      ..save()
      ..translate(left * 2 + width, 0)
      ..scale(-1, 1);
    draw();
    canvas.restore();
  }

  /// Draws a part of the screen, such as the HUD, as if nothing were mirrored.
  static void whole(Canvas canvas, void Function() draw) {
    if (!on) return draw();
    upright(canvas, 0, _width, () {
      on = false;
      draw();
      on = true;
    });
  }
}
