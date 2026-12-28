import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_game.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<TrailLevel>(
    const TrailRecallGame(),
    build: TrailRecallGenerator.generate,
    print: (l) => [l.size, l.trails, l.step, l.backwards],
    valid: (c, l) {
      expect(l.trails, hasLength(c.has(LevelModifier.marathon) ? 5 : 3));
      for (final t in l.trails) {
        for (var i = 1; i < t.length; i++) {
          final (dx, dy) = (t[i] % l.size - t[i - 1] % l.size, t[i] ~/ l.size - t[i - 1] ~/ l.size);
          expect(dx.abs() + dy.abs(), 1);
        }
      }
      final g = TrailRecall(l);
      while (g.phase != TrailPhase.done) {
        g.update(0.5);
        while (g.phase == TrailPhase.trace) {
          expect(g.touch(g.trail[g.found]), isNot(TrailEvent.wrong));
        }
      }
      expect(g.mistakes, 0);
    },
    rising: {'steps': (l) => l.trails[1].length},
    falling: {'time per step': (l) => l.step},
  );
}
