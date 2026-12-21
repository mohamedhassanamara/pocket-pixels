import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/number_hunt/number_hunt_game.dart';
import 'package:pocket_pixels/games/number_hunt/number_hunt_logic.dart';
import 'package:pocket_pixels/games/number_hunt/number_hunt_view.dart';

import '../helpers/game_harness.dart';

void main() {
  test('every level is a permutation of 1..N on a growing grid', () {
    var lastSize = 0;
    for (var l = 0; l < 30; l++) {
      final level = NumberHuntGenerator.generate(LevelConfig.forLevel('number_hunt', l));
      expect(level.numbers.length, level.size * level.size);
      expect(level.numbers.toSet(), {for (var i = 1; i <= level.count; i++) i});
      expect(level.size, greaterThanOrEqualTo(lastSize));
      lastSize = level.size;
      for (var i = 0; i < level.count; i++) {
        if (level.textColors[i] >= 0) expect(level.textColors[i], isNot(level.tileColors[i]));
      }
      final layout = NumberHuntLayout(level.size);
      expect(layout.cell, greaterThanOrEqualTo(16), reason: 'touch target');
      expect(layout.top + layout.size * layout.cell, lessThanOrEqualTo(320));
    }
    expect(NumberHuntGenerator.sizeFor(0), 3);
    expect(NumberHuntGenerator.sizeFor(29), 6);
    expect(NumberHuntGenerator.generate(LevelConfig.forLevel('number_hunt', 0)).hasDistractors, isFalse);
    expect(NumberHuntGenerator.generate(LevelConfig.forLevel('number_hunt', 29)).hasDistractors, isTrue);
  });

  test('generation is deterministic per seed', () {
    final a = NumberHuntGenerator.generate(LevelConfig.forLevel('number_hunt', 21));
    final b = NumberHuntGenerator.generate(LevelConfig.forLevel('number_hunt', 21));
    expect(a.numbers, b.numbers);
    expect(a.tileColors, b.tileColors);
  });

  test('tap rules', () {
    const level = NumberHuntLevel(
      size: 2,
      numbers: [3, 1, 4, 2],
      tileColors: [-1, -1, -1, -1],
      textColors: [-1, -1, -1, -1],
    );
    final logic = NumberHuntLogic(level);
    expect(logic.tap(0), HuntTap.wrong);
    expect(logic.tap(1), HuntTap.correct);
    expect(logic.tap(1), HuntTap.ignored);
    expect(logic.tap(9), HuntTap.ignored);
    expect(logic.tap(3), HuntTap.correct);
    expect(logic.tap(0), HuntTap.correct);
    expect(logic.tap(2), HuntTap.done);
    expect(logic.done, isTrue);
    expect(logic.mistakes, 1);
    expect(logic.progress, 1);
  });

  test('stars scale with grid size and penalties', () {
    expect(NumberHuntLogic.stars(const Duration(seconds: 10), 0, 9), 3);
    expect(NumberHuntLogic.stars(const Duration(seconds: 10), 3, 9), 2);
    expect(NumberHuntLogic.stars(const Duration(seconds: 40), 0, 9), 1);
    expect(NumberHuntLogic.stars(const Duration(seconds: 40), 0, 36), 3);
    expect(NumberHuntLogic.stars(const Duration(seconds: 70), 0, 36), 2);
    expect(
      NumberHuntLogic.score(const Duration(seconds: 5), 0, 9),
      greaterThan(NumberHuntLogic.score(const Duration(seconds: 5), 4, 9)),
    );
  });

  testWidgets('level 1 plays to completion without errors', (tester) async {
    await pumpGame(tester, const NumberHuntGame());
    await skipNote(tester);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final level = NumberHuntGenerator.generate(LevelConfig.forLevel('number_hunt', 0));
    final layout = NumberHuntLayout(level.size);
    final box = tester.renderObject<RenderBox>(find.byType(NumberHuntView));
    // One wrong tap first.
    final wrong = level.numbers.indexOf(2);
    final (wx, wy) = layout.center(wrong);
    await tester.tapAt(box.localToGlobal(Offset(wx, wy)));
    await tester.pump(const Duration(milliseconds: 16));
    for (var n = 1; n <= level.count; n++) {
      final (x, y) = layout.center(level.numbers.indexOf(n));
      await tester.tapAt(box.localToGlobal(Offset(x, y)));
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('RETRY'), findsOneWidget, reason: 'results should be shown');
  });
}
