import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_game.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_logic.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_view.dart';

import '../helpers/game_harness.dart';

TrailLevel levelOf(int i) => TrailRecallGenerator.generate(LevelConfig.forLevel('trail_recall', i));

TrailRecall play(TrailLevel level, {int mistakes = 0}) {
  final g = TrailRecall(level);
  var left = mistakes;
  for (var i = 0; i < 20000 && g.phase != TrailPhase.done; i++) {
    g.update(1 / 60);
    if (g.phase != TrailPhase.trace) continue;
    if (left > 0) {
      left--;
      g.touch((g.trail[g.found] + 1) % (level.size * level.size));
    } else {
      g.touch(g.trail[g.found]);
    }
  }
  return g;
}

void main() {
  test('trails are connected walks that cross only from level 13', () {
    for (var i = 0; i < 30; i++) {
      final l = levelOf(i);
      expect(l.trails, hasLength(3));
      for (final t in l.trails) {
        for (var k = 1; k < t.length; k++) {
          final dx = (t[k] % l.size - t[k - 1] % l.size).abs();
          final dy = (t[k] ~/ l.size - t[k - 1] ~/ l.size).abs();
          expect(dx + dy, 1, reason: 'level ${i + 1}');
        }
        final twice = t.length - t.toSet().length;
        expect(
          twice,
          i < 12
              ? 0
              : i < 23
              ? 1
              : 2,
          reason: 'level ${i + 1}',
        );
        for (final c in t.toSet()) {
          expect(t.where((x) => x == c).length, lessThan(3));
        }
      }
    }
    expect(levelOf(0).trails.first, hasLength(4));
    expect(levelOf(29).trails.last.length, inInclusiveRange(14, 16));
  });

  test('stars follow mistakes and found steps stay found', () {
    expect(play(levelOf(5)).stars, 3);
    expect(play(levelOf(5), mistakes: 2).stars, 2);
    expect(play(levelOf(25), mistakes: 5).stars, 1);
    final g = TrailRecall(levelOf(0));
    while (g.phase != TrailPhase.trace) {
      g.update(1 / 60);
    }
    g
      ..touch(g.trail[0])
      ..touch(g.trail[1]);
    expect(g.touch(g.trail[1]), TrailEvent.none, reason: 'resting on a tile is fine');
    expect(g.touch(g.trail[3]), TrailEvent.wrong);
    expect(g.found, 2);
    expect(g.phase, TrailPhase.show);
  });

  for (final level in [0, 29]) {
    testWidgets('level ${level + 1} can be traced on screen', (tester) async {
      await pumpGame(tester, const TrailRecallGame(), level: level);
      await tester.pump(const Duration(milliseconds: 33));
      final view = tester.state<TrailRecallViewState>(find.byType(TrailRecallView));
      final box = tester.getRect(find.byType(TrailRecallView));
      for (var i = 0; i < 2500 && find.text('LEVEL CLEAR!').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 33));
        if (!view.mounted || view.game.phase != TrailPhase.trace) continue;
        final points = [for (final c in view.game.trail) box.topLeft + view.centerOf(c) * (box.width / 180)];
        final finger = await tester.startGesture(points.first);
        for (final p in points.skip(1)) {
          await finger.moveTo(p);
        }
        await finger.up();
      }
      expect(find.text('LEVEL CLEAR!'), findsOneWidget);
      expect(view.game.mistakes, 0);
      expect(tester.takeException(), isNull);
    });
  }
}
