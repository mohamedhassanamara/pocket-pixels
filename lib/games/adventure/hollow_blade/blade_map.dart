import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_rooms.dart';

enum DoorKind { open, locked, shut, cracked }

class Door {
  Door(this.kind, this.a, this.b, {required this.vertical}) : isOpen = kind == DoorKind.open;

  final DoorKind kind;

  /// Rooms on both sides; a is left of or above b.
  final BladeRoom a;
  final BladeRoom b;
  final bool vertical;
  bool isOpen;

  /// The room that must be solved to open a shut door.
  BladeRoom? guard;

  BladeRoom other(BladeRoom r) => identical(r, a) ? b : a;
}

/// Directions: 0 up, 1 right, 2 down, 3 left.
const List<(int, int)> kDirs = [(0, -1), (1, 0), (0, 1), (-1, 0)];

class BladeRoom {
  BladeRoom(this.letter, this.cx, this.cy) {
    reset();
  }

  final String letter;
  final int cx;
  final int cy;
  final List<Door?> doors = [null, null, null, null];

  /// 15 by 13 tiles including the walls.
  late List<List<String>> tiles;
  bool solved = false;
  bool seen = false;

  /// Glyphs already taken or beaten; they do not come back.
  bool cleared = false;
  bool keyTaken = false;
  final Set<(int, int)> lit = {};
  final Set<(int, int)> taken = {};

  /// Spikes added by the Master Quest.
  final Set<(int, int)> spikes = {};

  static const int w = BladeRooms.width + 2;
  static const int h = BladeRooms.height + 2;

  /// Middle of the wall in a direction.
  static (int, int) gate(int dir) => switch (dir) {
    0 => (w ~/ 2, 0),
    1 => (w - 1, h ~/ 2),
    2 => (w ~/ 2, h - 1),
    _ => (0, h ~/ 2),
  };

  /// Builds the tiles anew: pots, blocks and rocks return.
  void reset() {
    final rows = BladeRooms.all[letter]!;
    tiles = [
      List.filled(w, '#'),
      for (final r in rows) ['#', ...r.padRight(BladeRooms.width, '.').split(''), '#'],
      List.filled(w, '#'),
    ];
    if (!solved) lit.clear();
    for (final (x, y) in taken) {
      tiles[y][x] = '.';
    }
    for (final (x, y) in spikes) {
      tiles[y][x] = '^';
    }
  }

  /// Puts up to [count] spikes on free floor. Each keeps a ring of plain floor
  /// around it and stays off the lines between the doors, so there is always a
  /// way around it, whatever the room.
  void addSpikes(SeededRng rng, int count) {
    final spots = [
      for (var y = 2; y < h - 2; y++)
        for (var x = 2; x < w - 2; x++)
          if ((x - w ~/ 2).abs() > 1 && (y - h ~/ 2).abs() > 1 && _plain(x, y)) (x, y),
    ];
    rng.shuffle(spots);
    for (final (x, y) in spots) {
      if (spikes.length == count) break;
      if (spikes.every((s) => (s.$1 - x).abs() > 2 || (s.$2 - y).abs() > 2)) spikes.add((x, y));
    }
    reset();
  }

  bool _plain(int x, int y) {
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (tiles[y + dy][x + dx] != '.') return false;
      }
    }
    return true;
  }

  bool has(String glyphs) => tiles.any((r) => r.any(glyphs.contains));

  List<(int, int)> find(String glyphs) => [
    for (var y = 0; y < h; y++)
      for (var x = 0; x < w; x++)
        if (glyphs.contains(tiles[y][x])) (x, y),
  ];

  /// Puzzles of this room; without any, its creatures must be beaten.
  bool get isPuzzle => BladeRooms.all[letter]!.any((r) => r.contains(RegExp('[Tsmh]')));
}

/// A wing: rooms on a grid, joined by doors.
class BladeMap {
  /// [spikes] is how many a Master wing adds per room, [seed] where they go.
  BladeMap(List<String> layout, {int spikes = 0, int seed = 0}) {
    final cells = <(int, int), BladeRoom>{};
    for (var y = 0; y < layout.length; y += 2) {
      for (var x = 0; x < layout[y].length; x += 2) {
        final g = layout[y][x];
        if (BladeRooms.all.containsKey(g)) cells[(x ~/ 2, y ~/ 2)] = BladeRoom(g, x ~/ 2, y ~/ 2);
      }
    }
    rooms = cells.values.toList();
    void join((int, int) from, int dir, String g) {
      final a = cells[from];
      final b = cells[(from.$1 + kDirs[dir].$1, from.$2 + kDirs[dir].$2)];
      final kind = switch (g) {
        '-' || '|' => DoorKind.open,
        '=' || '"' => DoorKind.locked,
        '!' || ':' => DoorKind.shut,
        '%' || r'$' => DoorKind.cracked,
        _ => null,
      };
      if (kind == null || a == null || b == null) return;
      final d = Door(kind, a, b, vertical: dir == 2);
      doors.add(d);
      a.doors[dir] = d;
      b.doors[(dir + 2) % 4] = d;
    }

    for (final (x, y) in cells.keys) {
      final row = layout[y * 2];
      if (x * 2 + 1 < row.length) join((x, y), 1, row[x * 2 + 1]);
      if (y * 2 + 1 < layout.length && x * 2 < layout[y * 2 + 1].length) join((x, y), 2, layout[y * 2 + 1][x * 2]);
    }
    start = rooms.firstWhere((r) => r.letter == 'S');
    // A shut door listens to the room on the start's side.
    final order = <BladeRoom>[start];
    for (var i = 0; i < order.length; i++) {
      for (final d in order[i].doors) {
        if (d == null) continue;
        d.guard ??= order[i];
        if (!order.contains(d.other(order[i]))) order.add(d.other(order[i]));
      }
    }
    fromStart = order;
    for (final (i, r) in order.indexed) {
      // Places of rest, the boss and block puzzles stay as they are.
      if (spikes > 0 && !'SPZ'.contains(r.letter) && !r.has('B')) r.addSpikes(SeededRng(seed * 131 + i), spikes);
    }
    shards = [
      for (final r in fromStart)
        for (final (x, y) in r.find('*')) (r, x, y),
    ];
  }

  late final List<BladeRoom> rooms;
  final List<Door> doors = [];
  late final BladeRoom start;

  /// Rooms in the order they are found.
  late final List<BladeRoom> fromStart;

  /// Every shard as room and tile.
  late final List<(BladeRoom, int, int)> shards;
}
