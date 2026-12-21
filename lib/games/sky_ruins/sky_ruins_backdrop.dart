import 'dart:ui' as ui;

import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_level.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_sprites.dart';

/// Pre-rendered pictures for a level, so a frame only draws a few images.
abstract final class SkyBackdrop {
  static const farWidth = 240;
  static const chunkCols = 20;
  static const height = 240;

  static ui.Image _render(int w, int h, void Function(ui.Canvas c) draw) {
    final recorder = ui.PictureRecorder();
    draw(ui.Canvas(recorder));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w, h);
    picture.dispose();
    return image;
  }

  /// A strip that repeats every [farWidth] pixels.
  static ui.Image far(RuinTheme t, int seed) => _render(farWidth, height, (c) {
    final p = pixelPaint();
    final rng = SeededRng(seed ^ 0x51);
    void rect(int color, double x, double y, double w, double h) {
      p.color = pc(color);
      c.drawRect(ui.Rect.fromLTWH(x, y, w, h), p);
    }

    rect(t.sky, 0, 0, farWidth.toDouble(), height.toDouble());
    final night = t.sky == P.navy;
    if (night) {
      for (var i = 0; i < 40; i++) {
        rect(i % 5 == 0 ? t.star : P.grey, rng.nextInt(238).toDouble(), rng.nextInt(170).toDouble(), 1, 1);
      }
      rect(P.sand, 180, 26, 18, 18);
      rect(P.sand, 177, 29, 24, 12);
      rect(P.sand, 183, 23, 12, 24);
      rect(t.sky, 186, 22, 16, 16);
    } else {
      p.colorFilter = ui.ColorFilter.mode(pc(t.star), ui.BlendMode.srcIn);
      final cloud = [for (final r in SkySprites.cloud) r.replaceAll('x', '4')];
      for (var i = 0; i < 5; i++) {
        SpriteAtlas.instance.draw(c, cloud, 6.0 + i * 47, 14.0 + rng.nextInt(80), paint: p);
      }
      p.colorFilter = null;
    }
    // Broken columns on floating rocks.
    final far = int.parse(t.far, radix: 16);
    for (var i = 0; i < 4; i++) {
      final x = 8.0 + i * 60;
      final top = 110.0 + rng.nextInt(50);
      final h = 26 + rng.nextInt(26);
      for (var y = 8.0; y < h; y += 6) {
        SpriteAtlas.instance.draw(c, t.pillar, x + 8, top + y);
      }
      SpriteAtlas.instance.draw(c, t.pillar, x + 8, top);
      final base = top + h + 6;
      for (var k = 0; k < 5; k++) {
        rect(far, x + k * 3, base + k * 3, 30.0 - k * 6, 3);
      }
    }
  });

  /// The fixed tiles, in pieces [chunkCols] wide.
  static List<ui.Image> tiles(SkyLevel level, RuinTheme t) {
    final g = level.grid;
    final atlas = SpriteAtlas.instance;
    return [
      for (var from = 0; from < g.cols; from += chunkCols)
        _render(chunkCols * 12, height, (c) {
          for (var k = 0; k < chunkCols && from + k < g.cols; k++) {
            for (var r = 0; r < SkyGrid.rows; r++) {
              final x = k * Tile.size;
              final y = r * Tile.size;
              switch (g.at(from + k, r)) {
                case Tile.stone:
                  atlas.draw(c, g.solid(from + k, r - 1) ? t.inner : t.top, x, y);
                case Tile.ledge:
                  atlas.draw(c, t.ledge, x, y);
                case Tile.spike:
                  atlas.draw(c, SkySprites.spikes, x, y);
              }
            }
          }
        }),
    ];
  }
}
