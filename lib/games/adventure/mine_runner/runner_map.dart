import 'dart:math' as math;

import 'package:pocket_pixels/games/adventure/mine_runner/runner_tracks.dart';

const double kMine = 12;

/// Rows of a map; the ground is row [kFloor].
const int kMineRows = 14;
const int kFloor = 12;
const double kFloorY = kFloor * kMine;

/// Feet height on each rail, top to bottom.
const List<double> kRailY = [kFloorY - 74, kFloorY - 37, kFloorY];

/// How a creature moves: its way towards the runner per pixel run, how far it
/// bobs up and down, and over how many pixels.
typedef CreatureWay = ({double way, double bob, double beat});

/// Moles, bats and rolling rocks. The big letters are those of the Master
/// Quest.
const Map<String, CreatureWay> kCreatures = {
  'm': (way: 0.16, bob: 0, beat: 1),
  'b': (way: 0, bob: 7, beat: 20),
  'o': (way: 0.55, bob: 0, beat: 1),
  'M': (way: 0.34, bob: 0, beat: 1),
  'B': (way: 0.12, bob: 9, beat: 15),
  'O': (way: 0.8, bob: 0, beat: 1),
};

/// A tunnel as columns, so that it can grow at its end.
class RunnerMap {
  RunnerMap();

  RunnerMap.of(String route) {
    route.split('').forEach(add);
    flat(16);
  }

  /// A copy with a life of its own. Columns are never changed in place, see
  /// [set], so both may use the same ones.
  RunnerMap.copy(RunnerMap o) {
    columns.addAll(o.columns);
    alive.addAll(o.alive);
    rail.addAll(o.rail);
    checks.addAll(o.checks);
    fossils.addAll(o.fossils);
    bossAt = o.bossAt;
  }

  final List<List<String>> columns = [];

  /// Whether a column holds a creature.
  final List<bool> alive = [];

  /// Whether a column belongs to a stretch of rails.
  final List<bool> rail = [];

  /// Checkpoints and the boss, as columns.
  final List<int> checks = [];
  int bossAt = -1;

  /// Fossils as column and row; rails count as rows 0 to 2.
  final List<(int, int)> fossils = [];

  int get length => columns.length;
  double get width => length * kMine;

  void flat(int n) {
    for (var i = 0; i < n; i++) {
      columns.add(List.generate(kMineRows, (y) => y >= kFloor ? '#' : '.'));
      rail.add(false);
      alive.add(false);
    }
  }

  void add(String piece) {
    if (piece == '|') {
      flat(3);
      checks.add(length);
      flat(5);
      return;
    }
    if (piece == 'Z') {
      flat(8);
      bossAt = length;
      return;
    }
    final rails = RunnerTracks.rails[piece];
    if (rails != null) {
      if (rail.isEmpty || !rail.last) flat(4);
      for (var x = 0; x < rails.first.length; x++) {
        columns.add([for (final r in rails) r[x]]);
        rail.add(true);
        alive.add(false);
        for (var y = 0; y < 3; y++) {
          if (rails[y][x] == 'S') fossils.add((length - 1, y));
        }
      }
      return;
    }
    final rows = RunnerTracks.tunnels[piece]!;
    if (rail.isNotEmpty && rail.last) flat(6);
    final top = kFloor + 1 - rows.length;
    for (var x = 0; x < rows.last.length; x++) {
      final c = List.filled(kMineRows, '.');
      for (var y = 0; y < rows.length; y++) {
        c[top + y] = rows[y][x];
        if (rows[y][x] == 'S') fossils.add((length, top + y));
      }
      c[kFloor + 1] = c[kFloor] == '#' ? '#' : '.';
      columns.add(c);
      rail.add(false);
      alive.add(c.any('mbo'.contains));
    }
  }

  bool isRail(int x) => x >= 0 && x < length && rail[x];
  String at(int x, int y) {
    if (y < 0 || x < 0) return y >= kFloor ? '#' : '.';
    if (x >= length) return y >= kFloor ? '#' : '.';
    final c = columns[x];
    return y < c.length ? c[y] : '.';
  }

  void set(int x, int y, String g) => columns[x] = List.of(columns[x])..[y] = g;

  bool solid(int x, int y) => at(x, y) == '#';

  /// Where a creature is while the runner is at [heroX]: creatures wake up
  /// when they come into view, so their way only depends on the runner's.
  static (double, double) creature(String kind, int tx, int ty, double heroX) {
    final x0 = (tx + 0.5) * kMine;
    final awake = math.max(0, heroX - (x0 - 150));
    final c = kCreatures[kind]!;
    final bob = c.bob == 0 ? 0 : math.sin(heroX / c.beat + tx) * c.bob;
    return (x0 - awake * c.way, (ty + 1) * kMine + bob);
  }
}
