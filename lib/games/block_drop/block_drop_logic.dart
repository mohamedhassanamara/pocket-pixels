import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// The seven four-cell shapes, as square grids (`#` = filled).
/// Rotation turns the grid clockwise about its centre.
const List<List<String>> blockShapes = [
  ['....', '####', '....', '....'], // bar
  ['##', '##'], // square
  ['.#.', '###', '...'], // tee
  ['.##', '##.', '...'], // step right
  ['##.', '.##', '...'], // step left
  ['#..', '###', '...'], // hook left
  ['..#', '###', '...'], // hook right
];

/// Precomputed cell offsets: `[shape][rotation]` -> list of (x, y).
final List<List<List<(int, int)>>> shapeCells = [
  for (final s in blockShapes) [for (var r = 0; r < 4; r++) _rotate(s, r)],
];

List<(int, int)> _rotate(List<String> grid, int turns) {
  final n = grid.length;
  final out = <(int, int)>[];
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      if (grid[y][x] != '#') continue;
      var cx = x;
      var cy = y;
      for (var t = 0; t < turns; t++) {
        final nx = n - 1 - cy;
        cy = cx;
        cx = nx;
      }
      out.add((cx, cy));
    }
  }
  return out;
}

/// Offsets tried in order when a rotation collides (simple wall kicks).
const List<(int, int)> wallKicks = [(0, 0), (-1, 0), (1, 0), (-2, 0), (2, 0), (0, -1)];

/// Seeded 7-bag randomiser: every run of 7 pieces holds each shape once.
class SevenBag {
  SevenBag(int seed) : _rng = SeededRng(seed);

  final SeededRng _rng;
  final List<int> _bag = [];

  int next() {
    if (_bag.isEmpty) {
      _bag.addAll(const [0, 1, 2, 3, 4, 5, 6]);
      _rng.shuffle(_bag);
    }
    return _bag.removeLast();
  }
}

/// Shapes of the junk a level starts with. Every row keeps an opening, and
/// every opening can be reached from above.
enum JunkPile {
  scattered,

  /// One straight shaft.
  well,

  /// The opening climbs sideways.
  stairs,

  /// Highest in the middle.
  hill,

  /// Lowest in the middle.
  valley,

  /// A slope down to one side.
  slope,

  /// Two towers with a street between them.
  towers;

  /// Whether column [x] is open, [up] rows above the floor.
  bool isOpen(int x, int up, int cols, int gap, int shift) => switch (this) {
    scattered => false,
    well => x >= shift % (cols - gap + 1) && x < shift % (cols - gap + 1) + gap,
    // Wide enough to stay open while it moves by one.
    stairs => _within(x, _bounce(shift + up, cols - gap - 2), gap + 2),
    // However tall the pile, some junk is left in the top row.
    hill => x < 1 + math.min(3, up ~/ 2) || x > cols - 1 - math.min(3, up ~/ 2),
    valley => (x - (cols - 1) / 2).abs() < 1 + math.min(3, up ~/ 2),
    slope => x < math.min(cols - 1, 1 + up),
    towers => _within(x, 2 + shift % 4, 3) || up > 2 && (x == 0 || x == cols - 1),
  };

  static bool _within(int x, int from, int n) => x >= from && x < from + n;

  /// Runs up and down between 0 and [most].
  static int _bounce(int v, int most) {
    final m = v % (most * 2);
    return m <= most ? m : most * 2 - m;
  }
}

class BlockBoard {
  BlockBoard({this.cols = 10, this.rows = 20}) : cells = List.filled(cols * rows, 0);

  final int cols;
  final int rows;

  /// 0 = empty, otherwise shape index + 1.
  final List<int> cells;

  int at(int x, int y) => cells[y * cols + x];
  void set(int x, int y, int v) => cells[y * cols + x] = v;

  /// True when [shape] at [rot] fits with its grid origin at ([x],[y]).
  /// Cells above the top edge are allowed (spawn area).
  bool fits(int shape, int rot, int x, int y) {
    final cs = shapeCells[shape][rot & 3];
    for (var i = 0; i < cs.length; i++) {
      final (dx, dy) = cs[i];
      final cx = x + dx;
      final cy = y + dy;
      if (cx < 0 || cx >= cols || cy >= rows) return false;
      if (cy >= 0 && at(cx, cy) != 0) return false;
    }
    return true;
  }

  /// Writes the piece into the board. Returns false if any cell is above
  /// the top edge (a top-out).
  bool place(int shape, int rot, int x, int y) {
    var inside = true;
    final cs = shapeCells[shape][rot & 3];
    for (var i = 0; i < cs.length; i++) {
      final (dx, dy) = cs[i];
      if (y + dy < 0) {
        inside = false;
        continue;
      }
      set(x + dx, y + dy, shape + 1);
    }
    return inside;
  }

  bool rowFull(int y) {
    for (var x = 0; x < cols; x++) {
      if (at(x, y) == 0) return false;
    }
    return true;
  }

  /// Removes full rows, shifting everything above down. Returns the count.
  int clearFullRows() {
    var cleared = 0;
    var write = rows - 1;
    for (var read = rows - 1; read >= 0; read--) {
      if (rowFull(read)) {
        cleared++;
        continue;
      }
      if (write != read) {
        for (var x = 0; x < cols; x++) {
          set(x, write, at(x, read));
        }
      }
      write--;
    }
    for (var y = write; y >= 0; y--) {
      for (var x = 0; x < cols; x++) {
        set(x, y, 0);
      }
    }
    return cleared;
  }

  static const junk = 8;

  /// Rows that still hold junk.
  int get junkRows {
    var n = 0;
    for (var y = 0; y < rows; y++) {
      if (cells.sublist(y * cols, (y + 1) * cols).contains(junk)) n++;
    }
    return n;
  }

  /// Fills the bottom [count] rows with grey junk, each with a gap of [gap]
  /// cells. In a scattered pile the gap moves from row to row with the chance
  /// [wander], other piles have a shape of their own.
  void addGarbage(int count, SeededRng rng, {double wander = 1, int gap = 1, JunkPile pile = JunkPile.scattered}) {
    if (pile != JunkPile.scattered) {
      final flip = rng.chance(0.5);
      final shift = rng.nextInt(cols);
      for (var i = 0; i < count; i++) {
        final up = count - 1 - i; // rows above the floor
        for (var x = 0; x < cols; x++) {
          final c = flip ? cols - 1 - x : x;
          set(x, rows - count + i, pile.isOpen(c, up, cols, gap, shift) ? 0 : junk);
        }
      }
      return;
    }
    var hole = rng.nextInt(cols - gap + 1);
    for (var y = rows - count; y < rows; y++) {
      if (rng.chance(wander)) hole = rng.nextInt(cols - gap + 1);
      for (var x = 0; x < cols; x++) {
        set(x, y, x >= hole && x < hole + gap ? 0 : junk);
      }
    }
  }
}

enum MissionKind { lines, survive, dig, endless }

class BlockMission {
  const BlockMission({
    required this.kind,
    required this.target,
    required this.gravity,
    required this.garbage,
    this.wander = 1,
    this.tight = 1,
    this.pile = JunkPile.scattered,
  });

  /// Shape of the junk.
  final JunkPile pile;

  final MissionKind kind;

  /// Lines to clear, seconds to survive or junk rows to dig out.
  final int target;

  /// Seconds per row of fall at the start.
  final double gravity;
  final int garbage;

  /// How often the gap of the junk moves from one row to the next.
  final double wander;

  /// Lowers the times for stars in later Worlds.
  final double tight;

  static const timeLimit = 270.0;

  factory BlockMission.forLevel(LevelConfig c) {
    if (c.isEndless) return const BlockMission(kind: MissionKind.endless, target: 0, gravity: 0.8, garbage: 0);
    // Every World starts the round of missions one place further.
    final kind = const [
      MissionKind.lines,
      MissionKind.lines,
      MissionKind.survive,
      MissionKind.lines,
      MissionKind.dig,
    ][(c.levelIndex + c.levelIndex ~/ 20) % 5];
    final longer = c.longer ? 1.25 : 1;
    final rows = (c.lerp(3, 8) * longer).round().clamp(3, 10);
    return BlockMission(
      kind: kind,
      target: switch (kind) {
        MissionKind.survive => (c.lerp(40, 120) * longer).round().clamp(40, 180),
        MissionKind.dig => rows,
        _ => (c.lerp(4, 20) * longer).round().clamp(4, 28),
      },
      gravity: math.max(0.11, c.lerp(0.75, 0.18) * c.pace),
      garbage: kind == MissionKind.dig ? rows : c.lerpInt(0, 6).clamp(0, 7),
      wander: kind == MissionKind.dig ? c.lerp(0.25, 0.7) : 1,
      tight: c.tight(0.25),
      // Digging down a staircase to the last row takes too much luck.
      pile: switch (c.vary(JunkPile.values)) {
        JunkPile.stairs when kind == MissionKind.dig => JunkPile.slope,
        final pile => pile,
      },
    );
  }

  /// Stars: lines missions by time, survive missions by lines cleared.
  int stars({required double seconds, required int lines}) => switch (kind) {
    MissionKind.lines => starsLowerBetter(seconds, target * 7 * tight, target * 12 * tight),
    MissionKind.dig => starsLowerBetter(seconds, target * 10 * tight, target * 18 * tight),
    MissionKind.survive => starsHigherBetter(lines, target / 10, target / 20),
    MissionKind.endless => starsHigherBetter(lines, 40, 20),
  };
}

/// Falling-piece engine: gravity, lock delay, line clears and top-out.
/// Pure Dart; [step] does not allocate.
class BlockEngine {
  BlockEngine(this.mission, {required int seed}) : bag = SevenBag(seed) {
    if (mission.garbage > 0) {
      board.addGarbage(
        mission.garbage,
        SeededRng(seed ^ 0x9e37),
        wander: mission.wander,
        gap: mission.kind == MissionKind.dig ? 2 : 1,
        pile: mission.pile,
      );
      junkLeft = mission.garbage;
    }
    nextShape = bag.next();
    _spawn();
  }

  static const lockDelay = 0.45;
  static const clearTime = 0.24;
  static const lineScores = [0, 100, 300, 500, 800];

  final BlockMission mission;
  final BlockBoard board = BlockBoard();
  final SevenBag bag;

  int shape = 0;
  int rot = 0;
  int px = 0;
  int py = 0;
  int nextShape = 0;
  int lines = 0;
  int score = 0;
  double elapsed = 0;
  double _fall = 0;
  double _lock = 0;
  bool toppedOut = false;

  /// Junk rows that still have to go.
  int junkLeft = 0;

  /// Rows flashing before they are removed; empty when none.
  final List<int> clearing = [];
  double clearTimer = 0;

  // Events since the last [clearEvents], read by the renderer.
  int evLines = 0;
  bool evLock = false;
  bool evHardDrop = false;

  double get gravity {
    if (mission.kind != MissionKind.endless) return mission.gravity;
    return math.max(0.1, mission.gravity * math.pow(0.85, lines ~/ 10));
  }

  bool get won => switch (mission.kind) {
    MissionKind.lines => lines >= mission.target,
    MissionKind.survive => elapsed >= mission.target,
    MissionKind.dig => junkLeft == 0,
    MissionKind.endless => false,
  };

  bool get lost =>
      toppedOut ||
      ((mission.kind == MissionKind.lines || mission.kind == MissionKind.dig) &&
          elapsed >= BlockMission.timeLimit &&
          !won);
  bool get over => won || lost;

  double get progress => switch (mission.kind) {
    MissionKind.lines => (lines / mission.target).clamp(0.0, 1.0),
    MissionKind.survive => (elapsed / mission.target).clamp(0.0, 1.0),
    MissionKind.dig => 1 - junkLeft / mission.target,
    MissionKind.endless => 0,
  };

  bool get grounded => !board.fits(shape, rot, px, py + 1);

  /// Row the active piece would land on.
  int get ghostY {
    var y = py;
    while (board.fits(shape, rot, px, y + 1)) {
      y++;
    }
    return y;
  }

  void _spawn() {
    shape = nextShape;
    nextShape = bag.next();
    rot = 0;
    px = (board.cols - blockShapes[shape].length) ~/ 2;
    py = shape == 0 ? -1 : 0;
    _fall = 0;
    _lock = 0;
    if (!board.fits(shape, rot, px, py)) toppedOut = true;
  }

  /// Resets the event flags once the renderer has read them.
  void clearEvents() {
    evLines = 0;
    evLock = false;
    evHardDrop = false;
  }

  void step(double dt) {
    if (over) return;
    elapsed += dt;
    if (clearing.isNotEmpty) {
      clearTimer -= dt;
      if (clearTimer <= 0) {
        clearing.clear();
        board.clearFullRows();
        _spawn();
      }
      return;
    }
    if (grounded) {
      _lock += dt;
      if (_lock >= lockDelay) _lockPiece();
      return;
    }
    _fall += dt;
    final g = gravity;
    while (_fall >= g && !grounded) {
      _fall -= g;
      py++;
    }
  }

  bool get _active => !over && clearing.isEmpty;

  bool move(int dir) {
    if (!_active || !board.fits(shape, rot, px + dir, py)) return false;
    px += dir;
    return true;
  }

  /// Rotates clockwise ([dir] = 1) or counter-clockwise (-1) with kicks.
  bool rotate([int dir = 1]) {
    if (!_active || shape == 1) return false;
    final nr = (rot + dir) & 3;
    for (final (kx, ky) in wallKicks) {
      if (board.fits(shape, nr, px + kx, py + ky)) {
        rot = nr;
        px += kx;
        py += ky;
        return true;
      }
    }
    return false;
  }

  bool softDrop() {
    if (!_active || grounded) return false;
    py++;
    _fall = 0;
    score += 1;
    return true;
  }

  void hardDrop() {
    if (!_active) return;
    final y = ghostY;
    score += 2 * (y - py);
    py = y;
    evHardDrop = true;
    _lockPiece();
  }

  void _lockPiece() {
    evLock = true;
    if (!board.place(shape, rot, px, py)) {
      toppedOut = true;
      return;
    }
    for (var y = 0; y < board.rows; y++) {
      if (board.rowFull(y)) clearing.add(y);
    }
    if (clearing.isEmpty) {
      _spawn();
      return;
    }
    junkLeft =
        board.junkRows -
        clearing
            .where((y) => board.cells.sublist(y * board.cols, (y + 1) * board.cols).contains(BlockBoard.junk))
            .length;
    evLines = clearing.length;
    lines += clearing.length;
    score += lineScores[math.min(4, clearing.length)];
    clearTimer = clearTime;
  }
}
