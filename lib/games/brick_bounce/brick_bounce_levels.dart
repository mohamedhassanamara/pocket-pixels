import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Playfield geometry in logical pixels (the game is 180x320).
abstract final class BB {
  static const double width = 180;
  static const double height = 320;
  static const double wallL = 3;
  static const double wallR = 177;
  static const double top = 18;
  static const int cols = 10;
  static const int maxRows = 12;
  static const double brickW = 16;
  static const double brickH = 8;
  static const double gridX = 10;
  static const double gridY = 34;
  static const double paddleY = 296;
  static const double paddleH = 5;
  static const double paddleW = 28;
  static const double wideW = 44;
  static const double ball = 4;
}

/// Brick kinds referenced by template chars.
///
/// Lowercase colour letters are 1-hit bricks, `2` is steel (2 hits), `3` is
/// gold (3 hits), `#` is unbreakable and `.` is empty.
abstract final class BrickChars {
  static const colours = 'roygbpc';
  static const steel = '2';
  static const gold = '3';
  static const wall = '#';

  /// Hit points for [ch]: 1..3, -1 for unbreakable, 0 for empty.
  static int hp(String ch) {
    if (colours.contains(ch)) return 1;
    if (ch == steel) return 2;
    if (ch == gold) return 3;
    if (ch == wall) return -1;
    return 0;
  }
}

class BrickSpec {
  const BrickSpec({required this.col, required this.row, required this.kind, required this.hp});

  final int col;
  final int row;

  /// The template char (colour letter, `2`, `3` or `#`).
  final String kind;

  /// 1..3, or -1 when unbreakable.
  final int hp;

  bool get breakable => hp > 0;
}

class BrickLayout {
  const BrickLayout({required this.rows, required this.bricks, required this.ballSpeed});

  final int rows;
  final List<BrickSpec> bricks;

  /// Base ball speed in px/s.
  final double ballSpeed;

  int get breakableCount => bricks.where((b) => b.breakable).length;
  int get totalHp => bricks.fold(0, (s, b) => s + (b.breakable ? b.hp : 0));
}

/// Hand-made sprite-grid templates, easiest first. All rows are 10 wide.
const List<List<String>> brickTemplates = [
  ['rrrrrrrrrr', 'oooooooooo', 'yyyyyyyyyy', 'gggggggggg'],
  ['....bb....', '...bbbb...', '..cccccc..', '.pppppppp.', 'yyyyyyyyyy'],
  ['r.r.r.r.r.', '.o.o.o.o.o', 'y.y.y.y.y.', '.g.g.g.g.g', 'b.b.b.b.b.', '.p.p.p.p.p'],
  ['.rr....rr.', 'rrrr..rrrr', 'rrrrrrrrrr', 'rrrrrrrrrr', '.rrrrrrrr.', '..rrrrrr..', '...rrrr...', '....rr....'],
  ['2222222222', 'y.y.y.y.y.', '#..o..o..#', '.oooooooo.', '#gggggggg#'],
  ['....33....', '...2bb2...', '..2bccb2..', '.2bcppcb2.', '..2bccb2..', '...2bb2...', '....22....'],
  ['r..o..y..g', 'r..o..y..g', '2..2..2..2', 'r..o..y..g', 'r..o..y..g', '#..#..#..#'],
  ['3333333333', '3pppppppp3', '3p......p3', '3p.yyyy.p3', '3p.yyyy.p3', '3p......p3', '3pppppppp3'],
  ['rr........', 'oooo......', '..yyyy....', '....gggg..', '......bbbb', '........pp', '##......##'],
  ['22.2##2.22', '.cc....cc.', '.c3.bb.3c.', '.cbbbbbbc.', '#........#', '..pppppp..'],
];

/// Shapes the generator draws.
enum BrickPattern {
  wall,
  checker,
  stripes,
  columns,
  arrow,
  diamond,
  arches,
  rings,
  zigzag,
  scatter,
  hourglass,
  windows,
  castle,
  cross,
  steps,
  wings,
  slopes,
  tunnel;

  /// Whether a brick sits [r] rows down and [m] columns from the middle (0..4)
  /// in a wall of [n] rows.
  bool at(int r, int m, int n) => switch (this) {
    wall => true,
    checker => (r + m).isEven,
    stripes => r % 3 != 2,
    columns => m % 3 != 2,
    arrow => m <= r + 1,
    diamond => (r - (n - 1) / 2).abs() * 5 / (n / 2 + 0.5) + m < 5.2,
    arches => r < 2 || m == 1 || m == 4 || r == n - 1 && m > 0,
    rings => [r, n - 1 - r, 4 - m].reduce((a, b) => a < b ? a : b).isEven,
    zigzag => (r + m) % 4 < 2,
    scatter => true,
    hourglass => (r - (n - 1) / 2).abs() + 1.5 >= m * n / 10,
    windows => r % 3 != 1 || m.isEven,
    castle => r > 1 || m.isEven,
    cross => m < 2 || (r - n ~/ 2).abs() < 2,
    steps => m >= 4 - r * 5 ~/ n,
    wings => m > 0 && (r - m).abs() < n - 3,
    slopes => (r + 2 * m) % 5 < 3,
    tunnel => m > 1 || r == 0,
  };
}

/// How the colours run over a wall.
enum BrickPaint {
  rows,
  columns,
  slant,
  rings,
  two;

  int at(int r, int m, int n) => switch (this) {
    rows => r,
    columns => m,
    slant => m + r,
    rings => [r, n - 1 - r, 4 - m].reduce((a, b) => a < b ? a : b),
    two => (r ~/ 2 + m ~/ 2) % 2,
  };
}

/// Which bricks turn to steel first.
enum BrickArmour {
  anywhere,
  front,
  back,
  core,
  sides;

  /// Lower comes first.
  int order(int r, int c, int n) => switch (this) {
    anywhere => 0,
    front => n - 1 - r,
    back => r,
    core => (r - n ~/ 2).abs() + 4 - c,
    sides => c,
  };
}

abstract final class BrickLevels {
  static const minSpeed = 125.0;
  static const maxSpeed = 185.0;

  /// Hits a level asks for in all.
  static int hitsFor(LevelConfig c) => (c.lerp(36, 88) * (c.longer ? 1.2 : 1)).round().clamp(30, 115);

  /// Builds the layout for a level: a drawn or hand-made pattern, made harder
  /// brick by brick until it takes [hitsFor] hits. Always mirrored left to
  /// right, except for the hand-made ones that are not.
  static BrickLayout generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final hits = hitsFor(config);
    final grid = _pattern(rng, config, hits);
    final paint = BrickChars.colours.split('');
    rng.shuffle(paint);
    int hp(String ch) => ch == BrickChars.wall || ch == '.' ? 0 : BrickChars.hp(ch);
    for (final row in grid) {
      for (var c = 0; c < BB.cols; c++) {
        final colour = BrickChars.colours.indexOf(row[c]);
        if (colour >= 0) row[c] = paint[colour];
      }
    }
    if (config.tier >= 5) _addWalls(grid, rng, config.lerpInt(0, 2).clamp(0, 2));

    // Mirrored pairs turn to steel, later to gold, until the hits add up.
    final armour = config.vary(BrickArmour.values, salt: 2);
    var total = grid.fold(0, (n, row) => n + row.fold(0, (a, ch) => a + hp(ch)));
    final cells = [
      for (var r = 0; r < grid.length; r++)
        for (var c = 0; c < BB.cols ~/ 2; c++) (r, c),
    ];
    for (final to in [BrickChars.steel, if (config.tier >= 10) BrickChars.gold]) {
      if (config.tier < 3) break;
      rng.shuffle(cells);
      final place = {for (final (i, cell) in cells.indexed) cell: i};
      int rank((int, int) cell) => armour.order(cell.$1, cell.$2, grid.length) * 100 + place[cell]!;
      cells.sort((a, b) => rank(a) - rank(b));
      for (final (r, c) in cells) {
        for (final x in [c, BB.cols - 1 - c]) {
          final now = hp(grid[r][x]);
          if (total >= hits || now == 0 || now >= BrickChars.hp(to)) continue;
          total += BrickChars.hp(to) - now;
          grid[r][x] = to;
        }
      }
    }
    return BrickLayout(
      rows: grid.length,
      bricks: [
        for (var r = 0; r < grid.length; r++)
          for (var c = 0; c < BB.cols; c++)
            if (grid[r][c] != '.') BrickSpec(col: c, row: r, kind: grid[r][c], hp: BrickChars.hp(grid[r][c])),
      ],
      ballSpeed: config.lerp(minSpeed, maxSpeed).clamp(minSpeed, 205) * (config.has(LevelModifier.swift) ? 1.12 : 1),
    );
  }

  static List<List<String>> _pattern(SeededRng rng, LevelConfig config, int hits) {
    // One in five walls is a hand-made one, if it is not too much yet.
    if (config.vary(const [true, false, false, false, false], salt: 3)) {
      // They take turns, too.
      final t = brickTemplates[config.levelIndex.abs() ~/ 5 % brickTemplates.length];
      if (t.join().split('').fold(0, (n, ch) => n + math.max(0, BrickChars.hp(ch))) <= hits) {
        final mirror = rng.chance(0.5);
        return [
          for (final row in t) [for (var c = 0; c < BB.cols; c++) row[mirror ? BB.cols - 1 - c : c]],
        ];
      }
    }
    final pattern = config.vary(BrickPattern.values);
    final paint = config.vary(BrickPaint.values, salt: 1);
    // Enough rows that no more than half of the hits have to come from steel.
    final most = (config.lerpInt(5, 10) + rng.nextInt(2)).clamp(5, 11);
    var grid = <List<String>>[];
    for (var n = 4; n <= most; n++) {
      final fill = pattern == BrickPattern.scatter ? 0.72 : 1.0;
      grid = [];
      for (var r = 0; r < n; r++) {
        final half = [
          for (var m = 0; m < 5; m++)
            if (pattern.at(r, m, n) && rng.chance(fill)) BrickChars.colours[paint.at(r, m, n) % 7] else '.',
        ];
        grid.add([...half.reversed, ...half]);
      }
      final bricks = grid.fold(0, (a, row) => a + row.where((ch) => ch != '.').length);
      if (bricks >= (config.tier < 3 ? hits - 4 : hits * 0.62)) break;
    }
    _fill(grid, rng, (hits * 0.52).round());
    return grid;
  }

  /// Thin shapes get a plain background until at most half of the hits have to
  /// come from steel and gold.
  static void _fill(List<List<String>> grid, SeededRng rng, int wanted) {
    var bricks = grid.fold(0, (a, row) => a + row.where((ch) => ch != '.').length);
    final empty = [
      for (var r = 0; r < grid.length; r++)
        for (var c = 0; c < BB.cols ~/ 2; c++)
          if (grid[r][c] == '.') (r, c),
    ];
    rng.shuffle(empty);
    for (final (r, c) in empty) {
      if (bricks >= wanted) return;
      grid[r][c] = grid[r][BB.cols - 1 - c] = BrickChars.colours[6];
      bricks += 2;
    }
  }

  /// Turns up to [pairs] mirrored pairs into walls; a pair that would seal
  /// something in is taken back.
  static void _addWalls(List<List<String>> grid, SeededRng rng, int pairs) {
    for (var n = 0; n < pairs; n++) {
      // Never at the very bottom, where a wall shields everything above it.
      final r = rng.nextInt(grid.length - 1);
      // Nor in the middle, where a pair makes one broad shield.
      final c = rng.nextInt(BB.cols ~/ 2 - 1);
      final (a, b) = (grid[r][c], grid[r][BB.cols - 1 - c]);
      grid[r][c] = grid[r][BB.cols - 1 - c] = BrickChars.wall;
      if (!openFromBelow(grid)) {
        grid[r][c] = a;
        grid[r][BB.cols - 1 - c] = b;
      } else if (r > 0) {
        // A brick right on top of a wall is all but out of reach.
        for (final x in [c, BB.cols - 1 - c]) {
          if (grid[r - 1][x] != BrickChars.wall) grid[r - 1][x] = '.';
        }
      }
    }
  }

  /// Whether every breakable brick can be reached from below around walls.
  static bool openFromBelow(List<List<String>> grid) {
    final seen = {for (var c = 0; c < BB.cols; c++) (grid.length, c)};
    final queue = [...seen];
    while (queue.isNotEmpty) {
      final (r, c) = queue.removeLast();
      for (final (y, x) in [(r + 1, c), (r - 1, c), (r, c + 1), (r, c - 1)]) {
        if (y < 0 || y >= grid.length || x < 0 || x >= BB.cols || grid[y][x] == BrickChars.wall) continue;
        if (seen.add((y, x))) queue.add((y, x));
      }
    }
    for (var r = 0; r < grid.length; r++) {
      for (var c = 0; c < BB.cols; c++) {
        if (BrickChars.hp(grid[r][c]) > 0 && !seen.contains((r, c))) return false;
      }
    }
    return true;
  }

  /// Config for stage [stage] (0-based) of an endless run.
  static LevelConfig endlessStage(int seed, int stage) => LevelConfig(
    levelIndex: stage,
    mode: LevelMode.endless,
    series: 'brick_bounce $seed',
    seed: (seed + stage * 7919) & 0x7FFFFFFF,
    difficulty: (stage / 12).clamp(0.0, 1.25),
  );
}
