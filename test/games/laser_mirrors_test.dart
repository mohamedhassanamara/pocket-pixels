import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_game.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_logic.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_view.dart';

import '../helpers/game_harness.dart';

LaserLevel levelOf(int i) => LaserGenerator.generate(LevelConfig.forLevel('laser_mirrors', i));

/// Taps every piece into the stored solution, emptying sockets first.
LaserMirrors solve(LaserLevel l) {
  final g = LaserMirrors(l);
  for (var i = 0; i < l.kinds.length; i++) {
    if (l.kinds[i] == LaserKind.crystal || l.kinds[i] == LaserKind.block || l.kinds[i] == LaserKind.empty) continue;
    for (var n = 0; n < 3 && g.lean[i] != l.solution[i] && !g.solved; n++) {
      g.tap(i);
    }
  }
  return g;
}

void main() {
  test('every level starts unsolved and its solution lights every crystal', () {
    for (var i = 0; i < 30; i++) {
      final l = levelOf(i);
      final g = LaserMirrors(l);
      expect(g.solved, isFalse, reason: 'level ${i + 1}');
      expect(LaserRules.solves(l.cols, l.rows, l.source, l.kinds, l.solution), isTrue, reason: 'level ${i + 1}');
      expect(l.solution.indexed.where((e) => l.kinds[e.$1] == LaserKind.socket && e.$2 >= 0).length, l.tray);
      expect(solve(l).solved, isTrue, reason: 'level ${i + 1}');
      expect(l.best, greaterThan(0));
      expect(levelOf(i).start, l.start);
    }
  });

  test('levels grow and bring in splitters and sockets', () {
    int count(int i, LaserKind k) => levelOf(i).kinds.where((x) => x == k).length;
    expect(count(7, LaserKind.splitter), 0);
    expect(count(8, LaserKind.splitter), 1);
    expect(count(29, LaserKind.splitter), 2);
    expect(count(11, LaserKind.socket), 0);
    expect(count(12, LaserKind.socket), 2);
    expect(levelOf(0).crystals, 1);
    expect(levelOf(29).crystals, 5);
    double best(int from) => [for (var i = from; i < from + 10; i++) levelOf(i).best].fold(0, (a, b) => a + b) / 10;
    expect(best(10), greaterThan(best(0)));
    expect(best(20), greaterThan(best(10)));
  });

  test('mirrors turn, splitters do both, blocks stop', () {
    expect([for (var d = 0; d < 4; d++) LaserRules.turn(d, 0)], [1, 0, 3, 2]);
    expect([for (var d = 0; d < 4; d++) LaserRules.turn(d, 1)], [3, 2, 1, 0]);
    // A 3x3 field: splitter in the middle, beam from the left.
    final kinds = List.filled(9, LaserKind.empty)..[4] = LaserKind.splitter;
    Set<int> lit() => {for (final s in LaserRules.trace(3, 3, 1, kinds, List.filled(9, 0))) s.cell};
    expect(lit(), {3, 4, 5, 1});
    kinds[4] = LaserKind.block;
    expect(lit(), {3, 4});
  });

  test('loose mirrors are limited', () {
    final g = LaserMirrors(levelOf(12));
    final sockets = [
      for (var i = 0; i < g.level.kinds.length; i++)
        if (g.level.kinds[i] == LaserKind.socket) i,
    ];
    expect(g.loose, 1);
    expect(g.tap(sockets[0]), isTrue);
    expect(g.loose, 0);
    if (!g.solved) expect(g.tap(sockets[1]), isFalse);
  });

  for (final level in [0, 29]) {
    testWidgets('level ${level + 1} can be solved on screen', (tester) async {
      await pumpGame(tester, const LaserMirrorsGame(), level: level);
      await tester.pump(const Duration(milliseconds: 33));
      final view = tester.state<LaserMirrorsViewState>(find.byType(LaserMirrorsView));
      final box = tester.getRect(find.byType(LaserMirrorsView));
      final l = view.game.level;
      for (var i = 0; i < l.kinds.length; i++) {
        if (![LaserKind.mirror, LaserKind.splitter, LaserKind.socket].contains(l.kinds[i])) continue;
        for (var n = 0; n < 3 && view.game.lean[i] != l.solution[i] && !view.game.solved; n++) {
          await tester.tapAt(box.topLeft + view.centerOf(i) * (box.width / 180));
          await tester.pump(const Duration(milliseconds: 33));
        }
      }
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 33));
      }
      expect(find.text('LEVEL CLEAR!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
