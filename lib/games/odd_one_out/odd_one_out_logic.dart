import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_sprites.dart';

/// How the odd picture differs from the others.
enum OddKind { pixels, shade, rotation, mirror }

class OddBoard {
  const OddBoard({
    required this.size,
    required this.kind,
    required this.base,
    required this.odd,
    required this.oddIndex,
  });

  final int size;
  final OddKind kind;
  final List<String> base;
  final List<String> odd;
  final int oddIndex;

  int get cells => size * size;
  List<String> spriteAt(int cell) => cell == oddIndex ? odd : base;
}

class OddLevel {
  const OddLevel(this.boards);

  final List<OddBoard> boards;
}

/// Pure helpers on 8x8 string grids.
abstract final class OddGrid {
  static List<String> mirror(List<String> g) => [for (final r in g) r.split('').reversed.join()];

  /// A quarter turn clockwise.
  static List<String> rotate(List<String> g) => [
    for (var x = 0; x < g.length; x++) [for (var y = g.length - 1; y >= 0; y--) g[y][x]].join(),
  ];

  /// Number of cells that differ.
  static int diff(List<String> a, List<String> b) {
    var n = 0;
    for (var y = 0; y < a.length; y++) {
      for (var x = 0; x < a.length; x++) {
        if (a[y][x] != b[y][x]) n++;
      }
    }
    return n;
  }

  /// Number of cells filled in one grid and empty in the other.
  static int shapeDiff(List<String> a, List<String> b) => diff(silhouette(a), silhouette(b));

  static List<String> silhouette(List<String> g) => [for (final r in g) r.replaceAll(RegExp('[^.]'), '4')];

  static List<String> set(List<String> g, int x, int y, String c) => [
    for (var j = 0; j < g.length; j++)
      if (j == y) g[j].replaceRange(x, x + 1, c) else g[j],
  ];
}

/// What the boards of a level have in common.
enum OddTheme {
  /// Every kind of difference in turn.
  mixed,

  /// One kind all through.
  single,

  /// Two kinds that take turns.
  pair,
}

abstract final class OddOneOutGenerator {
  /// A turned or flipped picture must differ in at least this many cells of its
  /// outline, so the change never depends on colour.
  static const minTurnDiff = 8;

  /// Clearly different palette colour for each colour a picture may use.
  static const Map<String, String> farShade = {
    '4': 'c', '5': 'b', '6': 'a', '7': 'd', '8': 'c', 'a': '6', 'b': '7', 'c': '8', 'd': 'a', 'e': 'b', 'f': '8', //
  };

  /// Neighbouring palette colour: still visible, but close.
  static const Map<String, String> nearShade = {
    '4': 'e', '5': '6', '6': '5', '7': '6', '8': 'a', 'a': 'b', 'b': 'c', 'c': 'd', 'd': 'c', 'e': '4', 'f': '6', //
  };

  static int sizeFor(int level) {
    if (level < 4) return 3;
    if (level < 10) return 4;
    if (level < 16) return 5;
    if (level < 21) return 6;
    if (level < 26) return 7;
    return 8;
  }

  static int boardsFor(int level) => level < 4 ? 4 : (level < 16 ? 5 : 6);

  /// 0 = bold differences, 2 = the subtlest.
  static int subtletyFor(int level) => level < 8 ? 0 : (level < 18 ? 1 : 2);

  /// From this tier on pictures come in new colours.
  static const recolourFrom = 6;

  /// Turns a picture around and, with [recolour], gives it other colours, so
  /// twelve drawings go a long way.
  static List<String> dress(SeededRng rng, List<String> g, {required bool recolour}) {
    final out = rng.chance(0.5) ? OddGrid.mirror(g) : g;
    if (!recolour || rng.chance(0.3)) return out;
    final colors = farShade.keys.toList();
    rng.shuffle(colors);
    final used = {...out.join().split('').where(_bright)}.toList();
    return [for (final row in out) row.split('').map((c) => used.contains(c) ? colors[used.indexOf(c)] : c).join()];
  }

  static OddLevel generate(LevelConfig config, {bool shapeMode = false}) {
    final level = config.tier;
    final rng = SeededRng(config.seed);
    final count = boardsFor(level) + (config.longer ? 2 : 0);
    final kinds = <OddKind>[];
    final theme = config.vary(OddTheme.values);
    final main = config.vary(OddKind.values, salt: 1);
    final other = OddKind.values[(main.index + 1 + rng.nextInt(3)) % 4];
    while (kinds.length < count) {
      final round = switch (theme) {
        OddTheme.mixed => [...OddKind.values],
        OddTheme.single => [main],
        OddTheme.pair => [main, other],
      };
      rng.shuffle(round);
      kinds.addAll(round.take(count - kinds.length));
    }
    final pictures = [
      for (final p in rng.sample(OddSprites.all, count)) dress(rng, p, recolour: level >= recolourFrom),
    ];
    // Boards of one size, or growing, or shrinking.
    final slope = config.vary(const [0, 1, -1], salt: 2);
    int size(int i) => (sizeFor(level) + ((i / (count - 1) - 0.5) * 2 * slope).round()).clamp(3, 8);
    final subtlety = subtletyFor(level);
    return OddLevel([
      for (var i = 0; i < count; i++)
        // Without colour, shade boards become bolder shape boards.
        if (shapeMode && kinds[i] == OddKind.shade)
          _board(rng, pictures[i], size(i), OddKind.pixels, 5 - subtlety)
        else
          _board(rng, pictures[i], size(i), kinds[i], const [4, 2, 1][subtlety], subtlety),
    ]);
  }

  static OddBoard _board(SeededRng rng, List<String> base, int size, OddKind kind, int pixels, [int subtlety = 0]) =>
      OddBoard(
        size: size,
        kind: kind,
        base: base,
        oddIndex: rng.nextInt(size * size),
        odd: switch (kind) {
          OddKind.pixels => _changePixels(rng, base, pixels),
          OddKind.shade => _reshade(base, subtlety),
          OddKind.mirror => OddGrid.mirror(base),
          OddKind.rotation => _turn(rng, base),
        },
      );

  static List<String> _turn(SeededRng rng, List<String> g) {
    var out = OddGrid.rotate(g);
    for (var i = rng.nextInt(3); i > 0; i--) {
      out = OddGrid.rotate(out);
    }
    return out;
  }

  /// Bright cells only: a missing dark pixel would vanish into the tile.
  static bool _bright(String c) => farShade.containsKey(c);

  static List<String> _reshade(List<String> g, int subtlety) {
    final counts = <String, int>{};
    for (final c in g.join().split('').where(_bright)) {
      counts[c] = (counts[c] ?? 0) + 1;
    }
    final byCount = counts.keys.where((c) => counts[c]! >= 3).toList()..sort((a, b) => counts[b]! - counts[a]!);
    // Bold and medium boards recolour the main colour, the subtlest a detail.
    final from = subtlety == 2 ? byCount.last : byCount.first;
    final to = (subtlety == 0 ? farShade : nearShade)[from]!;
    return [for (final r in g) r.replaceAll(from, to)];
  }

  /// Removes a small connected patch, or adds a single pixel to the outline.
  static List<String> _changePixels(SeededRng rng, List<String> g, int count) {
    if (count == 1 && rng.chance(0.4)) return _addPixel(rng, g);
    final n = g.length;
    final cells = [
      for (var i = 0; i < n * n; i++)
        if (_bright(g[i ~/ n][i % n])) i,
    ];
    final patch = <int>[rng.pick(cells)];
    while (patch.length < count) {
      final next = [
        for (final c in cells)
          if (!patch.contains(c) && patch.any((p) => _touching(p, c, n))) c,
      ];
      if (next.isEmpty) {
        // Landed on a tiny island: start somewhere else.
        patch
          ..clear()
          ..add(rng.pick(cells));
        continue;
      }
      patch.add(rng.pick(next));
    }
    return patch.fold(g, (out, c) => OddGrid.set(out, c % n, c ~/ n, '.'));
  }

  static bool _touching(int a, int b, int n) => (a % n - b % n).abs() + (a ~/ n - b ~/ n).abs() == 1;

  static List<String> _addPixel(SeededRng rng, List<String> g) {
    final n = g.length;
    final options = <(int, String)>[];
    for (var i = 0; i < n * n; i++) {
      if (g[i ~/ n][i % n] != '.') continue;
      for (var j = 0; j < n * n; j++) {
        final c = g[j ~/ n][j % n];
        if (_touching(i, j, n) && _bright(c)) options.add((i, c));
      }
    }
    final (i, c) = rng.pick(options);
    return OddGrid.set(g, i % n, i ~/ n, c);
  }
}

enum OddTap { ignored, wrong, found, done }

/// Pure rules: find the odd picture on each board in turn.
class OddOneOutLogic {
  OddOneOutLogic(this.level);

  final OddLevel level;
  int boardIndex = 0;
  int wrong = 0;

  /// True after a find, until [nextBoard].
  bool found = false;

  /// Seconds on one board before its odd picture is pointed out.
  static const hintAfter = 30.0;

  /// Seconds added to the star time per wrong tap.
  static const wrongPenalty = 5;

  OddBoard get board => level.boards[boardIndex];
  bool get isLast => boardIndex == level.boards.length - 1;
  bool get done => isLast && found;
  double get progress => (boardIndex + (found ? 1 : 0)) / level.boards.length;

  OddTap tap(int cell) {
    if (found || cell < 0 || cell >= board.cells) return OddTap.ignored;
    if (cell != board.oddIndex) {
      wrong++;
      return OddTap.wrong;
    }
    found = true;
    return isLast ? OddTap.done : OddTap.found;
  }

  void nextBoard() {
    if (!found || isLast) return;
    boardIndex++;
    found = false;
  }

  /// Three-star time for the whole level in seconds.
  static int par(OddLevel level) => level.boards.fold<double>(0, (s, b) => s + 4.5 + b.cells * 0.15).ceil();

  static int _starTime(Duration time, int wrong) => time.inSeconds + wrong * wrongPenalty;

  /// [tight] shortens both limits.
  static int stars(OddLevel level, Duration time, int wrong, {double tight = 1}) =>
      starsLowerBetter(_starTime(time, wrong), par(level) * tight, par(level) * 2 * tight);

  static int score(OddLevel level, Duration time, int wrong) =>
      (level.boards.length * 100 + (par(level) * 2 - _starTime(time, wrong)) * 5).clamp(10, 99999);
}
