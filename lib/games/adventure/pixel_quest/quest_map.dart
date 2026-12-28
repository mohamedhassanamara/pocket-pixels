import 'package:pocket_pixels/games/adventure/pixel_quest/quest_chunks.dart';

/// Size of a tile in art pixels.
const double kTile = 12;

/// The tiles of a stage. Glyphs:
///
/// | glyph | tile |
/// |---|---|
/// | `#` `X` `i` | earth, hard block, ice |
/// | `B` `?` `P` `U` | brick, coin block, power block, used block |
/// | `x` | looks like earth, but you can walk through |
/// | `=` `c` `b` `d` | one-way floor, crumbling, two blinking groups |
/// | `^` `~` `q` `u` | spikes, liquid, quicksand, updraft |
/// | `S` `o` `*` `C` `G` | spring, coin, star coin, checkpoint, bell |
/// | `H--` `V` over `/` | platform moving sideways, up and down |
/// | `1`-`4` | the world's four creatures |
class QuestMap {
  QuestMap(this.rows) : width = rows.first.length, _own = (1 << height) - 1;

  /// A copy that shares its rows with [o] until one of the two changes them.
  QuestMap.copy(QuestMap o) : rows = List.of(o.rows), width = o.width, _own = 0 {
    o._own = 0;
  }

  /// Joins chunks. Short rows are filled with sky, and the last row of a chunk
  /// is the ground, which goes on below.
  factory QuestMap.join(Iterable<String> chunks) {
    final out = List.generate(height, (_) => StringBuffer());
    for (final name in chunks) {
      final chunk = QuestChunks.all[name]!;
      final w = chunk.fold(0, (a, r) => r.length > a ? r.length : a);
      final sky = height - 1 - chunk.length;
      for (var y = 0; y < height; y++) {
        final row = y < sky
            ? ''
            : y < height - 1
            ? chunk[y - sky]
            : chunk.last.replaceAll('i', '#').replaceAll(RegExp('[^#q~u]'), '.');
        out[y].write(row.padRight(w, '.'));
      }
    }
    return QuestMap([for (final b in out) b.toString().split('')]);
  }

  static const int height = 18;
  final List<List<String>> rows;
  final int width;

  /// Rows that no copy shares, one bit each.
  int _own;

  double get pixelWidth => width * kTile;

  String at(int x, int y) => x < 0 || x >= width ? '#' : (y < 0 || y >= height ? '.' : rows[y][x]);
  void set(int x, int y, String g) {
    if (_own >> y & 1 == 0) {
      rows[y] = List.of(rows[y]);
      _own |= 1 << y;
    }
    rows[y][x] = g;
  }

  static bool isSolid(String g) => switch (g) {
    '#' || 'X' || 'i' || 'B' || '?' || 'P' || 'U' => true,
    _ => false,
  };

  bool solid(int x, int y) => isSolid(at(x, y));

  /// Every place of [glyph], left to right.
  List<(int, int)> find(String glyph) => [
    for (var x = 0; x < width; x++)
      for (var y = 0; y < height; y++)
        if (rows[y][x] == glyph) (x, y),
  ];
}
