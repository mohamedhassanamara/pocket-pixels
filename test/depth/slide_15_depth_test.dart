import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_game.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<Slide15Level>(
    const Slide15Game(),
    build: Slide15Generator.generate,
    print: (l) => [l.tiles, l.picture, l.descending],
    valid: (c, l) {
      expect(l.tiles.toSet(), {for (var i = 0; i < l.size * l.size; i++) i});
      expect(Slide15Logic(l).solved, isFalse);
      expect(l.descending, c.has(LevelModifier.reverse));
      // The same parity as its goal: solvable.
      final n = l.size * l.size;
      final tiles = [
        for (final t in l.tiles)
          if (t == 0 || !l.descending) t else n - t,
      ];
      expect(Slide15Logic.isSolvable(tiles, l.size), isTrue);
    },
    rising: {'side': (l) => l.size},
  );

  test('a descending board is solved from high to low', () {
    expect(Slide15Logic.isSolved([8, 7, 6, 5, 4, 3, 2, 1, 0], descending: true), isTrue);
    expect(Slide15Logic.isSolved([8, 7, 6, 5, 4, 3, 2, 1, 0]), isFalse);
  });
}
