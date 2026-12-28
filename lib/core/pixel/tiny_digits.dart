import 'dart:ui';

import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';

/// 3x5 white-mask digits (plus a few signs) for labels too small for the pixel font.
abstract final class TinyDigits {
  static const Map<String, Sprite> glyphs = {
    '0': ['444', '4.4', '4.4', '4.4', '444'],
    '1': ['.4.', '44.', '.4.', '.4.', '444'],
    '2': ['444', '..4', '444', '4..', '444'],
    '3': ['444', '..4', '.44', '..4', '444'],
    '4': ['4.4', '4.4', '444', '..4', '..4'],
    '5': ['444', '4..', '444', '..4', '444'],
    '6': ['444', '4..', '444', '4.4', '444'],
    '7': ['444', '..4', '..4', '.4.', '.4.'],
    '8': ['444', '4.4', '444', '4.4', '444'],
    '9': ['444', '4.4', '444', '..4', '444'],
    '.': ['.', '.', '.', '.', '4'],
    '-': ['..', '..', '44', '..', '..'],
    '+': ['...', '.4.', '444', '.4.', '...'],
    'x': ['...', '4.4', '.4.', '4.4', '...'],
    '/': ['..4', '..4', '.4.', '4..', '4..'],
    ':': ['.', '4', '.', '4', '.'],
    '%': ['4.4', '..4', '.4.', '4..', '4.4'],
  };

  static double width(String text) {
    var w = -1.0;
    for (var i = 0; i < text.length; i++) {
      w += glyphs[text[i]]!.spriteWidth + 1;
    }
    return w;
  }

  /// Draws [text] centred on [cx] with its top at [y].
  static void draw(Canvas canvas, String text, double cx, double y, Color color) {
    final w = width(text);
    Mirror.upright(canvas, (cx - w / 2).roundToDouble(), w, () => _draw(canvas, text, cx, y, color));
  }

  static void _draw(Canvas canvas, String text, double cx, double y, Color color) {
    var x = (cx - width(text) / 2).roundToDouble();
    for (var i = 0; i < text.length; i++) {
      final g = glyphs[text[i]]!;
      drawTinted(canvas, g, x, y, color);
      x += g.spriteWidth + 1;
    }
  }
}
