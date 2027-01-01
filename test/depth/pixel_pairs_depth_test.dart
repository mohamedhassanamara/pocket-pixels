import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_pairs/pixel_pairs_game.dart';
import 'package:pocket_pixels/games/pixel_pairs/pixel_pairs_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<PixelPairsLevel>(
    const PixelPairsGame(),
    build: PixelPairsGenerator.generate,
    print: (l) => '${l.cols} ${l.cards}',
    valid: (c, l) {
      expect(l.cards, hasLength(l.cols * l.rows));
      final (cols, rows) = PixelPairsGenerator.sizeFor(c.tier);
      expect(l.pairs * 2, cols * rows, reason: 'the shape never changes the number of cards');
      expect(l.cols <= 6 && l.rows <= 9, isTrue);
      for (final id in l.cards.toSet()..remove(-1)) {
        expect(l.cards.where((x) => x == id), hasLength(2));
      }
    },
    rising: {'number of pairs': (l) => l.pairs},
  );

  test('restless cards trade places and stay solvable', () {
    final logic = PixelPairsLogic(PixelPairsGenerator.generate(LevelConfig.world(const PixelPairsGame(), 199)));
    final every = logic.level.swapEvery;
    expect(every, greaterThan(0));
    var swaps = 0;
    for (var n = 0; n < 40; n++) {
      final a = logic.matched.indexOf(false);
      final b = [for (var i = 0; i < logic.cards.length; i++) i].firstWhere((i) => logic.cards[i] != logic.cards[a]);
      logic
        ..flip(a)
        ..flip(b);
      final before = [...logic.cards];
      final s = logic.hideMismatch();
      expect(s != null, logic.mismatches % every == 0);
      if (s == null) continue;
      swaps++;
      expect((logic.cards[s.$1], logic.cards[s.$2]), (before[s.$2], before[s.$1]));
    }
    expect(swaps, greaterThan(3));
    while (!logic.done) {
      final a = logic.matched.indexOf(false);
      logic
        ..flip(a)
        ..flip(logic.cards.lastIndexOf(logic.cards[a]));
    }
  });

  test('stars ask for more in later Worlds', () {
    expect(PixelPairsLogic.stars(18, 18), 3);
    expect(PixelPairsLogic.stars(18, 18, tight: 0.7), 2);
    expect(PixelPairsLogic.stars(12, 18, tight: 0.7), 3);
  });
}
