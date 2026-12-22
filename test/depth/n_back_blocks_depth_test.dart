import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/n_back_blocks/n_back_blocks_game.dart';
import 'package:pocket_pixels/games/n_back_blocks/n_back_blocks_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<NBackLevel>(
    const NBackBlocksGame(),
    build: NBackGenerator.generate,
    print: (l) => [l.n, l.positions, l.ghosts, l.interval],
    valid: (c, l) {
      expect(l.matchCount, (l.scoredSteps * NBackGenerator.matchRatio).round());
      expect(l.interval, greaterThan(1.3));
      expect(l.length * l.interval, lessThan(120));
      for (var i = 0; i < l.ghosts.length; i++) {
        expect(l.ghosts[i], isNot(l.positions[i]));
      }
    },
    rising: {'N': (l) => l.n, 'blocks': (l) => l.length},
  );
}
