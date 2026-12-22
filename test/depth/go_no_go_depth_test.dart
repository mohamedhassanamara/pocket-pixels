import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_game.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<GoNoGoLevel>(
    const GoNoGoGame(),
    build: GoNoGoGenerator.generate,
    print: (l) => [l.window, for (final s in l.stimuli) (s.kind.index, s.slot)],
    valid: (c, l) {
      expect(l.stimuli.first.isGo, isTrue);
      expect(l.goCount, greaterThan(l.stimuli.length ~/ 2));
      expect(l.goCount, lessThan(l.stimuli.length));
      expect(l.window, greaterThanOrEqualTo(0.44));
      for (var i = 1; i < l.stimuli.length; i++) {
        expect(l.stimuli[i].slot, isNot(l.stimuli[i - 1].slot));
      }
    },
    rising: {'critters': (l) => l.stimuli.length},
    falling: {'window': (l) => l.window},
  );
}
