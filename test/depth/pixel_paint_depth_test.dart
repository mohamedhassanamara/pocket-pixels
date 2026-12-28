import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_game.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_generator.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<PaintLevel>(
    const PixelPaintGame(),
    build: PixelPaintGenerator.generate,
    print: (l) => l.picture.grid,
    valid: (c, l) {
      expect(l.size, PaintPictureGenerator.sideFor(c.tier));
      expect(l.picture.grid.every((row) => row.length == l.size), isTrue);
      expect(l.colors.length, inInclusiveRange(3, 8));
      expect(l.paintable, greaterThan(l.size * l.size * 0.45));
      for (var k = 0; k < l.colors.length; k++) {
        expect(l.target.where((t) => t == k).length, greaterThan(1));
      }
    },
    rising: {'side': (l) => l.size, 'cells': (l) => l.paintable},
  );
}
