import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/steady_path/steady_path_game.dart';
import 'package:pocket_pixels/games/steady_path/steady_path_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<SteadyLevel>(
    const SteadyPathGame(),
    build: SteadyGenerator.generate,
    print: (l) => [l.cell, l.path],
    valid: (c, l) {
      expect(l.cell, inInclusiveRange(12, 20));
      expect(steadyConnected(l), isTrue);
      expect(l.path.toSet(), hasLength(l.path.length));
      expect(l.path.every((p) => p.$1 >= 0 && p.$1 < l.cols && p.$2 >= 0 && p.$2 < l.rows), isTrue);
    },
    rising: {'cells of the way': (l) => l.path.length},
    falling: {'width': (l) => l.cell},
  );
}
