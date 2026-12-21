import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_game.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_logic.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_painter.dart';

import '../helpers/game_harness.dart';

SandLevel _level(int i) => SandGardenGenerator.generate(LevelConfig.forLevel('sand_garden', i));

void main() {
  test('every pattern is connected, inside the canvas and traceable', () {
    var lastThreshold = 0.0;
    for (var l = 0; l < 30; l++) {
      final level = _level(l);
      expect(level.strokes, isNotEmpty, reason: 'level $l');
      expect(level.threshold, greaterThanOrEqualTo(lastThreshold));
      lastThreshold = level.threshold;
      for (final s in level.strokes) {
        expect(s.length, greaterThan(5));
        for (var i = 0; i < s.length; i++) {
          final (x, y) = s[i];
          expect(x, inInclusiveRange(1, kSandCols - 2), reason: 'level $l x');
          expect(y, inInclusiveRange(1, kSandRows - 2), reason: 'level $l y');
          if (i > 0) {
            final (px, py) = s[i - 1];
            expect((x - px).abs() <= 1 && (y - py).abs() <= 1, isTrue, reason: 'level $l stroke gap');
          }
        }
      }
      for (final (x, y) in level.stones) {
        expect(x, inInclusiveRange(1, kSandCols - 2));
        expect(y, inInclusiveRange(1, kSandRows - 2));
      }
      // Tracing every stroke reaches full coverage.
      final logic = SandLogic(level);
      for (final s in level.strokes) {
        for (var i = 1; i < s.length; i++) {
          logic.rake(s[i - 1].$1 + 0.5, s[i - 1].$2 + 0.5, s[i].$1 + 0.5, s[i].$2 + 0.5);
        }
      }
      expect(logic.coverage, 1, reason: 'level $l');
      expect(logic.canFinish, isTrue);
    }
    expect(_level(0).threshold, closeTo(0.7, 1e-9));
    expect(_level(29).threshold, closeTo(0.85, 1e-9));
  });

  test('deterministic per seed', () {
    expect(_level(12).strokes, _level(12).strokes);
    expect(_level(12).stones, _level(12).stones);
  });

  test('coverage is forgiving within one cell and stray raking is harmless', () {
    final logic = SandLogic(_level(0));
    expect(logic.canFinish, isFalse);
    final s = logic.level.strokes.first;
    // Rake one row below the line: still covers it.
    logic.rake(s.first.$1 + 0.5, s.first.$2 + 1.5, s.last.$1 + 0.5, s.last.$2 + 1.5);
    expect(logic.coveredCount, greaterThan(s.length * 0.9));
    final before = logic.coveredCount;
    logic.rake(0.5, 0.5, 0.5, 0.5);
    expect(logic.coveredCount, before);
  });

  test('stones toggle and are capped', () {
    final logic = SandLogic(_level(0));
    expect(logic.toggleStone(10, 10), isTrue);
    expect(logic.toggleStone(11, 10), isFalse); // removes the nearby one
    expect(logic.placedStones, 0);
    for (var i = 0; i < 10; i++) {
      logic.toggleStone(5 + i * 3, 30);
    }
    expect(logic.placedStones, SandGardenGenerator.maxStones);
  });

  test('sandbox has no pattern and can always finish', () {
    final level = SandGardenGenerator.generate(LevelConfig.endless(seed: 3));
    expect(level.endless, isTrue);
    expect(SandLogic(level).canFinish, isTrue);
    expect(SandGardenGenerator.stars(), 3);
  });

  testWidgets('tracing level 1 shows DONE and clears', (tester) async {
    await pumpGame(tester, const SandGardenGame());
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final vp = tester.getRect(find.byType(PixelViewport));
    final scale = PixelViewport.scaleFor(vp.size, kGameSize, tester.view.devicePixelRatio);
    final origin = vp.center - Offset(kGameSize.width * scale / 2, kGameSize.height * scale / 2);
    Offset g((int, int) c) =>
        origin +
        Offset(SandLayout.left + (c.$1 + 0.5) * SandLayout.cell, SandLayout.top + (c.$2 + 0.5) * SandLayout.cell) *
            scale;
    expect(find.text('DONE'), findsNothing);
    for (final s in _level(0).strokes) {
      final gesture = await tester.startGesture(g(s.first));
      for (var i = 1; i < s.length; i++) {
        await gesture.moveTo(g(s[i]));
      }
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('DONE'), findsOneWidget);
    await tester.tap(find.text('DONE'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sandbox ends with DONE', (tester) async {
    await pumpGame(tester, const SandGardenGame(), level: LevelConfig.endlessIndex);
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.dragFrom(tester.getCenter(find.byType(PixelViewport)), const Offset(60, 40));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tap(find.text('DONE'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('RUN OVER'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
