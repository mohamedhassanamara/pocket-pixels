import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_game.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_logic.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_pictures.dart';

import '../helpers/game_harness.dart';
import '../helpers/slide_parity.dart';

void main() {
  test('every level is a solvable, unsolved permutation and difficulty rises', () {
    var lastSize = 0;
    var lastScramble = 0;
    for (var l = 0; l < 30; l++) {
      final level = Slide15Generator.generate(LevelConfig.forLevel('slide_15', l));
      final n = level.size * level.size;
      expect(level.tiles.length, n);
      expect(level.tiles.toSet(), {for (var i = 0; i < n; i++) i}, reason: 'level $l is a permutation');
      // Read along the route, a board without its gap is an even shuffle of
      // the goal exactly when the gap sits an even way from home.
      expect(evenShuffle(level), isTrue, reason: 'level $l');
      expect(Slide15Logic(level).solved, isFalse, reason: 'level $l');
      expect(level.size, greaterThanOrEqualTo(lastSize));
      if (level.size == lastSize) expect(level.scrambleLength, greaterThanOrEqualTo(lastScramble));
      lastSize = level.size;
      lastScramble = level.scrambleLength;
      if (level.picture != null) expect(level.picture, lessThan(SlidePictures.all.length));
    }
  });

  test('solvability check rejects a swapped pair', () {
    final tiles = Slide15Generator.solved(4);
    expect(Slide15Logic.isSolvable(tiles, 4), isTrue);
    final t = tiles[0];
    tiles[0] = tiles[1];
    tiles[1] = t;
    expect(Slide15Logic.isSolvable(tiles, 4), isFalse);
    expect(Slide15Logic.isSolvable([2, 1, 3, 4, 5, 6, 7, 8, 0], 3), isFalse);
  });

  test('tap slides a row, swipe slides the neighbour, solve detection', () {
    final logic = Slide15Logic(const Slide15Level(size: 3, tiles: [1, 2, 3, 4, 5, 6, 0, 7, 8], scrambleLength: 2));
    expect(logic.tapCell(4), isEmpty); // not in the blank's row or column
    expect(logic.tapCell(0).length, 2); // column slide moves two tiles
    expect(logic.moves, 2);
    final l2 = Slide15Logic(const Slide15Level(size: 3, tiles: [1, 2, 3, 4, 5, 6, 0, 7, 8], scrambleLength: 2));
    final moves = l2.tapCell(8);
    expect(moves.length, 2);
    expect(l2.solved, isTrue);
    expect(l2.moves, 2);
    expect(l2.tapCell(7), isEmpty); // solved boards ignore input
    final l3 = Slide15Logic(const Slide15Level(size: 3, tiles: [1, 2, 3, 4, 5, 6, 7, 0, 8], scrambleLength: 1));
    expect(l3.swipe(0, -1), isEmpty); // no tile below the blank
    expect(l3.swipe(-1, 0).single.tile, 8);
    expect(l3.solved, isTrue);
  });

  test('stars and determinism', () {
    expect(Slide15Logic.stars(20, 20), 3);
    expect(Slide15Logic.stars(40, 20), 3);
    expect(Slide15Logic.stars(80, 20), 2);
    expect(Slide15Logic.stars(81, 20), 1);
    final a = Slide15Generator.generate(LevelConfig.forLevel('slide_15', 22));
    final b = Slide15Generator.generate(LevelConfig.forLevel('slide_15', 22));
    expect(a.tiles, b.tiles);
    expect(SlidePictures.padded25(0).length, 25);
    expect(SlidePictures.padded25(0).every((r) => r.length == 25), isTrue);
    for (final p in SlidePictures.all) {
      expect(p.length, 24);
      expect(p.every((r) => r.length == 24), isTrue);
    }
  });

  for (final level in [0, 6, 26]) {
    testWidgets('level ${level + 1} runs and accepts input', (tester) async {
      await pumpGame(tester, const Slide15Game(), level: level);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final center = tester.getCenter(find.byType(PixelViewport));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.dragFrom(center, const Offset(-60, 0));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
