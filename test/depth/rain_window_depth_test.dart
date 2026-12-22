import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/rain_window/rain_window_game.dart';
import 'package:pocket_pixels/games/rain_window/rain_window_logic.dart';

import '../games/rain_window_test.dart' show solve;
import 'depth_check.dart';

void main() {
  checkDepth<RainLevel>(
    const RainWindowGame(),
    build: RainWindowGenerator.generate,
    print: (l) => [l.rings, l.drops],
    valid: (c, l) {
      expect(l.rings, hasLength(RainWindowGenerator.ringsFor(c.tier)));
      expect(l.drops.fold(0, (a, d) => a + d.$3), l.rings.fold(0, (a, r) => a + r.$3));
      for (final (x, y, s) in [...l.rings, ...l.drops]) {
        expect(x, inInclusiveRange(kGlassLeft + dropRadius(s), kGlassRight - dropRadius(s)));
        expect(y, inInclusiveRange(kGlassTop + dropRadius(s), kGlassBottom - dropRadius(s)));
      }
      final w = RainWindow(l);
      expect(solve(w), lessThan(90));
      expect(w.complete, isTrue);
    },
    rising: {'rings': (l) => l.rings.length, 'water': (l) => l.drops.fold(0, (a, d) => a + d.$3)},
  );
}
