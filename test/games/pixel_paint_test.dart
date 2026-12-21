import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_game.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_logic.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_painter.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_pictures.dart';

import '../helpers/game_harness.dart';

void main() {
  test('30 square pictures, 12..24, non-decreasing, <= 8 colours, valid digits', () {
    expect(kPaintPictures.length, 30);
    expect(kPaintPictures.map((p) => p.name).toSet().length, 30);
    var last = 0;
    for (final p in kPaintPictures) {
      final n = p.grid.length;
      expect(n, inInclusiveRange(12, 24), reason: p.name);
      expect(p.grid.every((r) => r.length == n), isTrue, reason: '${p.name} must be square/rectangular');
      expect(n, greaterThanOrEqualTo(last), reason: p.name);
      last = n;
      final chars = p.grid.join().split('').toSet()..remove('.');
      expect(chars.every((c) => RegExp('[0-9a-f]').hasMatch(c)), isTrue, reason: p.name);
      expect(chars.length, inInclusiveRange(2, 8), reason: p.name);
      // Enough to paint and not mostly empty.
      final level = PaintLevel(p);
      expect(level.paintable, greaterThan(n * n ~/ 3), reason: p.name);
    }
    expect(kPaintPictures.first.grid.length, 12);
    expect(kPaintPictures.last.grid.length, 24);
  });

  test('every level is paintable to completion and fits the layout', () {
    for (var l = 0; l < 30; l++) {
      final level = PixelPaintGenerator.generate(LevelConfig.forLevel('pixel_paint', l));
      expect(identical(level.picture, kPaintPictures[l]), isTrue);
      final layout = PaintLayout(level);
      expect(layout.left, greaterThanOrEqualTo(0));
      expect(PaintLayout.top + level.size * layout.cell, lessThan(PaintLayout.legendTop - 8));
      final logic = PaintLogic(level);
      for (var k = 0; k < level.colors.length; k++) {
        logic.select(k);
        for (var i = 0; i < level.target.length; i++) {
          logic.paint(i);
        }
        expect(logic.numberDone(k), isTrue);
      }
      expect(logic.done, isTrue);
      expect(logic.progress, 1);
    }
  });

  test('only the selected number paints', () {
    final logic = PaintLogic(PaintLevel(kPaintPictures.first));
    final level = logic.level;
    final a = level.target.indexOf(0);
    final b = level.target.indexOf(1);
    final bg = level.target.indexOf(-1);
    logic.select(1);
    expect(logic.paint(a), isFalse);
    expect(logic.paint(b), isTrue);
    expect(logic.paint(b), isFalse);
    if (bg >= 0) expect(logic.paint(bg), isFalse);
    expect(logic.progress, greaterThan(0));
    expect(PixelPaintGenerator.stars(), 3);
  });

  testWidgets('level 1 can be painted by dragging, with no errors', (tester) async {
    await pumpGame(tester, const PixelPaintGame());
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final vp = tester.getRect(find.byType(PixelViewport));
    final scale = PixelViewport.scaleFor(vp.size, kGameSize, tester.view.devicePixelRatio);
    final origin = vp.center - Offset(kGameSize.width * scale / 2, kGameSize.height * scale / 2);
    final level = PixelPaintGenerator.generate(LevelConfig.forLevel('pixel_paint', 0));
    final layout = PaintLayout(level);
    for (var k = 0; k < level.colors.length; k++) {
      final swatch = Offset(layout.legendLeft + k * layout.swatch + layout.swatch / 2, PaintLayout.legendTop + 4);
      await tester.tapAt(origin + swatch * scale);
      for (var r = 0; r < level.size; r++) {
        final y = PaintLayout.top + r * layout.cell + layout.cell / 2;
        await tester.dragFrom(
          origin + Offset(layout.left + 1, y) * scale,
          Offset((level.size * layout.cell - 2) * scale, 0),
        );
      }
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
