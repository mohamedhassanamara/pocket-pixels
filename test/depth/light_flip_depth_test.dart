import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/light_flip/light_flip_game.dart';
import 'package:pocket_pixels/games/light_flip/light_flip_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<LightFlipLevel>(
    const LightFlipGame(),
    build: LightFlipGenerator.generate,
    print: (l) => [l.lights, l.corners, l.gaps],
    valid: (c, l) {
      expect(l.corners, c.has(LevelModifier.reverse));
      // No cell is cut off from all the others: it would solve itself.
      for (var i = 0; i < l.size * l.size && !l.corners; i++) {
        if (l.isGap(i)) continue;
        expect(LightFlipSolver.popCount(LightFlipSolver.pressMask(l.size, i, gaps: l.gaps)), greaterThan(1));
      }
      final best = LightFlipSolver.solve(l.size, l.lights, corners: l.corners, gaps: l.gaps)!;
      expect(best.length, l.optimal);
      expect(l.optimal, inInclusiveRange(1, l.scramble.length));
      final logic = LightFlipLogic(l);
      expect(logic.solved, isFalse);
      best.forEach(logic.press);
      expect((logic.solved, logic.moves), (true, l.optimal));
    },
    rising: {'side': (l) => l.size, 'presses': (l) => l.optimal},
  );
}
