import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/grid_recall/grid_recall_game.dart';
import 'package:pocket_pixels/games/grid_recall/grid_recall_logic.dart';

import '../helpers/game_harness.dart';

void _toInput(GridRecallLogic l) {
  for (var i = 0; i < 1000 && l.phase != RecallPhase.input && l.phase != RecallPhase.done; i++) {
    l.tick(0.02);
  }
}

void main() {
  test('every level is valid and difficulty rises', () {
    var lastSize = 0;
    var lastLit = 0;
    for (var lvl = 0; lvl < 30; lvl++) {
      final level = GridRecallGenerator.generate(LevelConfig.forLevel('grid_recall', lvl));
      final cells = level.size * level.size;
      expect(level.rounds, 3);
      for (final p in level.patterns) {
        expect(p.length, level.patterns.first.length);
        expect(p.every((c) => c >= 0 && c < cells), isTrue);
        expect(p.length, lessThanOrEqualTo(cells ~/ 2));
      }
      expect(level.size, greaterThanOrEqualTo(lastSize));
      expect(level.patterns.first.length, greaterThanOrEqualTo(lastLit));
      lastSize = level.size;
      lastLit = level.patterns.first.length;
    }
    expect(GridRecallGenerator.sizeFor(0), 3);
    expect(GridRecallGenerator.sizeFor(29), 6);
  });

  test('deterministic per seed', () {
    final a = GridRecallGenerator.generate(LevelConfig.forLevel('grid_recall', 9));
    final b = GridRecallGenerator.generate(LevelConfig.forLevel('grid_recall', 9));
    expect(a.patterns, b.patterns);
  });

  test('rounds: hits, misses, loss after three misses, done after last round', () {
    final logic = GridRecallLogic(
      const GridRecallLevel(
        size: 3,
        patterns: [
          {0, 4},
          {1, 2},
        ],
        flashTime: 1,
      ),
    );
    expect(logic.tap(0), RecallTap.ignored); // still watching
    expect(logic.showingPattern, isFalse);
    logic.tick(0.6);
    expect(logic.showingPattern, isTrue);
    _toInput(logic);
    expect(logic.tap(0), RecallTap.hit);
    expect(logic.tap(0), RecallTap.ignored);
    expect(logic.tap(4), RecallTap.roundClear);
    expect(logic.roundsPerfect, 1);
    _toInput(logic);
    expect(logic.round, 1);
    expect(logic.found, isEmpty);
    expect(logic.tap(0), RecallTap.miss);
    expect(logic.tap(3), RecallTap.miss);
    expect(logic.tap(4), RecallTap.roundLost);
    expect(logic.roundWasLost, isTrue);
    expect(logic.errors, 3);
    _toInput(logic);
    expect(logic.phase, RecallPhase.done);
  });

  test('stars by errors', () {
    expect(GridRecallLogic.stars(0, 3), 3);
    expect(GridRecallLogic.stars(3, 3), 2);
    expect(GridRecallLogic.stars(4, 3), 1);
  });

  testWidgets('level runs and accepts taps', (tester) async {
    await pumpGame(tester, const GridRecallGame());
    await skipNote(tester);
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.tapAt(const Offset(180, 560));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(tester.takeException(), isNull);
  });
}
