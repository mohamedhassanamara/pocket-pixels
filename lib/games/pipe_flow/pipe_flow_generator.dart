import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_logic.dart';

/// How a network likes to grow.
enum PipeStyle {
  /// Some of everything.
  mixed(newest: 0.7, straight: 0),

  /// One long pipe winding over the board, few flowers.
  river(newest: 0.98, straight: 0),

  /// Long straight runs.
  grid(newest: 0.85, straight: 0.8),

  /// Branches everywhere, many flowers.
  bush(newest: 0.2, straight: 0),

  /// Straight main pipes with short side arms.
  comb(newest: 0.45, straight: 0.75);

  PipeStyle({required this.newest, required this.straight});

  /// Chances to go on from the newest pipe, and to keep its direction.
  final double newest;
  final double straight;
}

/// Beds of stone that the water has to get around.
enum PipeGround {
  open,
  pond,
  corners,
  islands,
  gate,
  slant;

  Set<int> stones(int size) {
    if (size < 5) return const {};
    final last = size - 1;
    final mid = size ~/ 2;
    int at(int r, int c) => r * size + c;
    return switch (this) {
      open => const {},
      pond => {
        for (final r in {(size - 1) ~/ 2, mid})
          for (final c in {(size - 1) ~/ 2, mid}) at(r, c),
      },
      corners => {at(0, 0), at(0, last), at(last, 0), at(last, last)},
      islands => {at(1, 1), at(1, last - 1), at(last - 1, 1), at(last - 1, last - 1)},
      gate => {at(mid, 0), at(mid, 1), at(mid, last), at(mid, last - 1)},
      slant => {for (var i = 1; i < last; i += 2) at(i, i)},
    };
  }
}

/// Grows a network from the source(s) until the board is full, then turns the
/// tiles at random. The grown network is always a solution.
abstract final class PipeFlowGenerator {
  static int sizeFor(int level) {
    if (level < 5) return 4;
    if (level < 11) return 5;
    if (level < 18) return 6;
    if (level < 25) return 7;
    return 8;
  }

  /// Crossing pipes from level 13, a second water colour from level 19.
  static int bridgesFor(int level) => level < 12 ? 0 : math.min(4, 1 + (level - 12) ~/ 5);
  static int colorsFor(int level) => level < 18 ? 1 : 2;

  /// Share of pipes bolted in place, so big boards stay under 5 minutes.
  static double boltedFor(int level) => switch (sizeFor(level)) {
    4 || 5 => 0,
    6 => 0.15,
    7 => 0.3,
    _ => 0.45,
  };

  static PipeFlowLevel generate(LevelConfig config) {
    final level = config.tier;
    final rng = SeededRng(config.seed);
    final style = config.vary(PipeStyle.values);
    final ground = config.vary(PipeGround.values, salt: 1);
    while (true) {
      final size = sizeFor(level);
      final colors = colorsFor(level);
      final net = _Network(rng, size, colors, bridgesFor(level), style, ground.stones(size))..grow();
      if (!net.isGood) continue;
      final tiles = net.tiles(math.max(0, boltedFor(level) - ground.stones(size).length / (size * size)));
      for (var tries = 0; tries < 20; tries++) {
        final start = scramblePipes(rng, tiles);
        final result = PipeFlowLevel(
          size: size,
          tiles: tiles,
          start: start,
          colors: colors,
          reverse: config.has(LevelModifier.reverse),
        );
        final logic = PipeFlowLogic(result);
        // Leave plenty to do: at most a third of the outlets may start wet.
        if (logic.wateredCount * 3 <= logic.outlets.length) return result;
      }
    }
  }
}

class _Network {
  _Network(this.rng, this.size, this.colors, this.wantedBridges, this.style, this.stones)
    : mask = List.filled(size * size, 0),
      came = List.filled(size * size, -1),
      owner = List.generate(size * size, (i) => stones.contains(i) ? _stone : -1),
      bridge = List.filled(size * size, false);

  static const _stone = -2;

  final PipeStyle style;
  final Set<int> stones;

  /// Direction in which the pipe reached each cell.
  final List<int> came;
  final SeededRng rng;
  final int size;
  final int colors;
  final int wantedBridges;
  final List<int> mask;
  final List<int> owner;
  final List<bool> bridge;
  final List<int> sources = [];
  int bridges = 0;

  int get cells => size * size;

  void grow() {
    // Sources stay off the edge and, with two colours, in opposite halves.
    for (var c = 0; c < colors; c++) {
      final half = size ~/ 2;
      final row = colors == 1 ? rng.range(1, size - 2) : (c == 0 ? rng.range(1, half - 1) : rng.range(half, size - 2));
      var s = row * size + rng.range(1, size - 2);
      while (stones.contains(s)) {
        s = row * size + rng.range(0, size - 1);
      }
      sources.add(s);
      owner[s] = c;
    }
    final tips = [
      for (final s in sources) [s],
    ];
    var color = 0;
    while (tips.any((t) => t.isNotEmpty)) {
      color = (color + 1) % colors;
      final mine = tips[color];
      if (mine.isEmpty) continue;
      // Mostly continue the newest pipe, sometimes branch off an older one.
      final from = rng.chance(style.newest) ? mine.last : rng.pick(mine);
      if (!_extend(from, color, mine)) mine.remove(from);
    }
  }

  bool _extend(int from, int color, List<int> tips) {
    if (bridge[from] || PipeMask.openings(mask[from]) >= 3) return false;
    final steps = <int>[];
    final jumps = <int>[];
    for (var dir = 0; dir < 4; dir++) {
      final next = PipeFlowLevel.neighbourIn(size, from, dir);
      if (next < 0) continue;
      if (owner[next] == _stone) continue;
      if (owner[next] < 0) {
        steps.add(dir);
      } else if (bridges < wantedBridges && _canCross(next, dir)) {
        jumps.add(dir);
      }
    }
    if (jumps.isNotEmpty) {
      final dir = rng.pick(jumps);
      final over = PipeFlowLevel.neighbourIn(size, from, dir);
      final to = PipeFlowLevel.neighbourIn(size, over, dir);
      mask[over] = PipeMask.all;
      bridge[over] = true;
      bridges++;
      _join(from, to, dir, color, tips);
      return true;
    }
    if (steps.isEmpty) return false;
    final ahead = came[from];
    final dir = steps.contains(ahead) && rng.chance(style.straight) ? ahead : rng.pick(steps);
    _join(from, PipeFlowLevel.neighbourIn(size, from, dir), dir, color, tips);
    return true;
  }

  /// A straight pipe lying across [dir] with a free cell behind it.
  bool _canCross(int cell, int dir) {
    if (bridge[cell] || sources.contains(cell)) return false;
    if (mask[cell] != (dir.isEven ? PipeMask.ew : PipeMask.ns)) return false;
    final behind = PipeFlowLevel.neighbourIn(size, cell, dir);
    return behind >= 0 && owner[behind] == -1;
  }

  void _join(int from, int to, int dir, int color, List<int> tips) {
    mask[from] |= PipeMask.bit(dir);
    mask[to] |= PipeMask.bit(dir + 2);
    owner[to] = color;
    came[to] = dir;
    tips.add(to);
  }

  bool get isGood {
    if (bridges < wantedBridges) return false;
    if (sources.any((s) => mask[s] == 0)) return false;
    if (owner.where((o) => o == -1).length > cells ~/ 16) return false;
    for (var c = 0; c < colors; c++) {
      if (owner.where((o) => o == c).length * colors * 3 < (cells - stones.length) * 2) return false;
      if (!_outlets.any((i) => owner[i] == c)) return false;
    }
    return _outlets.length >= 2;
  }

  Iterable<int> get _outlets => [
    for (var i = 0; i < cells; i++)
      if (!sources.contains(i) && PipeMask.openings(mask[i]) == 1) i,
  ];

  List<PipeTile> tiles(double boltedShare) {
    PipeKind kind(int i) {
      if (owner[i] < 0) return PipeKind.empty;
      if (bridge[i]) return PipeKind.bridge;
      if (sources.contains(i)) return PipeKind.source;
      return PipeMask.openings(mask[i]) == 1 ? PipeKind.outlet : PipeKind.pipe;
    }

    final free = [
      for (var i = 0; i < cells; i++)
        if (kind(i) == PipeKind.pipe || kind(i) == PipeKind.outlet) i,
    ];
    final bolted = rng.sample(free, (free.length * boltedShare).round()).toSet();
    return [
      for (var i = 0; i < cells; i++)
        PipeTile(
          kind: kind(i),
          mask: mask[i],
          color: owner[i] < 0 ? 0 : owner[i],
          bolted: !free.contains(i) || bolted.contains(i),
        ),
    ];
  }
}
