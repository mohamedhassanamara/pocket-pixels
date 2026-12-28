import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_game.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<CountLevel>(
    const QuickCountGame(),
    build: QuickCountGenerator.generate,
    print: (l) => [l.flash, for (final r in l.rounds) (r.target, r.cells, r.choices)],
    valid: (c, l) {
      expect(l.flash, greaterThan(0.75));
      for (final r in l.rounds) {
        expect(r.choices, contains(r.answer));
        expect(r.choices.toSet(), hasLength(4));
        expect(r.answer, inInclusiveRange(2, 13));
        expect(r.crowd, lessThanOrEqualTo(30));
      }
    },
    rising: {'animals': (l) => l.rounds.first.crowd, 'rounds': (l) => l.rounds.length},
    falling: {'flash': (l) => l.flash},
  );
}
