import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_game.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_levels.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_logic.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_painter.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_solver.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_view.dart';

import '../helpers/game_harness.dart';

/// Plays [dirs] on [map] and returns the logic.
RuneGateLogic _play(String map, List<int> dirs, {int? limit}) {
  final g = RuneGateLogic(RuneLevel.parse(map), moveLimit: limit);
  dirs.forEach(g.step);
  return g;
}

void main() {
  test('there are 30 well-formed, distinct levels', () {
    expect(runeLevels.length, 30);
    expect(runeLevels.map((d) => d.map).toSet().length, 30);
    for (final (i, d) in runeLevels.indexed) {
      final reason = 'level ${i + 1}';
      final l = RuneLevel.fromData(d);
      final rows = d.map.trimRight().split('\n').where((r) => r.isNotEmpty);
      expect(rows.map((r) => r.length).toSet().length, 1, reason: '$reason is not rectangular');
      expect(l.width, lessThanOrEqualTo(11), reason: reason);
      expect(l.height, lessThanOrEqualTo(11), reason: reason);
      expect('@'.allMatches(d.map).length, 1, reason: reason);
      expect('G'.allMatches(d.map).length, 1, reason: reason);
      expect(RegExp(r'^[#@Goz/\\s^>v<*abc123A-F \n]*$').hasMatch(d.map), isTrue, reason: reason);
      expect(l.enclosed, isTrue, reason: '$reason must be walled in');
      expect(d.name.length, lessThanOrEqualTo(22), reason: reason);
      expect(l.lamps.isEmpty, l.crystals.isEmpty, reason: reason);
    }
  });

  test('every level is solvable and stores the fewest moves', () {
    final sw = Stopwatch()..start();
    for (final (i, d) in runeLevels.indexed) {
      final l = RuneLevel.fromData(d);
      final path = RuneSolver.solve(l);
      expect(path, isNotNull, reason: 'level ${i + 1} is unsolvable');
      expect(path!.length, d.moves, reason: 'level ${i + 1}');
      final g = RuneGateLogic(l);
      path.forEach(g.step);
      expect(g.solved, isTrue, reason: 'level ${i + 1}');
      expect(g.result(Duration.zero).stars, 3);
    }
    expect(sw.elapsed, lessThan(const Duration(seconds: 60)));
    int total(Iterable<RuneLevelData> ds) => ds.fold(0, (s, d) => s + d.moves);
    expect(total(runeLevels.skip(20)), greaterThan(2 * total(runeLevels.take(10))));
  });

  test('solver reports an unsolvable board', () {
    expect(RuneSolver.solve(RuneLevel.parse('#####\n#@AG#\n#####')), isNull);
  });

  test('pushing, plates and doors', () {
    const map = '########\n#@o a A#\n#      G\n########';
    final g = _play(map, [1, 1]);
    final door = g.level.doors.keys.single;
    expect(RuneRules.doorOpen(g.level, g.state, door), isTrue);
    g.step(1);
    expect(RuneRules.doorOpen(g.level, g.state, door), isTrue, reason: 'now the hero stands on the plate');
    // Two stones in a row do not move.
    expect(_play('######\n#@oo G\n######', []).step(1), RuneMove.blocked);
  });

  test('levers flip both kinds of doors and cancel a plate', () {
    final g = _play('#######\n#@A D #\n#1  a G\n#######', []);
    bool open(String c) => RuneRules.doorOpen(g.level, g.state, c == 'A' ? 9 : 11);
    expect((open('A'), open('D')), (false, true));
    expect(g.step(2), RuneMove.lever);
    expect(g.state.hero, 8);
    expect((open('A'), open('D')), (true, false));
    [1, 2, 1, 1].forEach(g.step); // onto the plate
    expect(g.state.hero, 18);
    expect((open('A'), open('D')), (false, true));
  });

  test('a door does not shut on a stone', () {
    final g = _play('########\n#@oD   #\n#1     G\n########', [1]);
    expect(g.state.stones.single, 11);
    g.step(3);
    expect(g.step(2), RuneMove.lever);
    expect(RuneRules.doorOpen(g.level, g.state, 11), isTrue);
  });

  test('light bends on mirrors, stops at stones and opens the gate', () {
    const map = '#######\n#>  / #\n#@    #\n#   * G\n#######';
    final g = _play(map, [1, 1, 1]);
    expect(g.gateOpen, isFalse);
    expect(g.step(0), RuneMove.turn);
    expect(g.gateOpen, isTrue);
    for (var d = 0; d < 4; d++) {
      expect(RuneRules.reflect(RuneRules.reflect(d, down: true), down: true), d);
      expect((RuneRules.reflect(d, down: true) - RuneRules.reflect(d, down: false)).abs(), 2);
    }
    expect(_play('######\n#> o*#\n#@   G\n######', []).gateOpen, isFalse);
    expect(_play('######\n#>  *#\n#@   G\n######', []).gateOpen, isTrue);
    expect(_play('######\n#>A *#\n#@   G\n######', []).gateOpen, isFalse);
  });

  test('undo, restart, limit and stars', () {
    const map = '######\n#@o  G\n#    #\n######';
    final g = _play(map, [1, 1]);
    expect(g.moves, 2);
    expect(g.undo(), isTrue);
    expect((g.moves, g.state.stones.single), (1, 9));
    g.restart();
    expect((g.moves, g.state.hero, g.canUndo), (0, 7, false));

    final late = _play('######\n#@   G\n######', [1, 1], limit: 2);
    expect(late.outOfMoves, isTrue);
    final r = late.result(Duration.zero);
    expect((r.completed, r.cleared), (false, false));
    expect(_play('######\n#@   G\n######', [1, 1, 1, 1], limit: 4).solved, isTrue);

    expect(RuneGateLogic.stars(14, 10), 3);
    expect(RuneGateLogic.stars(15, 10), 2);
    expect(RuneGateLogic.stars(31, 10), 1);
    expect(RuneGateLogic.stars(60, 50), 3);
  });

  Future<void> tapPad(WidgetTester tester, Iterable<int> buttons) async {
    final viewport = tester.getRect(find.byType(PixelViewport));
    final scale = viewport.width / kGameSize.width;
    final origin = viewport.center - Offset(kGameSize.width, kGameSize.height) * scale / 2;
    for (final b in buttons) {
      await tester.tapAt(origin + RuneLayout.buttons[b].center * scale);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('level 1 is solved on the pad, with an undo on the way', (tester) async {
    await pumpGame(tester, const RuneGateGame());
    await skipNote(tester);
    final path = RuneSolver.solve(RuneLevel.fromData(runeLevels.first))!;
    await tapPad(tester, [2, 4, ...path]);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
  });

  LevelConfig story(int level, int moves) => LevelConfig(
    levelIndex: 0,
    seed: 1,
    difficulty: 0,
    mission: StoryMission(objective: 'Open the gate.', params: {'level': level, 'moves': moves}),
  );

  testWidgets('story mission plays the asked level', (tester) async {
    await pumpGame(tester, const RuneGateGame(), storyConfig: story(6, 30), reduceMotion: true);
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final state = tester.state<RuneGateViewState>(find.byType(RuneGateView));
    expect((state.index, state.logic.moveLimit), (6, 30));
    await tapPad(tester, RuneSolver.solve(state.logic.level)!);
    expect(state.logic.solved, isTrue);
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('story move limit ends the level as not cleared', (tester) async {
    await pumpGame(tester, const RuneGateGame(), storyConfig: story(0, 1));
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final state = tester.state<RuneGateViewState>(find.byType(RuneGateView));
    expect(state.logic.moveLimit, runeLevels.first.moves, reason: 'never below the optimum');
    await tapPad(tester, [2, 0, 2, 0, 2, 0, 2, 0]);
    expect(state.logic.outOfMoves, isTrue);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('LEVEL CLEAR!'), findsNothing);
    expect(find.byType(RuneGateView), findsOneWidget);
  });
}
