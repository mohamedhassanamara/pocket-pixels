import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_game.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_logic.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_sprites.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_view.dart';

import '../helpers/game_harness.dart';

OddLevel _level(int i, {bool shapeMode = false}) =>
    OddOneOutGenerator.generate(LevelConfig.forLevel('odd_one_out', i), shapeMode: shapeMode);

double _distance(Palette p, String a, String b) {
  final x = p[int.parse(a, radix: 16)];
  final y = p[int.parse(b, radix: 16)];
  return 255 * math.sqrt(math.pow(x.r - y.r, 2) + math.pow(x.g - y.g, 2) + math.pow(x.b - y.b, 2));
}

void main() {
  test('pictures are 8x8 and change visibly when turned or flipped', () {
    for (final (i, s) in OddSprites.all.indexed) {
      expect(s.length, 8, reason: 'picture $i');
      expect(s.every((r) => r.length == 8), isTrue, reason: 'picture $i');
      var turned = s;
      for (var t = 0; t < 3; t++) {
        turned = OddGrid.rotate(turned);
        expect(OddGrid.shapeDiff(s, turned), greaterThanOrEqualTo(OddOneOutGenerator.minTurnDiff), reason: 'turn $i');
      }
      expect(OddGrid.rotate(turned), s);
      expect(
        OddGrid.shapeDiff(s, OddGrid.mirror(s)),
        greaterThanOrEqualTo(OddOneOutGenerator.minTurnDiff),
        reason: 'flip $i',
      );
    }
  });

  test('every shade swap is visible in every palette', () {
    for (final p in [...Palette.all.values, Palette.highContrast]) {
      for (final map in [OddOneOutGenerator.nearShade, OddOneOutGenerator.farShade]) {
        for (final e in map.entries) {
          expect(_distance(p, e.key, e.value), greaterThan(55), reason: '${p.name} ${e.key}>${e.value}');
        }
      }
    }
  });

  for (final shapeMode in [false, true]) {
    test('all 30 levels have exactly one visibly odd cell per board (shape mode $shapeMode)', () {
      for (var l = 0; l < 30; l++) {
        final level = _level(l, shapeMode: shapeMode);
        expect(level.boards.length, inInclusiveRange(4, 6));
        for (final b in level.boards) {
          final reason = 'level $l ${b.kind}';
          expect((b.size - OddOneOutGenerator.sizeFor(l)).abs(), lessThanOrEqualTo(1));
          final odd = [
            for (var i = 0; i < b.cells; i++)
              if (OddGrid.diff(b.spriteAt(i), b.base) > 0) i,
          ];
          expect(odd, [b.oddIndex], reason: reason);
          final shape = OddGrid.shapeDiff(b.base, b.odd);
          switch (b.kind) {
            case OddKind.pixels:
              expect(shape, inInclusiveRange(1, 5), reason: reason);
            case OddKind.shade:
              expect(shapeMode, isFalse, reason: reason);
              expect(shape, 0, reason: reason);
              expect(OddGrid.diff(b.base, b.odd), greaterThanOrEqualTo(3), reason: reason);
            case OddKind.rotation || OddKind.mirror:
              expect(shape, greaterThanOrEqualTo(OddOneOutGenerator.minTurnDiff), reason: reason);
          }
          if (shapeMode) expect(shape, greaterThan(0), reason: reason);
        }
      }
    });
  }

  test('difficulty rises and hints keep levels under 5 minutes', () {
    for (var l = 1; l < 30; l++) {
      expect(OddOneOutGenerator.sizeFor(l), greaterThanOrEqualTo(OddOneOutGenerator.sizeFor(l - 1)));
      expect(OddOneOutGenerator.subtletyFor(l), greaterThanOrEqualTo(OddOneOutGenerator.subtletyFor(l - 1)));
      expect(_level(l).boards.length * (OddOneOutLogic.hintAfter + 5), lessThan(300));
    }
    expect(OddOneOutGenerator.sizeFor(0), 3);
    expect(OddOneOutGenerator.sizeFor(29), 8);
  });

  test('generation is deterministic per seed', () {
    final a = _level(12);
    final b = _level(12);
    expect([for (final x in a.boards) x.oddIndex], [for (final x in b.boards) x.oddIndex]);
    expect([for (final x in a.boards) x.odd], [for (final x in b.boards) x.odd]);
  });

  test('rules: wrong taps count, a find locks the board', () {
    final logic = OddOneOutLogic(_level(0));
    expect(logic.tap(-1), OddTap.ignored);
    expect(logic.tap((logic.board.oddIndex + 1) % 9), OddTap.wrong);
    expect(logic.wrong, 1);
    while (!logic.isLast) {
      expect(logic.tap(logic.board.oddIndex), OddTap.found);
      expect(logic.tap(0), OddTap.ignored);
      logic.nextBoard();
    }
    expect(logic.tap(logic.board.oddIndex), OddTap.done);
    expect(logic.done, isTrue);
    expect(logic.progress, 1);
  });

  test('stars from time and wrong taps', () {
    final level = _level(0);
    final par = OddOneOutLogic.par(level);
    expect(OddOneOutLogic.stars(level, Duration(seconds: par), 0), 3);
    expect(OddOneOutLogic.stars(level, Duration(seconds: par), 1), 2);
    expect(OddOneOutLogic.stars(level, Duration(seconds: par * 2 + 1), 0), 1);
  });

  test('touch cells are at least 22 px and hit-testing matches the layout', () {
    for (var n = 3; n <= 8; n++) {
      final layout = OddLayout(n);
      expect(layout.cell, greaterThanOrEqualTo(22));
      expect(layout.top + n * layout.cell, lessThanOrEqualTo(320));
      for (var i = 0; i < n * n; i++) {
        expect(layout.hit(layout.origin(i) + const Offset(3, 3)), i);
      }
    }
  });

  testWidgets('a level can be played to the end on screen', (tester) async {
    await pumpGame(tester, const OddOneOutGame(), shapeMode: true);
    await skipNote(tester);
    final level = _level(0, shapeMode: true);
    final area = tester.getRect(find.byType(PixelViewport));
    final view = tester.getRect(find.byType(OddOneOutView));
    expect(area.contains(view.center), isTrue);
    for (var b = 0; b < level.boards.length; b++) {
      expect(find.text('BOARD ${b + 1}/${level.boards.length}'), findsOneWidget);
      final p = OddLayout(3).origin(level.boards[b].oddIndex) + const Offset(20, 20);
      await tester.tapAt(view.topLeft + p * (view.width / 180));
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    expect(find.text('TAP THE ODD ONE'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
