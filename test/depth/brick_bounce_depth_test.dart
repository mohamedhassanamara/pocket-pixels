import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_game.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_levels.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import '../games/brick_bounce_test.dart' show steadyPlay;
import 'depth_check.dart';

void main() {
  checkDepth<BrickLayout>(
    const BrickBounceGame(),
    build: BrickLevels.generate,
    print: (l) => [for (final b in l.bricks) (b.col, b.row, b.kind)],
    valid: (c, l) {
      expect(l.breakableCount, greaterThan(15));
      expect(l.rows, inInclusiveRange(4, BB.maxRows));
      final grid = [for (var r = 0; r < l.rows; r++) List.filled(BB.cols, '.')];
      for (final b in l.bricks) {
        grid[b.row][b.col] = b.kind;
      }
      expect(BrickLevels.openFromBelow(grid), isTrue);
      // Beaten at a steady pace well before the clock runs out.
      expect(BrickWorld.par(l), lessThan(250));
    },
    rising: {'hits': (l) => l.totalHp, 'speed': (l) => l.ballSpeed},
  );

  for (var part = 0; part < 4; part++) {
    test('a steady player clears a spread of the 200 levels, part ${part + 1}', () {
      for (var i = part * 5 + 4; i < 200; i += 20) {
        final config = LevelConfig.world(const BrickBounceGame(), i);
        final w = BrickWorld(BrickLevels.generate(config), seed: config.seed);
        steadyPlay(w);
        expect(w.cleared, isTrue, reason: 'level ${i + 1}: left ${w.breakableLeft}, ${w.lives} lives, ${w.elapsed} s');
      }
    });
  }
}
