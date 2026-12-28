import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/echo_tones/echo_tones_game.dart';
import 'package:pocket_pixels/games/echo_tones/echo_tones_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<EchoLevel>(
    const EchoTonesGame(),
    build: EchoGenerator.generate,
    print: (l) => [l.sequence, l.startLength, l.noteOn, l.backwards],
    valid: (c, l) {
      expect(l.target, inInclusiveRange(3, 17));
      expect(l.startLength, inInclusiveRange(2, l.target));
      expect(l.noteOn, greaterThan(0.18));
      for (var i = 2; i < l.target; i++) {
        expect({l.sequence[i], l.sequence[i - 1], l.sequence[i - 2]}.length, greaterThan(1));
      }
      final logic = EchoLogic(l);
      while (!logic.finished) {
        logic.tick(0.1);
        if (logic.phase == EchoPhase.input) logic.press(logic.wanted);
      }
      expect((logic.phase, logic.best, logic.mistakes), (EchoPhase.done, l.target, 0));
    },
    rising: {'length': (l) => l.target},
    falling: {'note length': (l) => l.noteOn},
  );
}
