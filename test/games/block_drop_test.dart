import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_game.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import '../helpers/game_harness.dart';

LevelConfig _cfg(int i) => LevelConfig.forLevel('block_drop', i);

void _fillRows(BlockBoard b, int from, int to, {int gap = -1}) {
  for (var y = from; y <= to; y++) {
    for (var x = 0; x < b.cols; x++) {
      b.set(x, y, x == gap ? 0 : 3);
    }
  }
}

void main() {
  test('every shape has 4 cells and 4 rotations return to the start', () {
    for (var s = 0; s < blockShapes.length; s++) {
      for (var r = 0; r < 4; r++) {
        expect(shapeCells[s][r].length, 4);
      }
      if (s != 1) expect(shapeCells[s][1].toSet(), isNot(shapeCells[s][0].toSet()));
    }
    // Bar: horizontal -> vertical column.
    expect(shapeCells[0][1].map((c) => c.$1).toSet(), {2});
    // Square never changes footprint.
    expect(shapeCells[1][1].toSet(), shapeCells[1][0].toSet());
  });

  test('seven-bag holds each shape once per bag and is seeded', () {
    final a = SevenBag(7);
    final b = SevenBag(7);
    for (var bag = 0; bag < 5; bag++) {
      final got = [for (var i = 0; i < 7; i++) a.next()];
      expect(got.toSet(), {0, 1, 2, 3, 4, 5, 6});
      expect(got, [for (var i = 0; i < 7; i++) b.next()]);
    }
    final c = SevenBag(8);
    final d = SevenBag(9);
    expect([for (var i = 0; i < 14; i++) c.next()], isNot([for (var i = 0; i < 14; i++) d.next()]));
  });

  test('collision against walls, floor and settled cells', () {
    final b = BlockBoard();
    expect(b.fits(1, 0, 0, 0), isTrue);
    expect(b.fits(1, 0, -1, 0), isFalse);
    expect(b.fits(1, 0, 8, 0), isTrue);
    expect(b.fits(1, 0, 9, 0), isFalse);
    expect(b.fits(1, 0, 0, 18), isTrue);
    expect(b.fits(1, 0, 0, 19), isFalse);
    expect(b.fits(1, 0, 0, -1), isTrue, reason: 'spawn area above the board is open');
    b.set(1, 10, 2);
    expect(b.fits(1, 0, 0, 9), isFalse);
    expect(b.fits(1, 0, 2, 9), isTrue);
  });

  test('rotation uses wall kicks next to a wall', () {
    final e = BlockEngine(BlockMission.forLevel(_cfg(0)), seed: 1)
      ..shape = 0
      ..rot = 1
      ..px = 7
      ..py = 5;
    expect(e.board.fits(0, 1, 7, 5), isTrue); // vertical bar in column 9
    expect(e.board.fits(0, 2, 7, 5), isFalse); // horizontal would poke out
    expect(e.rotate(), isTrue);
    expect(e.rot, 2);
    expect(e.px, 6);
    // Fully blocked: no rotation.
    final f = BlockEngine(BlockMission.forLevel(_cfg(0)), seed: 1)
      ..shape = 2
      ..rot = 0
      ..px = 3
      ..py = 10;
    // Fill everything except the piece's own cells.
    _fillRows(f.board, 0, 19);
    for (final (dx, dy) in shapeCells[2][0]) {
      f.board.set(3 + dx, 10 + dy, 0);
    }
    expect(f.rotate(), isFalse);
    expect(f.rot, 0);
  });

  test('line clears count rows and shift the stack down', () {
    final b = BlockBoard();
    _fillRows(b, 17, 19);
    _fillRows(b, 16, 16, gap: 4);
    b.set(0, 15, 5);
    expect(b.clearFullRows(), 3);
    expect(b.at(0, 18), 5);
    expect(b.at(4, 19), 0);
    expect(b.at(5, 19), 3);
    expect(b.rowFull(19), isFalse);
    expect(b.clearFullRows(), 0);
  });

  test('a four-row clear scores, flashes, collapses and wins a lines mission', () {
    final e = BlockEngine(BlockMission.forLevel(_cfg(0)), seed: 3);
    expect(e.mission.kind, MissionKind.lines);
    expect(e.mission.target, 4);
    _fillRows(e.board, 16, 19, gap: 0);
    e
      ..shape = 0
      ..rot = 1
      ..px = -2
      ..py = 0;
    expect(e.board.fits(0, 1, -2, 0), isTrue);
    e.hardDrop();
    expect(e.lines, 4);
    expect(e.evLines, 4);
    expect(e.score, greaterThanOrEqualTo(800));
    expect(e.won, isTrue);
  });

  test('clearing animation then collapse when the mission continues', () {
    final e = BlockEngine(BlockMission.forLevel(_cfg(3)), seed: 3);
    for (var i = 0; i < e.board.cells.length; i++) {
      e.board.cells[i] = 0;
    }
    _fillRows(e.board, 19, 19, gap: 0);
    e
      ..shape = 0
      ..rot = 1
      ..px = -2
      ..py = 0
      ..hardDrop();
    expect(e.lines, 1);
    expect(e.clearing, [19]);
    e.step(BlockEngine.clearTime + 0.01);
    expect(e.clearing, isEmpty);
    expect(e.board.at(0, 19), 1); // bar remainder fell to the floor
    expect(e.board.at(5, 19), 0);
  });

  test('gravity moves the piece and it locks after the delay', () {
    final e = BlockEngine(BlockMission.forLevel(_cfg(0)), seed: 5);
    final y0 = e.py;
    e.step(e.gravity + 0.001);
    expect(e.py, y0 + 1);
    for (var i = 0; i < 2000 && !e.evLock; i++) {
      e.step(1 / 60);
    }
    expect(e.evLock, isTrue);
    expect(e.board.cells.where((c) => c != 0).length, 4);
  });

  test('stacking without clearing tops out and loses', () {
    final e = BlockEngine(BlockMission.forLevel(_cfg(0)), seed: 9);
    var guard = 0;
    while (!e.over && guard++ < 200) {
      e.hardDrop();
      e.step(BlockEngine.clearTime + 0.01);
    }
    expect(e.toppedOut, isTrue);
    expect(e.lost, isTrue);
    expect(e.won, isFalse);
  });

  test('survive missions are won by time', () {
    final e = BlockEngine(BlockMission.forLevel(_cfg(2)), seed: 2);
    expect(e.mission.kind, MissionKind.survive);
    e.step(0.1);
    expect(e.won, isFalse);
    e
      ..elapsed = e.mission.target - 0.05
      ..step(0.1);
    expect(e.won, isTrue);
    expect(e.over, isTrue);
  });

  test('30 missions ramp up and stay under five minutes', () {
    var lastGravity = double.infinity;
    for (var i = 0; i < 30; i++) {
      final m = BlockMission.forLevel(_cfg(i));
      expect(m.gravity, lessThanOrEqualTo(lastGravity));
      expect(m.gravity, greaterThan(0.1));
      lastGravity = m.gravity;
      expect(m.garbage, inInclusiveRange(0, 6));
      if (m.kind == MissionKind.survive) {
        expect(m.target, lessThan(300));
      } else {
        expect(m.target, inInclusiveRange(4, 20));
      }
    }
    expect(BlockMission.timeLimit, lessThan(300));
    expect(BlockMission.forLevel(_cfg(29)).target, greaterThan(BlockMission.forLevel(_cfg(0)).target));
  });

  test('stars', () {
    final lines = BlockMission.forLevel(_cfg(0)); // 4 lines
    expect(lines.stars(seconds: 20, lines: 4), 3);
    expect(lines.stars(seconds: 40, lines: 4), 2);
    expect(lines.stars(seconds: 200, lines: 4), 1);
    final survive = BlockMission.forLevel(_cfg(2));
    expect(survive.stars(seconds: 40, lines: 0), 1);
    expect(survive.stars(seconds: 40, lines: 50), 3);
  });

  for (final level in [0, 2, LevelConfig.endlessIndex]) {
    testWidgets('level ${level + 1} runs and takes input', (tester) async {
      await pumpGame(tester, const BlockDropGame(), level: level);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final view = tester.getRect(find.byType(PixelViewport));
      await tester.tap(find.text('ROT'));
      await tester.tap(find.text('<'));
      await tester.tapAt(view.center);
      await tester.dragFrom(view.center, const Offset(0, 90));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.tap(find.text('DROP'));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
