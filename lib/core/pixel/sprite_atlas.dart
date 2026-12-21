import 'dart:collection';
import 'dart:ui' as ui;

import 'package:pocket_pixels/core/pixel/palette.dart';

/// A sprite is a list of equal-length rows. Each char is a hex palette index
/// (`0`-`f`) or `.` for transparent.
typedef Sprite = List<String>;

/// Renders sprite grids to [ui.Image]s once and caches them.
///
/// Images are 1 texel per cell; draw them scaled with `FilterQuality.none`.
class SpriteAtlas {
  SpriteAtlas._();

  static final SpriteAtlas instance = SpriteAtlas._();

  final Map<Sprite, ui.Image> _cache = HashMap<Sprite, ui.Image>.identity();
  Palette _palette = Palette.current;

  static final ui.Paint _paint = ui.Paint()
    ..isAntiAlias = false
    ..filterQuality = ui.FilterQuality.none;

  /// Renders every sprite in [sprites] up front.
  void warmUp(Iterable<Sprite> sprites) {
    sprites.forEach(image);
  }

  /// Drops cached images (e.g. after the palette changes).
  void invalidate() {
    for (final img in _cache.values) {
      img.dispose();
    }
    _cache.clear();
    _palette = Palette.current;
  }

  int get cachedCount => _cache.length;

  ui.Image image(Sprite sprite) {
    if (!identical(_palette, Palette.current)) invalidate();
    return _cache[sprite] ??= _render(sprite);
  }

  ui.Image _render(Sprite sprite) {
    final h = sprite.length;
    final w = h == 0 ? 0 : sprite.first.length;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()..isAntiAlias = false;
    for (var y = 0; y < h; y++) {
      final row = sprite[y];
      for (var x = 0; x < row.length; x++) {
        final idx = _index(row.codeUnitAt(x));
        if (idx < 0) continue;
        paint.color = Palette.current[idx];
        canvas.drawRect(ui.Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), paint);
      }
    }
    final picture = recorder.endRecording();
    final img = picture.toImageSync(w < 1 ? 1 : w, h < 1 ? 1 : h);
    picture.dispose();
    return img;
  }

  static int _index(int c) {
    if (c >= 48 && c <= 57) return c - 48; // 0-9
    if (c >= 97 && c <= 102) return c - 87; // a-f
    if (c >= 65 && c <= 70) return c - 55; // A-F
    return -1;
  }

  /// Draws [sprite] with its top-left at ([x],[y]), each cell [scale] units.
  void draw(ui.Canvas canvas, Sprite sprite, double x, double y, {double scale = 1, ui.Paint? paint}) {
    final img = image(sprite);
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      ui.Rect.fromLTWH(x, y, img.width * scale, img.height * scale),
      paint ?? _paint,
    );
  }

  /// Draws [sprite] stretched into [dst].
  void drawRect(ui.Canvas canvas, Sprite sprite, ui.Rect dst, {ui.Paint? paint}) {
    final img = image(sprite);
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      dst,
      paint ?? _paint,
    );
  }
}

/// Width/height helpers for sprite grids.
extension SpriteSize on Sprite {
  int get spriteWidth => isEmpty ? 0 : first.length;
  int get spriteHeight => length;
}
