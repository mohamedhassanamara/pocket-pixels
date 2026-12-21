import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/games/color_clash/color_clash_game.dart';
import 'package:pocket_pixels/games/color_clash/color_clash_logic.dart';
import 'package:pocket_pixels/games/color_clash/color_clash_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

ColorClashLevel _gen(int l) => ColorClashGenerator.generate(LevelConfig.forLevel('color_clash', l));

void main() {
  test('every level has valid trials and difficulty ramps', () {
    final first = _gen(0);
    final last = _gen(29);
    for (var l = 0; l < 30; l++) {
      final level = _gen(l);
      expect(level.colorCount, inInclusiveRange(3, kClashInks.length));
      for (final t in level.trials) {
        expect(t.word, inInclusiveRange(0, level.colorCount - 1));
        expect(t.ink, inInclusiveRange(0, level.colorCount - 1));
      }
      // Max round length stays under 2 minutes.
      final maxSeconds =
          ColorClashLogic.readyTime + level.trials.length * (level.window + ColorClashLogic.feedbackTime);
      expect(maxSeconds, lessThan(120));
      for (var i = 0; i < level.colorCount; i++) {
        final (_, _, w, h) = ClashLayout.button(i, level.colorCount);
        expect(w, greaterThanOrEqualTo(16));
        expect(h, greaterThanOrEqualTo(16));
      }
    }
    expect(last.window, lessThan(first.window));
    expect(last.trials.length, greaterThan(first.trials.length));
    expect(last.incongruentShare, greaterThan(first.incongruentShare));
    expect(last.colorCount, greaterThan(first.colorCount));
  });

  test('ink shapes and colours are unique (shape mode)', () {
    expect(kClashInks.map((i) => i.symbol).toSet().length, kClashInks.length);
    expect(kClashInks.map((i) => i.palette).toSet().length, kClashInks.length);
  });

  test('deterministic per seed', () {
    final a = _gen(12).trials.map((t) => t.word * 10 + t.ink).toList();
    final b = _gen(12).trials.map((t) => t.word * 10 + t.ink).toList();
    expect(a, b);
  });

  test('trial runner: correct, wrong, timeout, finish', () {
    const level = ColorClashLevel(
      colorCount: 3,
      window: 1,
      trials: [ClashTrial(0, 1), ClashTrial(2, 2), ClashTrial(1, 0)],
    );
    final logic = ColorClashLogic(level);
    expect(logic.answer(1), ClashEvent.none); // not started
    expect(logic.update(1), ClashEvent.trialStart);
    logic.update(0.5);
    expect(logic.answer(0), ClashEvent.wrong); // tapped the word, not the ink
    expect(logic.update(0.4), ClashEvent.trialStart);
    logic.update(0.25);
    expect(logic.answer(2), ClashEvent.correct);
    expect(logic.update(0.4), ClashEvent.trialStart);
    expect(logic.update(1.1), ClashEvent.timeout);
    expect(logic.update(0.4), ClashEvent.finished);
    expect(logic.correct, 1);
    expect(logic.wrong, 1);
    expect(logic.missed, 1);
    expect(logic.avgReactionMs, 250);
    expect(logic.accuracy, closeTo(1 / 3, 1e-9));
  });

  test('stars by accuracy and reaction', () {
    expect(ColorClashLogic.stars(1, 800, 0), 3);
    expect(ColorClashLogic.stars(1, 1200, 1), 2);
    expect(ColorClashLogic.stars(0.8, 500, 0), 2);
    expect(ColorClashLogic.stars(0.6, 500, 0), 1);
    expect(ColorClashLogic.stars(0.3, 500, 0), 0);
    expect(ColorClashLogic.stars(0, null, 0), 0);
  });

  testWidgets('level 1 plays to results answering every trial', (tester) async {
    final container = await pumpGame(tester, const ColorClashGame());
    await skipNote(tester);
    final level = _gen(0);
    final box = tester.renderObject<RenderBox>(find.byType(ColorClashView));
    // Ready phase, then each trial: answer and wait out the feedback.
    for (var i = 0; i < 55; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (final t in level.trials) {
      final (x, y, w, h) = ClashLayout.button(t.ink, level.colorCount);
      await tester.tapAt(box.localToGlobal(Offset(x + w / 2, y + h / 2)));
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('RETRY'), findsOneWidget);
    // All correct within the window: at least 2 stars recorded.
    expect(container.read(progressProvider).game('color_clash').level(0).stars, greaterThanOrEqualTo(2));
  });
}
