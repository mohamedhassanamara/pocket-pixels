import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_game.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<GemLevel>(
    const GemSwapGame(),
    build: GemSwapGenerator.generate,
    print: (l) => [l.board, l.ice, l.colors, l.acorns, l.seed],
    valid: (c, l) {
      for (var i = 0; i < l.board.length; i++) {
        expect(GemRules.matchAt(l.board, i), isFalse);
      }
      expect(GemRules.moves(List.of(l.board)), isNotEmpty);
      expect(l.colors.length + l.iceCount + l.acorns, greaterThan(0));
      expect(l.board.where((k) => k == Gem.acornKind), hasLength(l.acorns));
      expect(l.moves, inInclusiveRange(7, 66));
    },
    rising: {
      'goals': (l) => l.colors.values.fold(0, (a, b) => a + b) + l.iceCount * 2 + l.acorns * 12,
      'colours': (l) => l.kinds,
    },
  );
}
