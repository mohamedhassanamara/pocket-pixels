import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_game.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<ToneLevel>(
    const TonePairsGame(),
    build: TonePairsGenerator.generate,
    print: (l) => [l.pitches, l.cards, l.hold],
    valid: (c, l) {
      for (var n = 0; n < l.pitches.length; n++) {
        expect(l.cards.where((x) => x == n), hasLength(n < l.pairs ? 2 : 1));
      }
      if (c.has(LevelModifier.decoys)) expect(l.singles, 2);
      final sorted = [...l.pitches]..sort();
      expect(sorted.first, greaterThanOrEqualTo(48));
      expect(sorted.last, lessThanOrEqualTo(96));
      for (var i = 1; i < sorted.length; i++) {
        expect(sorted[i] - sorted[i - 1], greaterThanOrEqualTo(l.gap));
      }
      // Rows must fit the screen.
      expect((l.cards.length / l.columns).ceil() * (l.columns == 4 ? 44 : 52), lessThanOrEqualTo(260));
      final g = TonePairs(l);
      for (var n = 0; n < l.pairs; n++) {
        g
          ..open(l.cards.indexOf(n))
          ..open(l.cards.lastIndexOf(n))
          ..update(1);
      }
      expect(g.complete, isTrue);
    },
    rising: {'pairs': (l) => l.pairs},
    falling: {'distance': (l) => l.gap},
  );
}
