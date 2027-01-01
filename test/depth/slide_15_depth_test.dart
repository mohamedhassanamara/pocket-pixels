import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_game.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_logic.dart';

import '../helpers/slide_parity.dart';
import 'depth_check.dart';

void main() {
  checkDepth<Slide15Level>(
    const Slide15Game(),
    build: Slide15Generator.generate,
    print: (l) => [l.tiles, l.picture, l.descending, l.route],
    valid: (c, l) {
      expect(l.tiles.toSet(), {for (var i = 0; i < l.size * l.size; i++) i});
      expect(Slide15Logic(l).solved, isFalse);
      expect(l.descending, c.has(LevelModifier.reverse));
      expect(evenShuffle(l), isTrue);
    },
    rising: {'side': (l) => l.size},
  );

  test('a descending board is solved from high to low', () {
    expect(Slide15Logic.isSolved([8, 7, 6, 5, 4, 3, 2, 1, 0], descending: true), isTrue);
    expect(Slide15Logic.isSolved([8, 7, 6, 5, 4, 3, 2, 1, 0]), isFalse);
  });
}
