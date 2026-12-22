import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/color_clash/color_clash_game.dart';
import 'package:pocket_pixels/games/color_clash/color_clash_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import 'depth_check.dart';

void main() {
  checkDepth<ColorClashLevel>(
    const ColorClashGame(),
    build: ColorClashGenerator.generate,
    print: (l) => [l.window, for (final t in l.trials) (t.word, t.ink, t.askWord)],
    valid: (c, l) {
      for (final (i, t) in l.trials.indexed) {
        expect(t.word < l.colorCount && t.ink < l.colorCount, isTrue);
        if (i > 0) expect(t.ink, isNot(l.trials[i - 1].ink));
      }
      expect(l.window, greaterThanOrEqualTo(0.9));
      if (c.has(LevelModifier.reverse)) expect(l.trials.every((t) => t.askWord), isTrue);
    },
    rising: {'conflict': (l) => l.incongruentShare, 'colours': (l) => l.colorCount},
    falling: {'window': (l) => l.window},
  );

  test('a word trial wants the word', () {
    final logic = ColorClashLogic(
      const ColorClashLevel(colorCount: 3, window: 2, trials: [ClashTrial(1, 2, askWord: true), ClashTrial(1, 2)]),
    )..update(1);
    expect(logic.answer(1), ClashEvent.correct);
    logic
      ..update(1)
      ..update(0.1);
    expect(logic.answer(1), ClashEvent.wrong);
  });
}
