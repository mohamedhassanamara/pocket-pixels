import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_game.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_generator.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_levels.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import 'depth_check.dart';

void main() {
  checkDepth<CrateLevel>(
    const CratePushGame(),
    build: CratePushGenerator.generate,
    print: (l) => [l.width, l.walls, l.goals, l.crates, l.player],
    valid: (c, l) {
      expect(l.enclosed, isTrue);
      expect(l.crates, hasLength(CratePushGenerator.cratesFor(c.tier)));
      expect(l.goals, hasLength(l.crates.length));
      expect(l.region, containsAll({...l.crates, ...l.goals}));
      expect(l.optimalMoves, greaterThanOrEqualTo(CratePushGenerator.movesFor(c) * 0.6));
      expect(l.crates.every(l.goals.contains), isFalse);
      // Solvable at all, by the forward solver's own reasoning about dead cells.
      expect(CrateSolver.liveCells(l), containsAll(l.crates));
    },
    rising: {'moves': (l) => l.optimalMoves, 'crates': (l) => l.crates.length},
  );

  // The forward solver is slow on big rooms, so this looks at a spread.
  for (var part = 0; part < 4; part++) {
    test('the fewest moves are confirmed by the forward solver, part ${part + 1}', () {
      for (var i = part * 5; i < 200; i += 20) {
        final l = CratePushGenerator.generate(LevelConfig.world(const CratePushGame(), i));
        expect(CrateSolver.minMoves(l), l.optimalMoves, reason: 'level ${i + 1}');
      }
    });
  }

  test('the hand-made maps are the Classic World', () {
    expect(const CratePushGame().bonusWorld.name, 'Classic');
    expect(const CratePushGame().bonusWorld.count, crateLevels.length);
  });
}
