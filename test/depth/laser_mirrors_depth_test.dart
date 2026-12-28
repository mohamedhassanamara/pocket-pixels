import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_game.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<LaserLevel>(
    const LaserMirrorsGame(),
    build: LaserGenerator.generate,
    print: (l) => [l.cols, l.source, l.kinds.map((k) => k.index).toList(), l.start],
    valid: (c, l) {
      expect(LaserRules.solves(l.cols, l.rows, l.source, l.kinds, l.solution), isTrue);
      expect(LaserRules.solves(l.cols, l.rows, l.source, l.kinds, l.start), isFalse);
      expect(l.best, greaterThan(0));
      expect(l.solution.indexed.where((e) => l.kinds[e.$1] == LaserKind.socket && e.$2 >= 0).length, l.tray);
      final g = LaserMirrors(l, tight: c.tight(0.35));
      expect(g.threeStars, greaterThan(l.best));
      expect(g.twoStars, greaterThan(g.threeStars));
    },
    rising: {'taps needed': (l) => l.best, 'crystals': (l) => l.crystals, 'cells': (l) => l.kinds.length},
  );
}
