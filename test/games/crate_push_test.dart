import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_game.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_levels.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import '../helpers/game_harness.dart';

void main() {
  test('there are 30 well-formed levels within 10x10', () {
    expect(crateLevels.length, 30);
    for (final (i, d) in crateLevels.indexed) {
      final l = CrateLevel.fromData(d);
      expect(l.width, lessThanOrEqualTo(10), reason: 'level ${i + 1}');
      expect(l.height, lessThanOrEqualTo(10), reason: 'level ${i + 1}');
      expect(l.player, greaterThanOrEqualTo(0), reason: 'level ${i + 1}');
      expect(l.crates.length, l.goals.length, reason: 'level ${i + 1}');
      expect(l.crates, isNotEmpty);
      expect(l.enclosed, isTrue, reason: 'level ${i + 1} must be walled in');
      expect(l.crates.every(l.goals.contains), isFalse, reason: 'level ${i + 1} starts solved');
    }
  });

  test('every level is solvable with the recorded optimal pushes and moves', () {
    final sw = Stopwatch()..start();
    var lastCrates = 0;
    for (final (i, d) in crateLevels.indexed) {
      final l = CrateLevel.fromData(d);
      expect(CrateSolver.minPushes(l), d.pushes, reason: 'level ${i + 1} pushes');
      expect(CrateSolver.minMoves(l), d.moves, reason: 'level ${i + 1} moves');
      expect(l.crates.length, greaterThanOrEqualTo(lastCrates), reason: 'crate count never drops');
      lastCrates = l.crates.length;
    }
    expect(CrateLevel.fromData(crateLevels.first).crates.length, 1);
    expect(CrateLevel.fromData(crateLevels.last).crates.length, 4);
    expect(sw.elapsed, lessThan(const Duration(seconds: 30)));
  });

  test('solver detects an unsolvable map', () {
    final l = CrateLevel.parse(['######', '#@  .#', '#o   #', '######']);
    expect(CrateSolver.minPushes(l), isNull);
    expect(CrateSolver.minMoves(l), isNull);
  });

  test('walking, pushing, blocking, undo, restart', () {
    final logic = CratePushLogic(CrateLevel.parse(['#######', '#@ o .#', '#######']));
    expect(logic.step(3), StepOutcome.blocked);
    expect(logic.step(1), StepOutcome.walk);
    expect(logic.step(1), StepOutcome.push);
    expect(logic.pushes, 1);
    expect(logic.undo(), isTrue);
    expect(logic.pushes, 0);
    expect(logic.moves, 1);
    expect(logic.step(1), StepOutcome.push);
    expect(logic.step(1), StepOutcome.solved);
    expect(logic.solved, isTrue);
    expect(logic.step(1), StepOutcome.blocked);
    logic.restart();
    expect(logic.moves, 0);
    expect(logic.solved, isFalse);
    // Two crates in a row can't be pushed.
    final two = CratePushLogic(CrateLevel.parse(['#######', '#@oo..#', '#######']));
    expect(two.step(1), StepOutcome.blocked);
  });

  test('stars by moves vs optimal', () {
    expect(CratePushLogic.stars(10, 10), 3);
    expect(CratePushLogic.stars(14, 10), 3);
    expect(CratePushLogic.stars(15, 10), 2);
    expect(CratePushLogic.stars(30, 10), 2);
    expect(CratePushLogic.stars(31, 10), 1);
    expect(CratePushLogic.stars(72, 60), 3);
  });

  testWidgets('Classic level 1 is solved with three d-pad taps', (tester) async {
    await pumpGame(tester, const CratePushGame(), mode: LevelMode.classic);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Right pad button sits right of the pad centre (90, 274) in logical units.
    final viewport = tester.getRect(find.byType(PixelViewport));
    final scale = viewport.width / kGameSize.width;
    final origin = viewport.center - Offset(kGameSize.width, kGameSize.height) * scale / 2;
    for (var k = 0; k < 3; k++) {
      await tester.tapAt(origin + const Offset(90 + 28, 274) * scale);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    await tester.dragFrom(viewport.center, const Offset(-80, 0));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
  });
}
