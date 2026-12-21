import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_game.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_logic.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_sprites.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_view.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

GoNoGoLevel _gen(int l) => GoNoGoGenerator.generate(LevelConfig.forLevel('go_no_go', l));

/// Opaque-pixel mask of a sprite, ignoring colour.
String _silhouette(List<String> s) => s.map((r) => r.replaceAll(RegExp('[0-9a-f]'), 'x')).join();

void main() {
  test('every level is valid and difficulty ramps', () {
    for (var l = 0; l < 30; l++) {
      final level = _gen(l);
      expect(level.stimuli.first.isGo, isTrue);
      expect(level.goCount, greaterThan(level.stimuli.length ~/ 2));
      expect(level.goCount, lessThan(level.stimuli.length));
      for (final s in level.stimuli) {
        expect(s.slot, inInclusiveRange(0, GoNoGoLayout.slots - 1));
      }
      expect(level.stimuli.length * (level.window + level.gap) + GoNoGoLogic.readyTime, lessThan(120));
      if (l < 10) expect(level.lookAlikeCount, 0);
    }
    expect(_gen(29).lookAlikeCount, greaterThan(0));
    expect(_gen(29).window, lessThan(_gen(0).window));
    expect(_gen(29).stimuli.length, greaterThan(_gen(0).stimuli.length));
  });

  test('look-alikes differ from the good sprite by shape, not only colour', () {
    expect(_silhouette(GoNoGoSprites.lookAlike), isNot(_silhouette(GoNoGoSprites.good)));
    expect(_silhouette(GoNoGoSprites.urchin), isNot(_silhouette(GoNoGoSprites.good)));
    for (final s in GoNoGoSprites.all) {
      expect(s.every((r) => r.length == 12), isTrue);
    }
  });

  test('slots fit the canvas with big enough hit boxes', () {
    for (var s = 0; s < GoNoGoLayout.slots; s++) {
      final (x, y) = GoNoGoLayout.center(s);
      expect(x - GoNoGoLayout.hitSize / 2, greaterThanOrEqualTo(0));
      expect(x + GoNoGoLayout.hitSize / 2, lessThanOrEqualTo(180));
      expect(y + GoNoGoLayout.hitSize / 2, lessThanOrEqualTo(320));
      expect(y - GoNoGoLayout.hitSize / 2, greaterThanOrEqualTo(42), reason: 'below the legend');
    }
  });

  test('deterministic per seed', () {
    final a = _gen(18).stimuli.map((s) => '${s.kind.index}${s.slot}').join();
    final b = _gen(18).stimuli.map((s) => '${s.kind.index}${s.slot}').join();
    expect(a, b);
  });

  test('runner: hit, false alarm, miss, reject', () {
    const level = GoNoGoLevel(
      window: 1,
      gap: 0.2,
      stimuli: [
        Stimulus(StimKind.good, 0),
        Stimulus(StimKind.bad, 1),
        Stimulus(StimKind.good, 2),
        Stimulus(StimKind.lookAlike, 3),
      ],
    );
    final logic = GoNoGoLogic(level);
    expect(logic.tap(), GoEvent.none);
    expect(logic.update(0.8), GoEvent.show);
    logic.update(0.3);
    expect(logic.tap(), GoEvent.hit);
    expect(logic.update(0.2), GoEvent.show);
    expect(logic.tap(), GoEvent.falseAlarm);
    expect(logic.update(0.2), GoEvent.show);
    expect(logic.update(1), GoEvent.miss);
    expect(logic.update(0.2), GoEvent.show);
    expect(logic.update(1), GoEvent.reject);
    expect(logic.update(0.2), GoEvent.finished);
    expect(logic.hits, 1);
    expect(logic.falseAlarms, 1);
    expect(logic.misses, 1);
    expect(logic.rejections, 1);
    expect(logic.accuracy, 0.5);
    expect(logic.avgReactionMs, 300);
  });

  test('stars by accuracy', () {
    expect(GoNoGoLogic.stars(1), 3);
    expect(GoNoGoLogic.stars(0.9), 2);
    expect(GoNoGoLogic.stars(0.7), 1);
    expect(GoNoGoLogic.stars(0.4), 0);
  });

  testWidgets('level 1 played perfectly earns 3 stars', (tester) async {
    final container = await pumpGame(tester, const GoNoGoGame());
    await skipNote(tester);
    final level = _gen(0);
    final box = tester.renderObject<RenderBox>(find.byType(GoNoGoView));
    Future<void> frames(int n) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    await frames(52); // ready (0.8 s) -> first stimulus up
    for (final s in level.stimuli) {
      if (s.isGo) {
        final (x, y) = GoNoGoLayout.center(s.slot);
        await tester.tapAt(box.localToGlobal(Offset(x, y)));
        await frames(1);
      } else {
        await frames((level.window / 0.016).ceil() + 1);
      }
      await frames((level.gap / 0.016).ceil() + 1);
    }
    await frames(60);
    expect(tester.takeException(), isNull);
    expect(find.text('RETRY'), findsOneWidget);
    expect(container.read(progressProvider).game('go_no_go').level(0).stars, 3);
  });
}
