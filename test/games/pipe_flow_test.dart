import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_game.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_generator.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_logic.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_painter.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_sprites.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_view.dart';
import 'package:pocket_pixels/games/shared/results_view.dart';

import '../helpers/game_harness.dart';

final List<PipeFlowLevel> _levels = [
  for (var l = 0; l < 30; l++) PipeFlowGenerator.generate(LevelConfig.forLevel('pipe_flow', l)),
];

int _count(PipeFlowLevel level, PipeKind kind) => level.tiles.where((t) => t.kind == kind).length;

void main() {
  test('the generated solution waters every outlet with its own colour on all 30 levels', () {
    for (final (l, level) in _levels.indexed) {
      final water = PipeWater.flow(level, List.filled(level.cells, 0));
      for (var i = 0; i < level.cells; i++) {
        final tile = level.tiles[i];
        final reason = 'level $l cell $i';
        switch (tile.kind) {
          case PipeKind.outlet:
            expect(water.at(i), 1 << tile.color, reason: reason);
            expect(water.watered(level, i), isTrue, reason: reason);
          case PipeKind.bridge:
            expect(water.at(i), isIn([1, 2]), reason: reason);
            expect(water.at(i, channel: 1), isIn([1, 2]), reason: reason);
          case PipeKind.pipe || PipeKind.source:
            expect(water.at(i), 1 << tile.color, reason: reason);
          case PipeKind.empty:
            expect(water.at(i), 0, reason: reason);
        }
      }
    }
  });

  test('levels do not start solved and can be solved by tapping', () {
    for (final (l, level) in _levels.indexed) {
      final logic = PipeFlowLogic(level);
      expect(logic.solved, isFalse, reason: 'level $l');
      expect(logic.wateredCount * 3, lessThanOrEqualTo(logic.outlets.length), reason: 'level $l');
      for (var i = 0; i < level.cells; i++) {
        while (!logic.solved && PipeFlowLogic.turnsLeft(level.tiles[i], logic.turns[i]) > 0) {
          expect(logic.tap(i), isIn([PipeTap.turned, PipeTap.solved]), reason: 'level $l');
        }
      }
      expect(logic.solved, isTrue, reason: 'level $l');
      expect(logic.moves, lessThanOrEqualTo(level.par));
      expect(PipeFlowLogic.stars(logic.moves, level.par), 3);
    }
  });

  test('boards grow, then add bridges and a second colour', () {
    for (final (l, level) in _levels.indexed) {
      expect(level.size, PipeFlowGenerator.sizeFor(l));
      if (l > 0) expect(level.size, greaterThanOrEqualTo(_levels[l - 1].size));
      expect(_count(level, PipeKind.bridge), PipeFlowGenerator.bridgesFor(l), reason: 'level $l');
      expect(_count(level, PipeKind.source), PipeFlowGenerator.colorsFor(l));
      expect(_count(level, PipeKind.outlet), greaterThanOrEqualTo(2));
      // A few cells the water missed, and at most four stones.
      expect(_count(level, PipeKind.empty), lessThanOrEqualTo(level.cells ~/ 16 + 4));
      for (var c = 0; c < level.colors; c++) {
        expect(level.tiles.any((t) => t.kind == PipeKind.outlet && t.color == c), isTrue);
      }
      for (var i = 0; i < level.cells; i++) {
        if (level.tiles[i].bolted) expect(level.start[i], 0);
      }
    }
    expect(_levels.first.size, 4);
    expect(_levels.last.size, 8);
    expect(_levels.last.colors, 2);
  });

  test('generation is deterministic per seed', () {
    final again = PipeFlowGenerator.generate(LevelConfig.forLevel('pipe_flow', 22));
    expect(again.start, _levels[22].start);
    expect([for (final t in again.tiles) t.mask], [for (final t in _levels[22].tiles) t.mask]);
  });

  test('masks rotate clockwise', () {
    expect(PipeMask.rotate(1, 1), 2);
    expect(PipeMask.rotate(8, 1), 1);
    expect(PipeMask.rotate(PipeMask.ns, 1), PipeMask.ew);
    expect(PipeMask.rotate(7, 4), 7);
  });

  test('bridges keep waters apart, mixed water does not count', () {
    // Row 0: source A -> bridge -> outlet A. Column 1: source B -> bridge -> outlet B.
    const e = PipeTile(kind: PipeKind.empty, mask: 0, bolted: true);
    PipeFlowLevel cross(PipeTile middle) => PipeFlowLevel(
      size: 3,
      colors: 2,
      start: List.filled(9, 0),
      tiles: [
        e, const PipeTile(kind: PipeKind.source, mask: 4, color: 1), e, //
        const PipeTile(kind: PipeKind.source, mask: 2), middle, const PipeTile(kind: PipeKind.outlet, mask: 8), //
        e, const PipeTile(kind: PipeKind.outlet, mask: 1, color: 1), e,
      ],
    );
    final apart = PipeFlowLogic(cross(const PipeTile(kind: PipeKind.bridge, mask: 15)));
    expect(apart.solved, isTrue);
    final mixed = PipeFlowLogic(cross(const PipeTile(kind: PipeKind.pipe, mask: 15)));
    expect(mixed.water.at(4), 3);
    expect(mixed.wateredCount, 0);
  });

  test('bolted tiles stay put and hints alone always finish a level', () {
    for (final l in [0, 14, 29]) {
      final logic = PipeFlowLogic(_levels[l]);
      final bolted = logic.bolted.indexOf(true);
      expect(logic.tap(bolted), isIn([PipeTap.bolted, PipeTap.ignored]));
      expect(logic.moves, 0);
      while (!logic.solved) {
        expect(logic.hint(), greaterThanOrEqualTo(0));
      }
      expect(logic.moves, logic.hints * PipeFlowLogic.hintCost);
      expect(logic.hint(), -1);
      expect(logic.tap(0), PipeTap.ignored);
    }
  });

  test('stars by turns', () {
    expect(PipeFlowLogic.stars(18, 10), 3);
    expect(PipeFlowLogic.stars(19, 10), 2);
    expect(PipeFlowLogic.stars(31, 10), 2);
    expect(PipeFlowLogic.stars(32, 10), 1);
  });

  test('cells are at least 22 px and clear of the hint button', () {
    for (var n = 4; n <= 8; n++) {
      final layout = PipeLayout(n);
      expect(layout.cell, greaterThanOrEqualTo(22));
      for (var i = 0; i < n * n; i++) {
        expect(layout.hit(layout.rect(i).center), i);
        expect(layout.rect(i).overlaps(PipeLayout.hintButton), isFalse);
      }
    }
    expect(PipeLayout.hintButton.shortestSide, greaterThanOrEqualTo(22));
    for (final s in PipeSprites.all) {
      expect(s.length, 12);
      expect(s.every((r) => r.length == 12 && !r.contains('x')), isTrue);
    }
  });

  testWidgets('level 1 can be solved on screen', (tester) async {
    await pumpGame(tester, const PipeFlowGame());
    await skipNote(tester);
    final view = tester.getRect(find.byType(PipeFlowView));
    final twin = PipeFlowLogic(_levels.first);
    final layout = PipeLayout(4);
    for (var i = 0; i < 16; i++) {
      while (!twin.solved && PipeFlowLogic.turnsLeft(twin.level.tiles[i], twin.turns[i]) > 0) {
        twin.tap(i);
        await tester.tapAt(view.topLeft + layout.rect(i).center * (view.width / 180));
        await tester.pump(const Duration(milliseconds: 40));
      }
    }
    expect(find.text('FLOWERS ${twin.outlets.length}/${twin.outlets.length}'), findsOneWidget);
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.byType(ResultsView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('two waters run in shape mode and the hint button works', (tester) async {
    await pumpGame(tester, const PipeFlowGame(), level: 29, shapeMode: true);
    await skipNote(tester);
    final view = tester.getRect(find.byType(PipeFlowView));
    await tester.tapAt(view.topLeft + PipeLayout.hintButton.center * (view.width / 180));
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.textContaining('TURNS ${PipeFlowLogic.hintCost} '), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
