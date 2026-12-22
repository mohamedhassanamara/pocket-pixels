import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_game.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_generator.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<PipeFlowLevel>(
    const PipeFlowGame(),
    build: PipeFlowGenerator.generate,
    print: (l) => [for (final t in l.tiles) (t.kind.index, t.mask, t.color, t.bolted), l.start],
    valid: (c, l) {
      final done = PipeWater.flow(l, List.filled(l.cells, 0));
      final logic = PipeFlowLogic(l);
      expect(logic.outlets.every((i) => done.watered(l, i)), isTrue);
      expect(logic.solved, isFalse);
      expect(logic.wateredCount * 3, lessThanOrEqualTo(logic.outlets.length));
      // Par taps the way they turn here solve it.
      for (var i = 0; i < l.cells && !logic.solved; i++) {
        for (var n = PipeFlowLogic.turnsLeft(l.tiles[i], l.start[i], reverse: l.reverse); n > 0; n--) {
          logic.tap(i);
        }
      }
      expect(logic.solved, isTrue);
      expect(logic.moves, lessThanOrEqualTo(l.par));
    },
    rising: {'cells': (l) => l.cells, 'turns': (l) => l.par},
  );
}
