import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_game.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<FlankerLevel>(
    const ArrowFlankerGame(),
    build: FlankerGenerator.generate,
    print: (l) => [l.window, l.reverse, for (final t in l.trials) (t.target, t.flanker, t.offsetX, t.offsetY)],
    valid: (c, l) {
      for (final t in l.trials) {
        expect(l.answerOf(t), inInclusiveRange(0, l.directions - 1));
        expect(t.flanker, inInclusiveRange(-1, l.directions - 1));
        expect(t.flanker == t.target, t.type == FlankerType.congruent);
        // The row stays on its card, clear of the time bar.
        expect(18 + t.offsetX, greaterThanOrEqualTo(2));
        expect(18 + t.offsetX + 144, lessThanOrEqualTo(178));
        expect(FlankerLayout.rowY + t.offsetY + 30, lessThan(144));
        expect(FlankerLayout.rowY + t.offsetY - 4, greaterThan(66));
      }
      expect(l.window, greaterThan(0.75));
    },
    rising: {'conflict': (l) => l.share(FlankerType.incongruent)},
    falling: {'window': (l) => l.window},
  );
}
