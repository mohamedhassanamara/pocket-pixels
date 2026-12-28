import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_game.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<BubblePopLevel>(
    const BubblePopGame(),
    build: BubblePopGenerator.generate,
    print: (l) => [l.colors, l.glyphs, l.target, l.targetCount, l.riseMin, l.seed],
    valid: (c, l) {
      expect(l.colors.toSet(), hasLength(l.colors.length));
      expect(l.glyphs.toSet(), hasLength(l.glyphs.length));
      expect(l.byGlyph ? l.glyphs : l.colors, contains(l.target));
      final field = BubbleField(l);
      while (!field.done && field.time < 200) {
        field.update(0.05);
        for (final b in field.pool) {
          if (b.state == Bubble.alive && b.target && b.y < 250) field.tap(b.x, b.y);
        }
      }
      expect(field.done, isTrue);
    },
    rising: {'targets': (l) => l.targetCount, 'speed': (l) => l.riseMax},
    falling: {'pause': (l) => l.spawnEvery},
  );
}
