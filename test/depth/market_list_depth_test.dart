import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/market_list/market_list_game.dart';
import 'package:pocket_pixels/games/market_list/market_list_logic.dart';
import 'package:pocket_pixels/games/market_list/market_list_sprites.dart';

import 'depth_check.dart';

void main() {
  checkDepth<MarketLevel>(
    const MarketListGame(),
    build: (c) => MarketGenerator.generate(c, foodCount: Foods.count),
    print: (l) => [l.list, l.shelf, l.ordered, l.backwards],
    valid: (c, l) {
      expect(l.shelf.toSet(), hasLength(l.shelf.length));
      expect(l.shelf, containsAll(l.list));
      expect(l.shelf.length, greaterThan(l.list.length));
      expect(l.memoTime, greaterThan(3.5));
      final logic = MarketLogic(l)
        ..tick(1.1)
        ..ready();
      for (var n = 0; n < l.list.length; n++) {
        logic.pick(l.shelf.indexOf(l.list[l.wanted(n)]));
      }
      expect((logic.phase, logic.mistakes), (MarketPhase.done, 0));
    },
    rising: {'foods': (l) => l.list.length, 'shelf': (l) => l.shelf.length},
    falling: {'time per food': (l) => (l.memoTime - 1.5) / l.list.length},
  );
}
