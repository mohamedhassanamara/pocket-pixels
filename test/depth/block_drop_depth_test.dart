import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_game.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import 'depth_check.dart';

/// Rates a board after a piece came to rest at height [landed], higher is
/// better: Dellacherie's classic features and weights.
double _rate(BlockBoard b, double landed, int eroded, {required double junk}) {
  bool full(int x, int y) => x < 0 || x >= b.cols || y >= b.rows || (y >= 0 && b.at(x, y) != 0);
  var rowChanges = 0;
  var columnChanges = 0;
  var holes = 0;
  var wells = 0;
  for (var y = 0; y < b.rows; y++) {
    for (var x = -1; x < b.cols; x++) {
      if (full(x, y) != full(x + 1, y)) rowChanges++;
    }
  }
  for (var x = 0; x < b.cols; x++) {
    var covered = false;
    var well = 0;
    for (var y = 0; y < b.rows; y++) {
      if (full(x, y) != full(x, y + 1)) columnChanges++;
      if (full(x, y)) {
        covered = true;
        well = 0;
        continue;
      }
      if (covered) holes++;
      well = full(x - 1, y) && full(x + 1, y) ? well + 1 : 0;
      wells += well;
    }
  }
  return -4.5 * landed +
      3.4 * eroded -
      3.2 * rowChanges -
      9.3 * columnChanges -
      7.9 * holes -
      3.4 * wells -
      junk * b.junkRows;
}

/// Drops the piece in the best place, one piece every 2.2 seconds.
void _place(BlockEngine e, {double junk = 0}) {
  final b = e.board;
  var best = double.negativeInfinity;
  var spot = (0, 0);
  for (var rot = 0; rot < 4; rot++) {
    for (var x = -2; x < b.cols; x++) {
      if (!b.fits(e.shape, rot, x, 0)) continue;
      var y = 0;
      while (b.fits(e.shape, rot, x, y + 1)) {
        y++;
      }
      final after = BlockBoard()..cells.setAll(0, b.cells);
      if (!after.place(e.shape, rot, x, y)) continue;
      final rows = [for (final (_, dy) in shapeCells[e.shape][rot]) y + dy];
      final own = rows.where(after.rowFull).length;
      final landed = b.rows - rows.reduce((a, b) => a + b) / 4;
      final v = _rate(after, landed, after.clearFullRows() * own, junk: junk);
      if (v > best) {
        best = v;
        spot = (rot, x);
      }
    }
  }
  e
    ..rot = spot.$1
    ..px = spot.$2
    ..py = 0
    ..hardDrop()
    ..step(BlockEngine.clearTime + 0.01);
  if (!e.over) e.elapsed += 2;
}

void main() {
  checkDepth<BlockEngine>(
    const BlockDropGame(),
    build: (c) => BlockEngine(BlockMission.forLevel(c), seed: c.seed),
    print: (e) => [
      e.board.cells,
      e.shape,
      e.mission.target,
      e.mission.gravity,
      for (var i = 0; i < 21; i++) e.bag.next(),
    ],
    valid: (c, e) {
      expect(e.over, isFalse);
      expect(e.board.junkRows, e.mission.garbage);
      expect(e.mission.target, lessThan(BlockMission.timeLimit));
      if (e.mission.kind == MissionKind.dig) expect(e.mission.target, e.mission.garbage);
    },
    rising: {'junk': (e) => e.mission.garbage},
    falling: {'gravity': (e) => e.mission.gravity},
  );

  for (final (name, from, to, hard) in [
    ('levels 1-100', 0, 100, false),
    ('levels 101-200', 100, 200, false),
    ('hard levels', 0, 200, true),
  ]) {
    test('a simple bot wins all $name', () {
      for (var i = from; i < to; i += hard ? 4 : 1) {
        final c = LevelConfig.world(const BlockDropGame(), i, hard: hard);
        // Digging sometimes takes a second try with more greed for junk.
        late BlockEngine e;
        for (final junk in [0.0, 40.0]) {
          e = BlockEngine(BlockMission.forLevel(c), seed: c.seed);
          while (!e.over) {
            _place(e, junk: junk);
          }
          if (e.won) break;
        }
        expect(e.won, isTrue, reason: 'level ${i + 1} ${e.mission.kind} ${e.lines}/${e.mission.target} ${e.elapsed} s');
      }
    });
  }
}
