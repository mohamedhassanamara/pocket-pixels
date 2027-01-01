import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// A polyomino as (col,row) offsets from its top-left.
class TidyShape {
  const TidyShape(this.name, this.cells);

  final String name;
  final List<(int, int)> cells;

  int get width => cells.fold(0, (m, c) => math.max(m, c.$1 + 1));
  int get height => cells.fold(0, (m, c) => math.max(m, c.$2 + 1));
  bool has(int c, int r) => cells.contains((c, r));

  static const dot = TidyShape('dot', [(0, 0)]);
  static const wide = TidyShape('wide', [(0, 0), (1, 0)]);
  static const tall = TidyShape('tall', [(0, 0), (0, 1)]);
  static const square = TidyShape('square', [(0, 0), (1, 0), (0, 1), (1, 1)]);
  static const ell = TidyShape('ell', [(0, 0), (0, 1), (1, 1)]);
  static const jay = TidyShape('jay', [(1, 0), (0, 1), (1, 1)]);
  static const bar = TidyShape('bar', [(0, 0), (1, 0), (2, 0)]);
  static const tee = TidyShape('tee', [(0, 0), (1, 0), (2, 0), (1, 1)]);

  static const pole = TidyShape('pole', [(0, 0), (0, 1), (0, 2)]);
  static const zig = TidyShape('zig', [(0, 0), (1, 0), (1, 1), (2, 1)]);
  static const cup = TidyShape('cup', [(0, 0), (2, 0), (0, 1), (1, 1), (2, 1)]);
  static const plus = TidyShape('plus', [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2)]);

  /// Shapes unlocked in order as levels advance.
  static const List<TidyShape> unlockOrder = [dot, wide, tall, square, ell, bar, jay, tee, pole, zig, cup, plus];
}

/// Item kinds: palette colour + symbol id, so kinds never rely on colour alone.
const List<(int color, int glyph)> kTidyKinds = [
  (10, 5), // teal leaf
  (12, 2), // lilac moon
  (14, 16), // sand cup
  (13, 0), // pink heart
  (8, 17), // green flower
  (11, 4), // blue drop
];

class TidyItem {
  const TidyItem({
    required this.id,
    required this.shape,
    required this.kind,
    required this.pileCol,
    required this.pileRow,
  });

  final int id;
  final TidyShape shape;
  final int kind;

  /// Home position on the pile grid.
  final int pileCol;
  final int pileRow;
}

class TidySlot {
  const TidySlot({required this.id, required this.shape, required this.kind, required this.col, required this.row});

  final int id;
  final TidyShape shape;
  final int kind;
  final int col;
  final int row;

  bool fits(TidyItem item) => identical(item.shape, shape) && item.kind == kind;
}

class TidyLevel {
  const TidyLevel({required this.cols, required this.rows, required this.slots, required this.items});

  final int cols;
  final int rows;
  final List<TidySlot> slots;
  final List<TidyItem> items;
}

/// What most things of a level look like.
enum TidyTheme {
  mixed,
  flat,
  upright,
  chunky,

  /// Two shapes in many colours.
  twins;

  List<TidyShape> pick(SeededRng rng, List<TidyShape> known) {
    final liked = [
      for (final s in known)
        if (switch (this) {
          mixed || twins => true,
          flat => s.width > s.height,
          upright => s.height > s.width,
          chunky => s.cells.length > 2,
        })
          s,
    ];
    if (this == twins && liked.length > 2) return rng.sample(liked, 2);
    return liked.isEmpty ? known : liked;
  }
}

abstract final class TidyUpGenerator {
  static const shelfCols = 7;
  static const pileCols = 8;
  static const pileRows = 7;

  static int itemCount(int tier) => math.min(11, 3 + (tier * 7 / 29).round());
  static int shapeCount(int tier) => math.min(TidyShape.unlockOrder.length, 1 + (tier * 0.4).floor());
  static int kindCount(int tier) => math.min(kTidyKinds.length, 2 + tier ~/ 6);
  static int shelfRows(int tier) => tier < 10 ? 4 : 5;

  static TidyLevel generate(LevelConfig config) {
    final tier = config.tier;
    final rng = SeededRng(config.seed);
    final theme = config.vary(TidyTheme.values);
    // A tightly packed shelf can run out of room; then it starts again.
    for (var tries = 0; tries < 20; tries++) {
      final level = _pack(rng, tier, tries < 14 ? theme : TidyTheme.mixed);
      if (level.items.length == itemCount(tier)) return level;
    }
    return _pack(rng, 0, TidyTheme.mixed);
  }

  static TidyLevel _pack(SeededRng rng, int tier, TidyTheme theme) {
    final rows = shelfRows(tier);
    final shapes = TidyShape.unlockOrder.sublist(0, shapeCount(tier));
    final kinds = kindCount(tier);
    final liked = theme.pick(rng, shapes);
    final shelf = List.generate(rows, (_) => List.filled(shelfCols, false));
    final pile = List.generate(pileRows, (_) => List.filled(pileCols, false));
    final slots = <TidySlot>[];
    final items = <TidyItem>[];
    final want = itemCount(tier);
    var attempts = 0;
    while (items.length < want && attempts++ < 400) {
      // The newest shape is favoured so each unlock is actually seen.
      // When it gets tight, small things fill the gaps.
      final shape = attempts > 60
          ? rng.pick(shapes.sublist(0, math.min(3, shapes.length)))
          : rng.chance(0.35)
          ? (theme == TidyTheme.mixed ? shapes.last : rng.pick(shapes))
          : rng.pick(liked);
      final kind = rng.nextInt(kinds);
      final s = _place(rng, shelf, shape);
      if (s == null) continue;
      final p = _place(rng, pile, shape);
      if (p == null) continue;
      _mark(shelf, shape, s.$1, s.$2);
      _mark(pile, shape, p.$1, p.$2);
      final id = items.length;
      slots.add(TidySlot(id: id, shape: shape, kind: kind, col: s.$1, row: s.$2));
      items.add(TidyItem(id: id, shape: shape, kind: kind, pileCol: p.$1, pileRow: p.$2));
    }
    rng.shuffle(slots);
    return TidyLevel(cols: shelfCols, rows: rows, slots: slots, items: items);
  }

  static (int, int)? _place(SeededRng rng, List<List<bool>> grid, TidyShape shape) {
    final rows = grid.length;
    final cols = grid.first.length;
    final options = <(int, int)>[
      for (var r = 0; r <= rows - shape.height; r++)
        for (var c = 0; c <= cols - shape.width; c++)
          if (shape.cells.every((o) => !grid[r + o.$2][c + o.$1])) (c, r),
    ];
    return options.isEmpty ? null : rng.pick(options);
  }

  static void _mark(List<List<bool>> grid, TidyShape shape, int c, int r) {
    for (final o in shape.cells) {
      grid[r + o.$2][c + o.$1] = true;
    }
  }

  /// Gentle stars: a few misdrops still earn 3.
  static int stars(int misdrops, int items) => starsLowerBetter(misdrops, math.max(2, items ~/ 2), items * 2);

  static int score(int misdrops, int items) => math.max(10, items * 50 - misdrops * 10);
}

/// Pure placement rules.
class TidyLogic {
  TidyLogic(this.level);

  final TidyLevel level;

  /// itemId → slotId.
  final Map<int, int> placed = {};
  int misdrops = 0;

  bool isPlaced(int item) => placed.containsKey(item);
  bool slotFilled(int slot) => placed.containsValue(slot);
  bool get done => placed.length == level.items.length;
  double get progress => level.items.isEmpty ? 1 : placed.length / level.items.length;

  /// A free slot the item fits, if any.
  TidySlot? freeSlotFor(TidyItem item) {
    for (final s in level.slots) {
      if (s.fits(item) && !slotFilled(s.id)) return s;
    }
    return null;
  }

  /// Tries to drop [item] into [slot]; a wrong or full slot counts one misdrop.
  bool drop(TidyItem item, TidySlot? slot) {
    if (isPlaced(item.id)) return false;
    if (slot == null || !slot.fits(item) || slotFilled(slot.id)) {
      misdrops++;
      return false;
    }
    placed[item.id] = slot.id;
    return true;
  }
}
