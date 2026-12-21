import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_templates.dart';

abstract final class Tile {
  static const air = 0;
  static const stone = 1;
  static const ledge = 2;
  static const spike = 3;

  static const size = 12.0;
}

/// Solid parts of a level. Outside left and right is stone; above and below
/// is open.
class SkyGrid {
  SkyGrid(this.cols) : _tiles = Uint8List(cols * rows);

  static const rows = 20;
  static const groundRow = 15;

  final int cols;
  final Uint8List _tiles;

  int at(int c, int r) {
    if (c < 0 || c >= cols) return Tile.stone;
    if (r < 0 || r >= rows) return Tile.air;
    return _tiles[r * cols + c];
  }

  void set(int c, int r, int tile) => _tiles[r * cols + c] = tile;

  bool solid(int c, int r) => at(c, r) == Tile.stone;

  /// Something to stand on.
  bool floor(int c, int r) {
    final t = at(c, r);
    return t == Tile.stone || t == Tile.ledge;
  }

  double get width => cols * Tile.size;
}

class GemSpot {
  const GemSpot(this.col, this.row);

  final int col;
  final int row;
}

class FoeSpot {
  const FoeSpot(this.col, this.row, this.minCol, this.maxCol);

  final int col;
  final int row;

  /// Patrol range, inclusive.
  final int minCol;
  final int maxCol;
}

class SkyLevel {
  const SkyLevel({
    required this.grid,
    required this.gems,
    required this.foes,
    required this.segmentStarts,
    required this.templateIds,
    required this.exitCol,
    required this.gemsNeeded,
    required this.foeSpeed,
  });

  final SkyGrid grid;
  final List<GemSpot> gems;
  final List<FoeSpot> foes;

  /// First column of the start pad, every piece and the exit pad.
  final List<int> segmentStarts;
  final List<String> templateIds;
  final int exitCol;

  /// Gems that open the exit.
  final int gemsNeeded;
  final double foeSpeed;

  static const startCol = 2;
}

abstract final class SkyRuinsGenerator {
  static const _startPad = 6;
  static const _exitPad = 9;

  static SkyLevel generate(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final d = config.difficulty;
    final hardest = d < 0.1
        ? 0
        : d < 0.35
        ? 1
        : d < 0.65
        ? 2
        : 3;
    final pool = [
      for (final t in ruinTemplates)
        if (t.hardness <= hardest) t,
    ];
    final picked = <(RuinTemplate, bool)>[];
    RuinTemplate? last;
    for (var i = 0; i < 10 + (d * 7).round(); i++) {
      // Lean towards the harder pieces a level has unlocked.
      var t = rng.pick(pool);
      if (t.hardness < hardest - 1) t = rng.pick(pool);
      while (t == last) {
        t = rng.pick(pool);
      }
      last = t;
      picked.add((t, rng.chance(0.5)));
    }
    return build(picked, gemsPct: (config.mission?['gemsPct'] ?? 0).clamp(0, 100), foeSpeed: config.lerp(15, 26));
  }

  /// Joins [pieces] (template, mirrored) between a start and an exit pad.
  static SkyLevel build(List<(RuinTemplate, bool)> pieces, {int gemsPct = 0, double foeSpeed = 15}) {
    final cols = _startPad + pieces.fold<int>(0, (s, p) => s + p.$1.width) + _exitPad;
    final grid = SkyGrid(cols);
    final gems = <GemSpot>[];
    final foes = <(int, int, int, int)>[];
    final starts = <int>[0];
    _pad(grid, 0, _startPad);
    var at = _startPad;
    for (final (t, mirrored) in pieces) {
      starts.add(at);
      final top = SkyGrid.groundRow + 2 - t.rows.length;
      for (var r = top; r < SkyGrid.rows; r++) {
        final deep = r - top >= t.rows.length;
        final line = t.rows[deep ? t.rows.length - 1 : r - top];
        for (var c = 0; c < t.width; c++) {
          final ch = line[mirrored ? t.width - 1 - c : c];
          final col = at + c;
          switch (ch) {
            case '#':
              grid.set(col, r, Tile.stone);
            case '-':
              if (!deep) grid.set(col, r, Tile.ledge);
            case '^':
              grid.set(col, r, deep ? Tile.stone : Tile.spike);
            case '*':
              gems.add(GemSpot(col, r));
            case 'e':
              foes.add((col, r, at + 3, at + t.width - 4));
          }
        }
      }
      at += t.width;
    }
    starts.add(at);
    _pad(grid, at, _exitPad);
    gems.sort((a, b) => a.col != b.col ? a.col.compareTo(b.col) : a.row.compareTo(b.row));
    return SkyLevel(
      grid: grid,
      gems: gems,
      foes: [for (final (c, r, lo, hi) in foes) _patrol(grid, c, r, lo, hi)],
      segmentStarts: starts,
      templateIds: [for (final p in pieces) p.$1.id],
      exitCol: at + 5,
      gemsNeeded: math.min(gems.length, (gems.length * gemsPct / 100).ceil()),
      foeSpeed: foeSpeed,
    );
  }

  static void _pad(SkyGrid grid, int from, int width) {
    for (var c = from; c < from + width; c++) {
      for (var r = SkyGrid.groundRow; r < SkyGrid.rows; r++) {
        grid.set(c, r, Tile.stone);
      }
    }
  }

  /// Walks out from the foe until the floor ends, something is in the way, or
  /// the quiet edge of the piece is reached.
  static FoeSpot _patrol(SkyGrid g, int col, int row, int lo, int hi) {
    bool free(int c) => g.floor(c, row + 1) && g.at(c, row) == Tile.air;
    var a = col;
    var b = col;
    while (a > lo && free(a - 1)) {
      a--;
    }
    while (b < hi && free(b + 1)) {
      b++;
    }
    return FoeSpot(col, row, a, b);
  }
}
