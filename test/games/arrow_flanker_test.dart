import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_game.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_logic.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_sprites.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

FlankerLevel _gen(int l) => FlankerGenerator.generate(LevelConfig.forLevel('arrow_flanker', l));

void main() {
  test('every level has consistent trials and difficulty ramps', () {
    for (var l = 0; l < 30; l++) {
      final level = _gen(l);
      for (final t in level.trials) {
        expect(t.target, inInclusiveRange(0, level.directions - 1));
        switch (t.type) {
          case FlankerType.congruent:
            expect(t.flanker, t.target);
          case FlankerType.incongruent:
            expect(t.flanker, isNot(t.target));
            expect(t.flanker, inInclusiveRange(0, level.directions - 1));
          case FlankerType.neutral:
            expect(t.flanker, -1);
        }
        // Row of five 24px arrows (150 px wide) stays on the canvas.
        expect(18 + t.offsetX, greaterThanOrEqualTo(0));
        expect(18 + t.offsetX + 144, lessThanOrEqualTo(180));
      }
      expect(level.trials.length * (level.window + FlankerLogic.feedbackTime) + FlankerLogic.readyTime, lessThan(120));
      for (var d = 0; d < level.directions; d++) {
        final (x, y, w, h) = FlankerLayout.button(d, level.directions);
        expect(w >= 16 && h >= 16, isTrue);
        expect(x >= 0 && x + w <= 180 && y + h <= 320, isTrue);
        expect(FlankerLayout.hit(x + w / 2, y + h / 2, level.directions), d);
      }
    }
    final first = _gen(0);
    final last = _gen(29);
    expect(first.directions, 2);
    expect(last.directions, 4);
    expect(last.window, lessThan(first.window));
    expect(last.share(FlankerType.incongruent), greaterThan(first.share(FlankerType.incongruent)));
  });

  test('arrow sprites point four distinct ways', () {
    final keys = FlankerSprites.arrows.map((s) => s.join()).toSet();
    expect(keys.length, 4);
    for (final s in FlankerSprites.all) {
      expect(s.length, 12);
      expect(s.every((r) => r.length == 12), isTrue);
    }
    // Up arrow tip is near the top row.
    expect(FlankerSprites.up[1].contains('4'), isTrue);
    expect(FlankerSprites.up[11].contains('4'), isTrue);
    expect(FlankerSprites.down[10].contains('4'), isTrue);
  });

  test('deterministic per seed', () {
    String key(FlankerLevel l) => l.trials.map((t) => '${t.target}${t.flanker}${t.offsetX}').join();
    expect(key(_gen(20)), key(_gen(20)));
  });

  test('runner tracks accuracy, reaction and flanker cost', () {
    const level = FlankerLevel(
      directions: 2,
      window: 1,
      trials: [
        FlankerTrial(target: 0, flanker: 0, type: FlankerType.congruent),
        FlankerTrial(target: 1, flanker: 0, type: FlankerType.incongruent),
        FlankerTrial(target: 1, flanker: 0, type: FlankerType.incongruent),
        FlankerTrial(target: 0, flanker: -1, type: FlankerType.neutral),
      ],
    );
    final logic = FlankerLogic(level);
    expect(logic.update(0.8), FlankerEvent.trialStart);
    logic.update(0.4);
    expect(logic.answer(0), FlankerEvent.correct);
    expect(logic.update(0.3), FlankerEvent.trialStart);
    logic.update(0.6);
    expect(logic.answer(1), FlankerEvent.correct);
    expect(logic.update(0.3), FlankerEvent.trialStart);
    expect(logic.answer(0), FlankerEvent.wrong);
    expect(logic.update(0.3), FlankerEvent.trialStart);
    expect(logic.update(1), FlankerEvent.timeout);
    expect(logic.update(0.3), FlankerEvent.finished);
    expect(logic.correct, 2);
    expect(logic.wrong, 1);
    expect(logic.missed, 1);
    expect(logic.avgReactionMs, 500);
    expect(logic.flankerCostMs, 200);
    expect(logic.accuracy, 0.5);
  });

  test('stars', () {
    expect(FlankerLogic.stars(1, 600, 1), 3);
    expect(FlankerLogic.stars(1, 900, 1), 2);
    expect(FlankerLogic.stars(0.8, 400, 0), 2);
    expect(FlankerLogic.stars(0.55, 400, 0), 1);
    expect(FlankerLogic.stars(0.2, 400, 0), 0);
  });

  testWidgets('level 1 played perfectly earns 3 stars', (tester) async {
    final container = await pumpGame(tester, const ArrowFlankerGame());
    await skipNote(tester);
    final level = _gen(0);
    final box = tester.renderObject<RenderBox>(find.byType(ArrowFlankerView));
    Future<void> frames(int n) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    await frames(55);
    for (final t in level.trials) {
      final (x, y, w, h) = FlankerLayout.button(t.target, level.directions);
      await tester.tapAt(box.localToGlobal(Offset(x + w / 2, y + h / 2)));
      await frames(25);
    }
    await frames(60);
    expect(tester.takeException(), isNull);
    expect(find.text('RETRY'), findsOneWidget);
    expect(container.read(progressProvider).game('arrow_flanker').level(0).stars, 3);
  });
}
