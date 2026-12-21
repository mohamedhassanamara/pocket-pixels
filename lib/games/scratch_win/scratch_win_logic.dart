import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

/// One prize of a theme: three [name] pictures pay [pays] times the card
/// price. [weight] cards out of [ScratchModel.total] carry it.
class ScratchPrize {
  const ScratchPrize(this.name, this.pays, this.weight);

  final String name;
  final int pays;
  final int weight;
}

enum ScratchTheme {
  garden('GARDEN', [
    ScratchPrize('LEAF', 2, 1400),
    ScratchPrize('MUSHROOM', 3, 600),
    ScratchPrize('TULIP', 4, 300),
    ScratchPrize('ACORN', 5, 200),
    ScratchPrize('LADYBUG', 8, 100),
    ScratchPrize('SNAIL', 10, 60),
    ScratchPrize('BUTTERFLY', 20, 30),
    ScratchPrize('SUNFLOWER', 50, 10),
  ]),
  ocean('OCEAN', [
    ScratchPrize('FISH', 2, 1000),
    ScratchPrize('SHELL', 3, 500),
    ScratchPrize('STARFISH', 5, 300),
    ScratchPrize('CRAB', 8, 150),
    ScratchPrize('ANCHOR', 10, 100),
    ScratchPrize('JELLYFISH', 20, 50),
    ScratchPrize('WHALE', 40, 15),
    ScratchPrize('PEARL', 100, 5),
  ]),
  space('SPACE', [
    ScratchPrize('MOON', 2, 600),
    ScratchPrize('COMET', 5, 400),
    ScratchPrize('METEOR', 8, 200),
    ScratchPrize('PLANET', 10, 140),
    ScratchPrize('UFO', 20, 70),
    ScratchPrize('DISH', 50, 20),
    ScratchPrize('ROCKET', 100, 5),
    ScratchPrize('ROBOT', 250, 1),
  ]);

  ScratchTheme(this.label, this.prizes);

  final String label;
  final List<ScratchPrize> prizes;

  /// Share of cards with any prize.
  double get hitRate => prizes.fold(0, (a, p) => a + p.weight) / ScratchModel.total;

  /// Exact share of the card price paid back.
  double get rtp => prizes.fold(0, (a, p) => a + p.weight * p.pays) / ScratchModel.total;
}

/// A printed card. [prize] indexes the theme's prizes, or is -1.
class ScratchCard {
  const ScratchCard({required this.theme, required this.prize, required this.cells, required this.outcome});

  final ScratchTheme theme;
  final int prize;

  /// Nine picture indices, row by row.
  final List<int> cells;
  final RoundOutcome outcome;
}

abstract final class ScratchModel {
  static const int total = 10000;
  static const int cells = 9;

  /// Tag for prizes of at least this many card prices.
  static const int bigPays = 5;
  static const int hugePays = 8;

  static String winTag(ScratchTheme t) => 'win_${t.name}';

  /// Draws the prize first, then prints a card that shows exactly that prize.
  static ScratchCard draw(SeededRng rng, ScratchTheme theme, int bet) {
    final prize = drawPrize(rng, theme);
    final pays = prize < 0 ? 0 : theme.prizes[prize].pays;
    return ScratchCard(
      theme: theme,
      prize: prize,
      cells: fill(rng, prize),
      outcome: RoundOutcome(
        bet: bet,
        payout: bet * pays,
        tags: {if (pays > 0) winTag(theme), if (pays >= bigPays) 'x5plus', if (pays >= hugePays) 'x8plus'},
      ),
    );
  }

  static int drawPrize(SeededRng rng, ScratchTheme theme) {
    var roll = rng.nextInt(total);
    for (var i = 0; i < theme.prizes.length; i++) {
      roll -= theme.prizes[i].weight;
      if (roll < 0) return i;
    }
    return -1;
  }

  /// Every allowed card is equally likely: pictures are drawn uniformly and
  /// the whole filling is thrown away if it shows a trio it should not.
  static List<int> fill(SeededRng rng, int prize) {
    const kinds = 8;
    final trio = prize < 0 ? const <int>[] : rng.sample([for (var i = 0; i < cells; i++) i], 3);
    while (true) {
      final counts = List.filled(kinds, 0);
      final out = List.filled(cells, prize);
      for (var i = 0; i < cells; i++) {
        if (!trio.contains(i)) out[i] = rng.nextInt(kinds);
        counts[out[i]]++;
      }
      var fits = true;
      for (var k = 0; k < kinds; k++) {
        if (k == prize ? counts[k] != 3 : counts[k] > 2) fits = false;
      }
      if (fits) return out;
    }
  }
}

/// The foil: each cell is a [grid] x [grid] field of flakes.
class ScratchFoil {
  static const int grid = 10;
  static const int flake = 4;
  static const int cellSize = grid * flake;
  static const int pitch = cellSize + 2;
  static const double brush = 9;

  /// Flakes to clear before a cell counts as open and its rest falls off.
  static const int openAt = 50;

  /// Cells to scratch by hand; the last ones then open on their own.
  static const int enough = 7;

  final List<List<bool>> _gone = List.generate(ScratchModel.cells, (_) => List.filled(grid * grid, false));
  final List<int> _count = List.filled(ScratchModel.cells, 0);

  bool gone(int cell, int flake) => _gone[cell][flake];
  bool open(int cell) => _count[cell] == grid * grid;
  bool touched(int cell) => _count[cell] > 0;
  int get openCells => [for (var i = 0; i < ScratchModel.cells; i++) i].where(open).length;

  /// The next closed cell, or -1.
  int get nextClosed => [for (var i = 0; i < ScratchModel.cells; i++) i].firstWhere((i) => !open(i), orElse: () => -1);

  void openCell(int cell) {
    _gone[cell].fillRange(0, grid * grid, true);
    _count[cell] = grid * grid;
  }

  /// Scratches around ([x],[y]), relative to the card's first cell. Returns
  /// how many cells opened.
  int scratch(double x, double y) {
    var opened = 0;
    for (var c = 0; c < ScratchModel.cells; c++) {
      if (open(c)) continue;
      final left = (c % 3) * pitch;
      final top = (c ~/ 3) * pitch;
      if (x < left - brush || x > left + cellSize + brush || y < top - brush || y > top + cellSize + brush) continue;
      for (var f = 0; f < grid * grid; f++) {
        if (_gone[c][f]) continue;
        final dx = left + (f % grid + 0.5) * flake - x;
        final dy = top + (f ~/ grid + 0.5) * flake - y;
        if (dx * dx + dy * dy > brush * brush) continue;
        _gone[c][f] = true;
        _count[c]++;
      }
      if (_count[c] >= openAt) {
        openCell(c);
        opened++;
      }
    }
    return opened;
  }
}
