import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_game.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<SandLevel>(
    const SandGardenGame(),
    build: SandGardenGenerator.generate,
    print: (l) => [l.strokes, l.stones],
    valid: (c, l) {
      final logic = SandLogic(l);
      for (final s in l.strokes) {
        expect(s.length, greaterThan(5));
        for (var i = 0; i < s.length; i++) {
          final (x, y) = s[i];
          expect(x, inInclusiveRange(1, kSandCols - 2));
          expect(y, inInclusiveRange(1, kSandRows - 2));
          if (i == 0) continue;
          final (px, py) = s[i - 1];
          expect((x - px).abs() <= 1 && (y - py).abs() <= 1, isTrue);
          logic.rake(px + 0.5, py + 0.5, x + 0.5, y + 0.5);
        }
      }
      expect(logic.coverage, 1);
      expect(logic.canFinish, isTrue);
      expect(SandLogic(l).patternCount, inInclusiveRange(50, 700));
    },
    rising: {'coverage': (l) => l.threshold},
  );
}
