import 'package:pocket_pixels/games/game_contract.dart';

enum FoeKind {
  /// Slow puddle: acts every other turn.
  blob('Blob', every: 2, moves: true),

  /// Grumpy mushroom: never moves, bonks anyone who stands next to it.
  grumpcap('Grumpcap', every: 1, moves: false),

  /// Quick dust bunny: acts every turn.
  bunny('Dust Bunny', every: 1, moves: true),

  /// Sturdy rock fellow: acts every other turn.
  pebblin('Pebblin', every: 2, moves: true);

  FoeKind(this.label, {required this.every, required this.moves});

  final String label;
  final int every;
  final bool moves;

  int hpAt(double d) => switch (this) {
    blob => 5 + (d * 3).round(),
    grumpcap => 6 + (d * 4).round(),
    bunny => 3 + (d * 3).round(),
    pebblin => 9 + (d * 5).round(),
  };

  int atkAt(double d) => switch (this) {
    blob => 2 + (d * 3).round(),
    grumpcap => 3 + (d * 3).round(),
    bunny => 2 + (d * 2).round(),
    pebblin => 3 + (d * 3).round(),
  };
}

class FoeSpec {
  const FoeSpec(this.kind, this.cell, this.hp, this.atk);

  final FoeKind kind;
  final int cell;
  final int hp;
  final int atk;
}

/// One generated floor. Cells are row-major indices in a [size] x [size] grid;
/// the outside of the grid is solid.
class DungeonLevel {
  const DungeonLevel({
    required this.size,
    required this.walls,
    required this.start,
    required this.stairs,
    required this.doors,
    required this.keys,
    required this.traps,
    required this.snacks,
    required this.foes,
    required this.par,
    this.goldKey,
    this.needAllFoes = false,
  });

  final int size;
  final List<bool> walls;
  final int start;
  final int stairs;

  /// Locked doors. Any iron key opens any one door.
  final Set<int> doors;
  final Set<int> keys;
  final Set<int> traps;
  final Set<int> snacks;
  final List<FoeSpec> foes;

  /// Where the gold key lies, when the stairs are locked.
  final int? goldKey;

  /// The stairs stay shut until every foe has gone poof.
  final bool needAllFoes;

  /// Turn target for the third star.
  final int par;

  int get cells => size * size;

  /// Neighbour of [i] in [dir] (0 up, 1 right, 2 down, 3 left), or -1 when it
  /// is outside or a wall.
  int step(int i, int dir) {
    final j = gridStep(size, i, dir);
    return j < 0 || walls[j] ? -1 : j;
  }

  bool adjacent(int a, int b) {
    final dx = (a % size - b % size).abs();
    final dy = (a ~/ size - b ~/ size).abs();
    return dx + dy == 1;
  }

  /// Fewest steps from start to stairs with all keys collected in a legal
  /// order, ignoring foes and spikes. Null if the stairs cannot be reached.
  int? shortestRoute() {
    final keyList = keys.toList();
    final doorList = doors.toList();
    final doorBit = keyList.length;
    final goldBit = doorBit + doorList.length;
    var frontier = <(int, int)>[(start, 0)];
    final seen = <int>{start};
    for (var depth = 0; frontier.isNotEmpty; depth++) {
      final next = <(int, int)>[];
      for (final (cell, mask) in frontier) {
        if (cell == stairs && (goldKey == null || mask >> goldBit & 1 == 1)) return depth;
        for (var d = 0; d < 4; d++) {
          final to = step(cell, d);
          if (to < 0) continue;
          var m = mask;
          final di = doorList.indexOf(to);
          if (di >= 0 && m >> (doorBit + di) & 1 == 0) {
            if (_bits(m, 0, doorBit) <= _bits(m, doorBit, goldBit)) continue;
            m |= 1 << (doorBit + di);
          }
          final ki = keyList.indexOf(to);
          if (ki >= 0) m |= 1 << ki;
          if (to == goldKey) m |= 1 << goldBit;
          if (seen.add(m * cells + to)) next.add((to, m));
        }
      }
      frontier = next;
    }
    return null;
  }

  static int _bits(int mask, int from, int to) {
    var n = 0;
    for (var i = from; i < to; i++) {
      n += mask >> i & 1;
    }
    return n;
  }
}

int gridStep(int size, int i, int dir) {
  final x = i % size;
  final y = i ~/ size;
  return switch (dir) {
    0 => y > 0 ? i - size : -1,
    1 => x < size - 1 ? i + 1 : -1,
    2 => y < size - 1 ? i + size : -1,
    _ => x > 0 ? i - 1 : -1,
  };
}

/// What a floor contains, by difficulty.
class DungeonPlan {
  DungeonPlan(LevelConfig c)
    : tier = (c.difficulty * 29).round(),
      difficulty = c.difficulty,
      _missionKey = c.mission?['key'],
      _missionFoes = c.mission?['foes'];

  /// Difficulty as a level index 0..29.
  final int tier;
  final double difficulty;
  final int? _missionKey;
  final int? _missionFoes;

  int get size => 7 + (tier ~/ 6).clamp(0, 4);
  int get maxRooms => tier < 3 ? 2 : 3 + tier ~/ 8;
  int get doors => tier < 2 ? 0 : (tier < 12 ? 1 : (tier < 24 ? 2 : 3));
  int get foes => tier < 2 ? 1 : 2 + tier ~/ 5;
  int get traps => tier < 3 ? 0 : 1 + tier ~/ 4;
  int get snacks => 1 + tier ~/ 10;
  int get pillars => 1 + tier ~/ 6;

  /// Some floors lock the stairs; every tenth wants all foes gone.
  bool get goldKey => _missionKey != null ? _missionKey == 1 : (tier % 10 == 4 || (tier >= 12 && tier % 5 == 2));
  bool get allFoes => _missionFoes != null ? _missionFoes == 1 : tier % 10 == 9;

  List<FoeKind> get kinds => [
    FoeKind.blob,
    if (tier >= 4) FoeKind.grumpcap,
    if (tier >= 8) FoeKind.bunny,
    if (tier >= 14) FoeKind.pebblin,
  ];

  /// The newest kind always shows up on the floors that introduce it.
  FoeKind? get featured => switch (tier) {
    4 || 5 => FoeKind.grumpcap,
    8 || 9 => FoeKind.bunny,
    14 || 15 => FoeKind.pebblin,
    _ => null,
  };
}
