import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_game.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_logic.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_view.dart';

import '../helpers/game_harness.dart';

SignalLevel levelOf(int i) => SignalWatchGenerator.generate(LevelConfig.forLevel('signal_watch', i));

/// Plays a watch with a reaction time and a chance to notice each target.
SignalWatch play(SignalLevel level, {double reaction = 0.45, double notice = 1, double slip = 0}) {
  final w = SignalWatch(level);
  final rng = SeededRng(3);
  double? tapAt;
  for (var i = 0; i < 60 * 120; i++) {
    final e = w.update(1 / 60);
    if (e == SignalEvent.finished) break;
    if (e == SignalEvent.blip) {
      final target = level.blips[w.index].isTarget;
      tapAt = rng.chance(target ? notice : slip) ? w.time + reaction : null;
    }
    if (tapAt != null && w.time >= tapAt) {
      w.tap();
      tapAt = null;
    }
  }
  return w;
}

void main() {
  test('rounds get longer and targets rarer', () {
    double share(int i) => levelOf(i).targets / levelOf(i).blips.length;
    expect(levelOf(0).length, inInclusiveRange(25, 35));
    expect(levelOf(29).length, inInclusiveRange(78, 90));
    expect(share(0), greaterThan(0.28));
    expect(share(29), lessThan(0.12));
    for (var i = 0; i < 30; i++) {
      final l = levelOf(i);
      expect(l.targets, greaterThanOrEqualTo(4));
      for (var k = 1; k < l.blips.length; k++) {
        expect(l.blips[k].at - l.blips[k - 1].at, greaterThan(l.window), reason: 'one blip at a time');
      }
      expect(l.blips.last.at + l.window, lessThan(l.length));
    }
  });

  test('a perfect watcher earns three stars everywhere, a sleeping one none', () {
    for (var i = 0; i < 30; i++) {
      final w = play(levelOf(i));
      expect(w.hits, levelOf(i).targets);
      expect((w.falseAlarms, w.misses, w.stars), (0, 0, 3));
      expect(play(levelOf(i), notice: 0).stars, 0);
    }
  });

  test('tapping everything does not pay', () {
    expect(play(levelOf(10), slip: 1).stars, 0);
  });

  test('a double tap on a hit is forgiven', () {
    final w = SignalWatch(levelOf(0));
    while (!(w.current?.isTarget ?? false)) {
      w.update(1 / 60);
    }
    expect(w.tap(), SignalEvent.hit);
    expect(w.tap(), SignalEvent.none);
    expect(w.falseAlarms, 0);
  });

  testWidgets('level 1 can be played to the end', (tester) async {
    await pumpGame(tester, const SignalWatchGame());
    await tester.pump(const Duration(milliseconds: 33));
    final view = tester.state<SignalWatchViewState>(find.byType(SignalWatchView));
    for (var i = 0; i < 1300 && find.text('LEVEL CLEAR!').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 33));
      if (view.mounted && (view.watch.current?.isTarget ?? false)) {
        await tester.tapAt(tester.getCenter(find.byType(SignalWatchView)));
      }
    }
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
