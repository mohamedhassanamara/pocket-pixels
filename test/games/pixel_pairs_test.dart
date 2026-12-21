import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_pairs/pixel_pairs_logic.dart';

void main() {
  test('every level has each symbol exactly twice and a growing grid', () {
    var lastCells = 0;
    for (var l = 0; l < 30; l++) {
      final level = PixelPairsGenerator.generate(LevelConfig.forLevel('pixel_pairs', l));
      expect(level.cards.length, level.cols * level.rows);
      expect(level.cards.length.isEven, isTrue);
      final counts = <int, int>{};
      for (final c in level.cards) {
        counts[c] = (counts[c] ?? 0) + 1;
      }
      expect(counts.values.every((v) => v == 2), isTrue);
      expect(level.cards.length, greaterThanOrEqualTo(lastCells));
      lastCells = level.cards.length;
    }
    expect(PixelPairsGenerator.sizeFor(0), (2, 3));
    expect(PixelPairsGenerator.sizeFor(29), (6, 6));
  });

  test('generation is deterministic per seed', () {
    final a = PixelPairsGenerator.generate(LevelConfig.forLevel('pixel_pairs', 7));
    final b = PixelPairsGenerator.generate(LevelConfig.forLevel('pixel_pairs', 7));
    expect(a.cards, b.cards);
  });

  test('flip rules: match, mismatch, ignore', () {
    final logic = PixelPairsLogic(const PixelPairsLevel(cols: 2, rows: 2, cards: [0, 1, 0, 1]));
    expect(logic.flip(0), FlipOutcome.first);
    expect(logic.flip(0), FlipOutcome.ignored);
    expect(logic.flip(1), FlipOutcome.mismatch);
    expect(logic.flip(2), FlipOutcome.ignored); // must hide first
    logic.hideMismatch();
    expect(logic.flip(0), FlipOutcome.first);
    expect(logic.flip(2), FlipOutcome.match);
    expect(logic.flip(1), FlipOutcome.first);
    expect(logic.flip(3), FlipOutcome.match);
    expect(logic.done, isTrue);
    expect(logic.mismatches, 1);
  });

  test('stars by mismatches', () {
    expect(PixelPairsLogic.stars(0, 6), 3);
    expect(PixelPairsLogic.stars(6, 6), 3);
    expect(PixelPairsLogic.stars(10, 6), 2);
    expect(PixelPairsLogic.stars(30, 6), 1);
  });
}
