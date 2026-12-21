import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_game.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_logic.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_painter.dart';

import '../helpers/game_harness.dart';

TidyLevel _level(int i) => TidyUpGenerator.generate(LevelConfig.forLevel('tidy_up', i));

void _assertPacked(Iterable<(TidyShape, int, int)> parts, int cols, int rows) {
  final used = <(int, int)>{};
  for (final (shape, c, r) in parts) {
    for (final (dc, dr) in shape.cells) {
      final cell = (c + dc, r + dr);
      expect(cell.$1, inInclusiveRange(0, cols - 1));
      expect(cell.$2, inInclusiveRange(0, rows - 1));
      expect(used.add(cell), isTrue, reason: 'overlap at $cell');
    }
  }
}

void main() {
  test('every level: each item has its own fitting slot, all packed inside', () {
    var lastItems = 0;
    var lastShapes = 0;
    for (var l = 0; l < 30; l++) {
      final level = _level(l);
      expect(level.items.length, TidyUpGenerator.itemCount(l), reason: 'level $l');
      expect(level.slots.length, level.items.length);
      expect(level.items.length, greaterThanOrEqualTo(lastItems));
      lastItems = level.items.length;
      // Greedy assignment succeeds => a perfect matching exists (slots are interchangeable per kind+shape).
      final logic = TidyLogic(level);
      for (final item in level.items) {
        final slot = logic.freeSlotFor(item);
        expect(slot, isNotNull, reason: 'level $l item ${item.id}');
        expect(logic.drop(item, slot), isTrue);
      }
      expect(logic.done, isTrue);
      expect(logic.misdrops, 0);
      _assertPacked([for (final s in level.slots) (s.shape, s.col, s.row)], level.cols, level.rows);
      _assertPacked(
        [for (final i in level.items) (i.shape, i.pileCol, i.pileRow)],
        TidyUpGenerator.pileCols,
        TidyUpGenerator.pileRows,
      );
      final shapes = level.items.map((i) => i.shape).toSet().length;
      lastShapes = math.max(lastShapes, shapes);
    }
    expect(lastShapes, greaterThanOrEqualTo(4));
    expect(_level(29).items.any((i) => i.shape.cells.length > 2), isTrue);
    expect(_level(0).items.every((i) => i.shape == TidyShape.dot), isTrue);
  });

  test('generation is deterministic', () {
    final a = _level(17);
    final b = _level(17);
    expect([for (final s in a.slots) (s.col, s.row, s.kind)], [for (final s in b.slots) (s.col, s.row, s.kind)]);
  });

  test('wrong slot counts a misdrop and leaves the item free', () {
    const level = TidyLevel(
      cols: 3,
      rows: 1,
      slots: [
        TidySlot(id: 0, shape: TidyShape.dot, kind: 0, col: 0, row: 0),
        TidySlot(id: 1, shape: TidyShape.wide, kind: 1, col: 1, row: 0),
      ],
      items: [
        TidyItem(id: 0, shape: TidyShape.dot, kind: 0, pileCol: 0, pileRow: 0),
        TidyItem(id: 1, shape: TidyShape.wide, kind: 1, pileCol: 1, pileRow: 0),
      ],
    );
    final logic = TidyLogic(level);
    expect(logic.drop(level.items[0], level.slots[1]), isFalse);
    expect(logic.drop(level.items[0], null), isFalse);
    expect(logic.misdrops, 2);
    expect(logic.drop(level.items[0], level.slots[0]), isTrue);
    expect(logic.drop(level.items[0], level.slots[0]), isFalse); // already placed, no misdrop
    expect(logic.misdrops, 2);
    expect(logic.drop(level.items[1], level.slots[1]), isTrue);
    expect(logic.done, isTrue);
  });

  test('gentle stars', () {
    expect(TidyUpGenerator.stars(0, 3), 3);
    expect(TidyUpGenerator.stars(2, 3), 3);
    expect(TidyUpGenerator.stars(5, 3), 2);
    expect(TidyUpGenerator.stars(20, 3), 1);
  });

  testWidgets('dragging every item to its slot clears level 1', (tester) async {
    await pumpGame(tester, const TidyUpGame());
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final vp = tester.getRect(find.byType(PixelViewport));
    final scale = PixelViewport.scaleFor(vp.size, kGameSize, tester.view.devicePixelRatio);
    final origin = vp.center - Offset(kGameSize.width * scale / 2, kGameSize.height * scale / 2);
    Offset g(Offset logical) => origin + logical * scale;

    final level = _level(0);
    final layout = TidyLayout(level);
    final logic = TidyLogic(level);
    const half = Offset(TidyLayout.cell / 2, TidyLayout.cell / 2);
    for (final item in level.items) {
      final slot = logic.freeSlotFor(item)!;
      logic.drop(item, slot);
      final from = g(layout.home(item) + half);
      final to = g(layout.slotPos(slot) + half);
      final gesture = await tester.startGesture(from);
      for (var i = 1; i <= 10; i++) {
        await gesture.moveTo(Offset.lerp(from, to, i / 10)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
