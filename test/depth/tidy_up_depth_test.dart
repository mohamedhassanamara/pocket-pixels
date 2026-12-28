import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_game.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<TidyLevel>(
    const TidyUpGame(),
    build: TidyUpGenerator.generate,
    print: (l) => [
      for (final s in l.slots) (s.col, s.row, s.shape.name, s.kind),
      for (final i in l.items) (i.pileCol, i.pileRow),
    ],
    valid: (c, l) {
      expect(l.items, hasLength(TidyUpGenerator.itemCount(c.tier)));
      final shelf = {
        for (final s in l.slots)
          for (final (x, y) in s.shape.cells) (s.col + x, s.row + y),
      };
      final pile = {
        for (final i in l.items)
          for (final (x, y) in i.shape.cells) (i.pileCol + x, i.pileRow + y),
      };
      final cells = l.items.fold(0, (n, i) => n + i.shape.cells.length);
      expect((shelf.length, pile.length), (cells, cells), reason: 'nothing overlaps');
      expect(shelf.every((p) => p.$1 < l.cols && p.$2 < l.rows), isTrue);
      final logic = TidyLogic(l);
      for (final item in l.items) {
        expect(logic.drop(item, logic.freeSlotFor(item)), isTrue);
      }
      expect(logic.done, isTrue);
    },
    rising: {'items': (l) => l.items.length, 'cells': (l) => l.items.fold(0, (n, i) => n + i.shape.cells.length)},
  );
}
