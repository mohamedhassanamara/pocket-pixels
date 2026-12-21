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

abstract final class BrickLevels {
  static const minSpeed = 125.0;
  static const maxSpeed = 185.0;

  /// Builds the layout for a level: template + seeded variation.
  static BrickLayout generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final idx = config.isEndless ? rng.nextInt(brickTemplates.length) : config.levelIndex % brickTemplates.length;
    final d = config.difficulty;
    final template = brickTemplates[idx];
    final mirror = rng.chance(0.5);
    final shift = rng.nextInt(BrickChars.colours.length);
    // Later passes through the template list get an extra row of bricks.
    final pass = config.isEndless ? 1 : config.levelIndex ~/ brickTemplates.length;
    final rows = <String>[...template, if (pass >= 1 && template.length < BB.maxRows) _fillerRow(rng, pass)];
    final bricks = <BrickSpec>[];
    for (var r = 0; r < rows.length && r < BB.maxRows; r++) {
      final row = rows[r];
      for (var c = 0; c < BB.cols; c++) {
        var ch = row[mirror ? BB.cols - 1 - c : c];
        if (ch == '.') continue;
        final ci = BrickChars.colours.indexOf(ch);
        if (ci >= 0) {
          ch = BrickChars.colours[(ci + shift) % BrickChars.colours.length];
          if (rng.chance(d * 0.2)) ch = BrickChars.steel;
        } else if (ch == BrickChars.steel && d > 0.5 && rng.chance((d - 0.5) * 0.6)) {
          ch = BrickChars.gold;
        }
        bricks.add(BrickSpec(col: c, row: r, kind: ch, hp: BrickChars.hp(ch)));
      }
    }
    return BrickLayout(rows: rows.length, bricks: bricks, ballSpeed: config.lerp(minSpeed, maxSpeed));
  }

  static String _fillerRow(SeededRng rng, int pass) {
    final buf = StringBuffer();
    for (var c = 0; c < BB.cols; c++) {
      buf.write(rng.chance(0.25 * pass) ? BrickChars.steel : BrickChars.colours[(c + pass) % 7]);
    }
    return buf.toString();
  }

  /// Config for stage [stage] (0-based) of an endless run.
  static LevelConfig endlessStage(int seed, int stage) => LevelConfig(
    levelIndex: LevelConfig.endlessIndex,
    seed: (seed + stage * 7919) & 0x7FFFFFFF,
    difficulty: (stage / 12).clamp(0.0, 1.0),
  );
}
