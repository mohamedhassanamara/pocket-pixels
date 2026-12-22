import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_generator.dart';

/// Pipe openings are bits: north 1, east 2, south 4, west 8.
abstract final class PipeMask {
  static const ns = 5;
  static const ew = 10;
  static const all = 15;

  static int bit(int dir) => 1 << (dir & 3);

  /// [mask] after [turns] quarter turns clockwise.
  static int rotate(int mask, int turns) {
    final t = turns & 3;
    return ((mask << t) | (mask >> (4 - t))) & all;
  }

  static int openings(int mask) => (mask & 1) + (mask >> 1 & 1) + (mask >> 2 & 1) + (mask >> 3 & 1);
  static bool isStraight(int mask) => mask == ns || mask == ew;
}

enum PipeKind { empty, pipe, bridge, source, outlet }

class PipeTile {
  const PipeTile({required this.kind, required this.mask, this.color = 0, this.bolted = false});

  final PipeKind kind;

  /// Openings in the generated solution.
  final int mask;

  /// Water colour (0 or 1) of a source, or the one an outlet needs.
  final int color;

  /// Cannot be turned; already the right way round.
  final bool bolted;
}

class PipeFlowLevel {
  const PipeFlowLevel({
    required this.size,
    required this.tiles,
    required this.start,
    required this.colors,
    this.reverse = false,
  });

  /// Whether taps turn the pipes the other way, against the clock.
  final bool reverse;

  final int size;
  final List<PipeTile> tiles;

  /// Quarter turns clockwise away from the solution, per tile.
  final List<int> start;
  final int colors;

  int get cells => size * size;

  /// Turns needed to get from [start] to the generated solution.
  int get par {
    var n = 0;
    for (var i = 0; i < cells; i++) {
      n += PipeFlowLogic.turnsLeft(tiles[i], start[i], reverse: reverse);
    }
    return n;
  }

  /// Neighbour of [i] in direction [dir] (0 north, clockwise), or -1.
  int neighbour(int i, int dir) => neighbourIn(size, i, dir);

  static int neighbourIn(int size, int i, int dir) => switch (dir & 3) {
    0 => i >= size ? i - size : -1,
    1 => i % size < size - 1 ? i + 1 : -1,
    2 => i < size * (size - 1) ? i + size : -1,
    _ => i % size > 0 ? i - 1 : -1,
  };
}

/// Where the water runs for one arrangement of the tiles.
class PipeWater {
  PipeWater._(int cells) : _water = List.filled(cells * 2, 0), depth = List.filled(cells, -1);

  /// Floods [level] from every source with the tiles turned by [turns].
  factory PipeWater.flow(PipeFlowLevel level, List<int> turns) {
    final result = PipeWater._(level.cells);
    for (var i = 0; i < level.cells; i++) {
      if (level.tiles[i].kind == PipeKind.source) result._flood(level, turns, i);
    }
    return result;
  }

  /// Colour bits per cell and channel. Only bridges use channel 1 (east-west).
  final List<int> _water;

  /// Steps from the nearest source, -1 when dry.
  final List<int> depth;

  /// Colour bits in cell [i]: 1, 2, or 3 when both waters mix.
  int at(int i, {int channel = 0}) => _water[i * 2 + channel];

  void _flood(PipeFlowLevel level, List<int> turns, int source) {
    final bit = 1 << level.tiles[source].color;
    final queue = <int>[source * 2];
    final steps = <int>[0];
    _water[source * 2] |= bit;
    for (var head = 0; head < queue.length; head++) {
      final cell = queue[head] ~/ 2;
      final step = steps[head];
      if (depth[cell] < 0 || step < depth[cell]) depth[cell] = step;
      final open = _openings(level, turns, cell, queue[head] % 2);
      for (var dir = 0; dir < 4; dir++) {
        if (open & PipeMask.bit(dir) == 0) continue;
        final next = level.neighbour(cell, dir);
        if (next < 0) continue;
        final channel = level.tiles[next].kind == PipeKind.bridge && dir.isOdd ? 1 : 0;
        if (_openings(level, turns, next, channel) & PipeMask.bit(dir + 2) == 0) continue;
        if (at(next, channel: channel) & bit != 0) continue;
        _water[next * 2 + channel] |= bit;
        queue.add(next * 2 + channel);
        steps.add(step + 1);
      }
    }
  }

  static int _openings(PipeFlowLevel level, List<int> turns, int cell, int channel) {
    final tile = level.tiles[cell];
    if (tile.kind == PipeKind.bridge) return channel == 0 ? PipeMask.ns : PipeMask.ew;
    return PipeMask.rotate(tile.mask, turns[cell]);
  }

  /// An outlet is happy only with pure water of its own colour.
  bool watered(PipeFlowLevel level, int i) => at(i) == 1 << level.tiles[i].color;
}

enum PipeTap { ignored, bolted, turned, solved }

/// Pure rules and state of one level.
class PipeFlowLogic {
  PipeFlowLogic(this.level)
    : turns = [...level.start],
      bolted = [for (final t in level.tiles) t.bolted],
      water = PipeWater.flow(level, level.start);

  factory PipeFlowLogic.forConfig(LevelConfig config) => PipeFlowLogic(PipeFlowGenerator.generate(config));

  /// Turns added to the count for each hint.
  static const hintCost = 5;

  final PipeFlowLevel level;
  final List<int> turns;
  final List<bool> bolted;
  PipeWater water;

  /// Quarter turns made, plus [hintCost] per hint.
  int moves = 0;
  int hints = 0;

  late final List<int> outlets = [
    for (var i = 0; i < level.cells; i++)
      if (level.tiles[i].kind == PipeKind.outlet) i,
  ];

  int get wateredCount => outlets.where((i) => water.watered(level, i)).length;
  bool get solved => wateredCount == outlets.length;
  double get progress => wateredCount / outlets.length;

  int maskAt(int i) => PipeMask.rotate(level.tiles[i].mask, turns[i]);

  static int turnsLeft(PipeTile tile, int turned, {bool reverse = false}) =>
      PipeMask.isStraight(tile.mask) ? turned % 2 : (reverse ? turned % 4 : (4 - turned) % 4);

  PipeTap tap(int i) {
    if (i < 0 || i >= level.cells || solved || level.tiles[i].kind == PipeKind.empty) return PipeTap.ignored;
    if (bolted[i]) return PipeTap.bolted;
    turns[i] = (turns[i] + (level.reverse ? 3 : 1)) % 4;
    moves++;
    water = PipeWater.flow(level, turns);
    return solved ? PipeTap.solved : PipeTap.turned;
  }

  /// Turns one wrong tile the right way and bolts it. Returns it, or -1.
  /// Asking often enough always solves the level.
  int hint() {
    if (solved) return -1;
    final solution = PipeWater.flow(level, List.filled(level.cells, 0));
    var best = -1;
    for (var i = 0; i < level.cells; i++) {
      if (bolted[i] || turnsLeft(level.tiles[i], turns[i]) == 0) continue;
      if (best < 0 || solution.depth[i] < solution.depth[best]) best = i;
    }
    if (best < 0) return -1;
    turns[best] = 0;
    bolted[best] = true;
    hints++;
    moves += hintCost;
    water = PipeWater.flow(level, turns);
    return best;
  }

  /// [tight] lowers the limits in later Worlds, never below the par.
  static int threeStars(int par, {double tight = 1}) => math.max(par + 1, (((par * 1.5).ceil() + 3) * tight).ceil());
  static int twoStars(int par, {double tight = 1}) => (((par * 2.5).ceil() + 6) * tight).ceil();

  static int stars(int moves, int par, {double tight = 1}) =>
      starsLowerBetter(moves, threeStars(par, tight: tight), twoStars(par, tight: tight));

  static int score(int moves, int par, Duration time) =>
      (par * 20 - (moves - par) * 5 - time.inSeconds + 100).clamp(10, 99999);
}

/// Shuffles a solved network by turning its free tiles.
List<int> scramblePipes(SeededRng rng, List<PipeTile> tiles) => [
  for (final t in tiles)
    if (t.bolted || !rng.chance(0.85)) 0 else if (PipeMask.isStraight(t.mask)) 1 else rng.range(1, 3),
];
