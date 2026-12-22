import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_game.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<OddLevel>(
    const OddOneOutGame(),
    build: OddOneOutGenerator.generate,
    print: (l) => [for (final b in l.boards) (b.size, b.base, b.odd, b.oddIndex)],
    valid: (c, l) {
      expect(l.boards.length, OddOneOutGenerator.boardsFor(c.tier) + (c.has(LevelModifier.marathon) ? 2 : 0));
      for (final b in l.boards) {
        expect(b.oddIndex, inInclusiveRange(0, b.cells - 1));
        expect(OddGrid.diff(b.base, b.odd), greaterThan(0));
        if (b.kind == OddKind.mirror || b.kind == OddKind.rotation) {
          expect(OddGrid.shapeDiff(b.base, b.odd), greaterThanOrEqualTo(OddOneOutGenerator.minTurnDiff));
        }
      }
    },
    rising: {'cells': (l) => l.boards.first.cells, 'boards': (l) => l.boards.length},
  );
}
