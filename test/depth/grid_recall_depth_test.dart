import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/grid_recall/grid_recall_game.dart';
import 'package:pocket_pixels/games/grid_recall/grid_recall_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<GridRecallLevel>(
    const GridRecallGame(),
    build: GridRecallGenerator.generate,
    print: (l) => [l.size, l.patterns, l.decoys, l.flashTime, l.turned],
    valid: (c, l) {
      expect(l.rounds, c.has(LevelModifier.marathon) ? 5 : 3);
      expect(l.flashTime, greaterThan(1));
      for (var r = 0; r < l.rounds; r++) {
        final all = {...l.patterns[r], ...l.decoysOf(r)};
        expect(all, hasLength(l.patterns[r].length + l.decoysOf(r).length));
        expect(all.every((x) => x >= 0 && x < l.size * l.size), isTrue);
        expect(all.length, lessThan(l.size * l.size * 0.7));
      }
      // Tapping the right cells always clears it.
      final logic = GridRecallLogic(l);
      while (logic.phase != RecallPhase.done) {
        logic.tick(0.5);
        if (logic.phase == RecallPhase.input) [...logic.pattern].forEach(logic.tap);
      }
      expect(logic.errors, 0);
    },
    rising: {'lit cells': (l) => l.patterns.first.length, 'hollow cells': (l) => l.decoysOf(0).length},
  );

  test('a turned board wants the opposite cells', () {
    final logic = GridRecallLogic(
      const GridRecallLevel(
        size: 3,
        patterns: [
          {0, 1},
        ],
        flashTime: 1,
        turned: true,
      ),
    );
    expect(logic.flashed, {0, 1});
    expect(logic.pattern, {8, 7});
  });
}
