import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/light_flip/light_flip_game.dart';
import 'package:pocket_pixels/games/light_flip/light_flip_logic.dart';

import '../helpers/game_harness.dart';

void main() {
  test('every level is solvable and the solver clears it optimally', () {
    var lastSize = 0;
    for (var l = 0; l < 30; l++) {
      final level = LightFlipGenerator.generate(LevelConfig.forLevel('light_flip', l));
      expect(level.size, greaterThanOrEqualTo(lastSize));
      lastSize = level.size;
      expect(level.lights.contains(true), isTrue, reason: 'level $l is already solved');
      final solution = LightFlipSolver.solve(level.size, level.lights, gaps: level.gaps);
      expect(solution, isNotNull, reason: 'level $l');
      expect(solution!.length, level.optimal);
      expect(level.optimal, lessThanOrEqualTo(level.scramble.length));
      final logic = LightFlipLogic(level);
      solution.forEach(logic.press);
      expect(logic.solved, isTrue, reason: 'level $l');
      // Replaying the scramble also clears it.
      final replay = LightFlipLogic(level);
      level.scramble.forEach(replay.press);
      expect(replay.solved, isTrue);
    }
    expect(LightFlipGenerator.sizeFor(0), 3);
    expect(LightFlipGenerator.sizeFor(29), 6);
  });

  test('par rises within size bands', () {
    for (var l = 1; l < 30; l++) {
      if (LightFlipGenerator.sizeFor(l) == LightFlipGenerator.sizeFor(l - 1)) {
        expect(LightFlipGenerator.pressesFor(l), greaterThanOrEqualTo(LightFlipGenerator.pressesFor(l - 1)));
      }
    }
  });

  test('solver finds a minimal solution using the null space on 5x5', () {
    // Pressing a null-space pattern changes nothing; one press needs one move.
    final lights = List.filled(25, false);
    LightFlipGenerator.toggle(5, lights, 12);
    expect(LightFlipSolver.solve(5, lights), [12]);
    expect(LightFlipSolver.solve(5, List.filled(25, false)), isEmpty);
    // A single lit corner is unsolvable on 5x5.
    final corner = List.filled(25, false)..[0] = true;
    expect(LightFlipSolver.solve(5, corner), isNull);
  });

  test('generation is deterministic', () {
    final a = LightFlipGenerator.generate(LevelConfig.forLevel('light_flip', 17));
    final b = LightFlipGenerator.generate(LevelConfig.forLevel('light_flip', 17));
    expect(a.lights, b.lights);
  });

  test('press rules and stars', () {
    final logic = LightFlipLogic(
      const LightFlipLevel(
        size: 3,
        lights: [false, true, false, true, true, true, false, true, false],
        scramble: [4],
        optimal: 1,
      ),
    );
    expect(logic.press(4), isTrue);
    expect(logic.solved, isTrue);
    expect(logic.press(0), isFalse);
    expect(logic.moves, 1);
    expect(LightFlipLogic.stars(5, 5), 3);
    expect(LightFlipLogic.stars(8, 5), 2);
    expect(LightFlipLogic.stars(9, 5), 1);
    expect(LightFlipLogic.stars(15, 10), 2);
  });

  testWidgets('level 1 runs and accepts taps', (tester) async {
    await pumpGame(tester, const LightFlipGame());
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final center = tester.getCenter(find.byType(PixelViewport));
    for (final d in [Offset.zero, const Offset(-40, 0), const Offset(40, 40)]) {
      await tester.tapAt(center + d);
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
  });
}
