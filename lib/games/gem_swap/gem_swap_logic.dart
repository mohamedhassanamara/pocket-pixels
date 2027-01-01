import 'dart:math' as math;

import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_bot.dart';

const int kGemSide = 8;
const int _cells = kGemSide * kGemSide;

class Gem {
  Gem(this.kind, {this.burst = false});

  /// An acorn: it never matches and wants to reach the bottom row.
  Gem.acorn() : kind = acornKind, burst = false;

  static const acornKind = 9;

  int kind;

  /// Made by matching four or more; clears the gems around it when matched.
  bool burst;

  /// Where it is drawn, in cells away from its place. Always moves to zero.
  double ox = 0;
  double oy = 0;

  bool get isAcorn => kind == acornKind;
}

/// What a level asks for. Counts of zero are not part of the goal.
class GemLevel {
  const GemLevel({
    required this.board,
    required this.ice,
    required this.kinds,
    required this.moves,
    required this.colors,
    required this.acorns,
    required this.seed,
  });

  /// Gem kinds row by row, [Gem.acornKind] for acorns.
  final List<int> board;
  final List<bool> ice;
  final int kinds;
  final int moves;

  /// Gem kind to number wanted.
  final Map<int, int> colors;
  final int acorns;
  final int seed;

  int get iceCount => ice.where((i) => i).length;

  GemLevel withMoves(int moves, {int? seed}) => GemLevel(
    board: board,
    ice: ice,
    kinds: kinds,
    moves: moves,
    colors: colors,
    acorns: acorns,
    seed: seed ?? this.seed,
  );
}

/// Where the ice lies.
enum IceField {
  patches,
  frame,
  diamond,
  columns,
  rows,
  checker,
  floor,
  cross;

  /// How early the cell [x] columns from the edge (0..3) in row [y] freezes;
  /// lower comes first, ties are drawn.
  int order(int x, int y) => switch (this) {
    patches => 0,
    frame => math.min(x, math.min(y, kGemSide - 1 - y)),
    diamond => 3 - x + (y - 3.5).abs().floor(),
    columns => x.isOdd ? 0 : 1,
    rows => y.isOdd ? 0 : 1,
    checker => (x + y).isEven ? 0 : 1,
    floor => kGemSide - 1 - y,
    cross => math.min(3 - x, (y - 3.5).abs().floor()),
  };
}

abstract final class GemSwapGenerator {
  static GemLevel generate(LevelConfig c) {
    final rng = SeededRng(c.seed);
    final i = c.levelIndex.abs();
    final tier = c.tier;
    // Goals take turns; from level 16 two are combined.
    final wants = {i % 3, if (tier >= 15) (i + 1 + i ~/ 3 % 2) % 3};
    // Six colours make acorns drag on, so boards with acorns keep five.
    final kinds = tier < 18 || wants.contains(2) ? 5 : 6;
    final light = kinds == 6 ? 0.8 : 1.0;
    final colors = <int, int>{};
    if (wants.contains(0)) {
      final n = tier < 6 ? 1 : 2;
      for (final k in rng.sample([for (var k = 0; k < kinds; k++) k], n)) {
        colors[k] = (c.lerp(n == 1 ? 24 : 22, 40) * light / (wants.length > 1 ? 1.4 : 1)).round();
      }
    }
    final ice = List.filled(_cells, false);
    if (wants.contains(1)) {
      _freeze(ice, rng, c.vary(IceField.values), (c.lerp(12, 28) * light / (wants.length > 1 ? 1.4 : 1)).round());
    }
    final acorns = wants.contains(2) ? (tier < 15 ? 2 : 3) : 0;
    final board = _board(rng, kinds, rng.sample([for (var x = 1; x < kGemSide - 1; x++) x], acorns));
    final level = GemLevel(
      board: board,
      ice: ice,
      kinds: kinds,
      moves: 1000,
      colors: colors,
      acorns: acorns,
      seed: rng.nextInt(1 << 30),
    );
    // The bot plays it first; the limit comes from what it needed.
    final moves = GemBot.limit(level, c.difficulty) * (c.has(LevelModifier.swift) ? 0.88 : 1);
    return level.withMoves(moves.round());
  }

  /// Ice in mirrored patches, away from the corners where matches are rare.
  static void _freeze(List<bool> ice, SeededRng rng, IceField field, int count) {
    final cells = [
      for (var y = 1; y < kGemSide; y++)
        for (var x = 0; x < kGemSide ~/ 2; x++)
          if (x > 0 || y < kGemSide - 1) (x: x, y: y, rank: field.order(x, y) * 100 + rng.nextInt(100)),
    ]..sort((a, b) => a.rank - b.rank);
    var n = 0;
    for (final (:x, :y, rank: _) in cells) {
      if (n >= count) break;
      ice[y * kGemSide + x] = true;
      ice[y * kGemSide + kGemSide - 1 - x] = true;
      n += 2;
    }
  }

  static List<int> _board(SeededRng rng, int kinds, List<int> acornColumns) {
    while (true) {
      final b = List.filled(_cells, -1);
      for (final x in acornColumns) {
        b[x] = Gem.acornKind;
      }
      for (var i = 0; i < _cells; i++) {
        if (b[i] == Gem.acornKind) continue;
        do {
          b[i] = rng.nextInt(kinds);
        } while (GemRules.matchAt(b, i));
      }
      if (GemRules.moves(b).isNotEmpty) return b;
    }
  }
}

/// Pure rules on a list of kinds.
abstract final class GemRules {
  /// Whether [i] is part of a run of three or more.
  static bool matchAt(List<int> b, int i) {
    final k = b[i];
    if (k < 0 || k == Gem.acornKind) return false;
    final x = i % kGemSide;
    final y = i ~/ kGemSide;
    var h = 1;
    for (var n = x - 1; n >= 0 && b[y * kGemSide + n] == k; n--) {
      h++;
    }
    for (var n = x + 1; n < kGemSide && b[y * kGemSide + n] == k; n++) {
      h++;
    }
    if (h >= 3) return true;
    var v = 1;
    for (var n = y - 1; n >= 0 && b[n * kGemSide + x] == k; n--) {
      v++;
    }
    for (var n = y + 1; n < kGemSide && b[n * kGemSide + x] == k; n++) {
      v++;
    }
    return v >= 3;
  }

  /// Every swap that makes a match, as (from, to).
  static List<(int, int)> moves(List<int> b) {
    final out = <(int, int)>[];
    for (var i = 0; i < _cells; i++) {
      for (final j in _later(i)) {
        if (b[i] == b[j]) continue;
        final t = b[i];
        b[i] = b[j];
        b[j] = t;
        if (matchAt(b, i) || matchAt(b, j)) out.add((i, j));
        b[j] = b[i];
        b[i] = t;
      }
    }
    return out;
  }

  static List<int> _later(int i) => [if (i % kGemSide < kGemSide - 1) i + 1, if (i + kGemSide < _cells) i + kGemSide];

  static bool adjacent(int a, int b) =>
      (a - b).abs() == kGemSide || ((a - b).abs() == 1 && a ~/ kGemSide == b ~/ kGemSide);
}

enum GemPhase { idle, swapping, back, clearing, falling, won, lost }

enum GemEvent { none, badSwap, cleared, landed, reshuffled, won, lost }

/// The running board. [update] moves gems and works through matches; the
/// player can only swap while [phase] is idle.
class GemBoard {
  GemBoard(this.level)
    : cells = [
        for (final k in level.board)
          if (k == Gem.acornKind) Gem.acorn() else Gem(k),
      ],
      ice = List.of(level.ice),
      movesLeft = level.moves,
      left = Map.of(level.colors),
      _rng = SeededRng(level.seed);

  final GemLevel level;
  final List<Gem?> cells;
  final List<bool> ice;
  final Map<int, int> left;
  final SeededRng _rng;
  int movesLeft;
  int acornsHome = 0;
  int score = 0;
  int chain = 0;
  GemPhase phase = GemPhase.idle;

  /// Cells popping right now, and how far along (0..1).
  Set<int> clearing = {};
  double clearT = 0;
  (int, int)? _swap;

  static const swapSpeed = 7.0;
  static const clearTime = 0.22;

  int get iceLeft => ice.where((i) => i).length;
  bool get goalMet => iceLeft == 0 && acornsHome == level.acorns && left.values.every((v) => v == 0);
  List<int> get kinds => [for (final g in cells) g?.kind ?? -1];

  /// 0..1 over all parts of the goal.
  double get progress {
    var done = 0.0;
    var all = 0.0;
    for (final MapEntry(:key, :value) in level.colors.entries) {
      all += value;
      done += value - left[key]!;
    }
    all += level.iceCount + level.acorns * 6;
    done += level.iceCount - iceLeft + acornsHome * 6;
    return all == 0 ? 1 : done / all;
  }

  bool swap(int a, int b) {
    if (phase != GemPhase.idle || !GemRules.adjacent(a, b)) return false;
    final ga = cells[a]!;
    final gb = cells[b]!;
    cells[a] = gb;
    cells[b] = ga;
    final dx = (b % kGemSide - a % kGemSide).toDouble();
    final dy = (b ~/ kGemSide - a ~/ kGemSide).toDouble();
    ga
      ..ox = -dx
      ..oy = -dy;
    gb
      ..ox = dx
      ..oy = dy;
    _swap = (a, b);
    phase = GemPhase.swapping;
    return true;
  }

  GemEvent update(double dt) {
    switch (phase) {
      case GemPhase.idle || GemPhase.won || GemPhase.lost:
        return GemEvent.none;
      case GemPhase.swapping || GemPhase.back:
        if (_settle(dt * swapSpeed)) return GemEvent.none;
        if (phase == GemPhase.back) {
          phase = GemPhase.idle;
          return GemEvent.none;
        }
        final (a, b) = _swap!;
        final k = kinds;
        if (!GemRules.matchAt(k, a) && !GemRules.matchAt(k, b)) {
          phase = GemPhase.idle;
          swap(a, b);
          phase = GemPhase.back;
          return GemEvent.badSwap;
        }
        movesLeft--;
        chain = 0;
        return _mark();
      case GemPhase.clearing:
        clearT += dt / clearTime;
        if (clearT < 1) return GemEvent.none;
        _collapse();
        return GemEvent.none;
      case GemPhase.falling:
        _fall += dt * 34;
        if (_settle(dt * (3 + _fall))) return GemEvent.none;
        if (_acornsOut()) {
          _collapse();
          return GemEvent.landed;
        }
        return _mark();
    }
  }

  double _fall = 0;

  /// Moves every gem towards its place; true while something still moves.
  bool _settle(double step) {
    var moving = false;
    for (final g in cells) {
      if (g == null) continue;
      g
        ..ox = _toZero(g.ox, step)
        ..oy = _toZero(g.oy, step);
      if (g.ox != 0 || g.oy != 0) moving = true;
    }
    return moving;
  }

  static double _toZero(double v, double step) => v > 0 ? math.max(0, v - step) : math.min(0, v + step);

  /// Finds matches after gems came to rest and starts clearing them, or ends
  /// the turn when there are none.
  GemEvent _mark() {
    final k = kinds;
    final hit = <int>{
      for (var i = 0; i < _cells; i++)
        if (GemRules.matchAt(k, i)) i,
    };
    if (hit.isEmpty) return _endTurn();
    chain++;
    // A group of four or more leaves a burst gem behind.
    final keep = <int>{};
    final seen = <int>{};
    for (final i in hit) {
      if (seen.contains(i)) continue;
      final group = <int>[i];
      seen.add(i);
      for (var n = 0; n < group.length; n++) {
        for (final j in _around(group[n])) {
          if (hit.contains(j) && k[j] == k[i] && seen.add(j)) group.add(j);
        }
      }
      if (group.length < 4) continue;
      final (a, b) = _swap ?? (-1, -1);
      final spot = group.contains(b) ? b : (group.contains(a) ? a : group[group.length ~/ 2]);
      if (!cells[spot]!.burst) keep.add(spot);
    }
    final bursts = [
      for (final i in hit)
        if (cells[i]!.burst) i,
    ];
    while (bursts.isNotEmpty) {
      final i = bursts.removeLast();
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          final x = i % kGemSide + dx;
          final y = i ~/ kGemSide + dy;
          if (x < 0 || y < 0 || x >= kGemSide || y >= kGemSide) continue;
          final j = y * kGemSide + x;
          if (cells[j]!.isAcorn || !hit.add(j)) continue;
          if (cells[j]!.burst) bursts.add(j);
        }
      }
    }
    for (final i in hit) {
      final kind = k[i];
      if ((left[kind] ?? 0) > 0) left[kind] = left[kind]! - 1;
      ice[i] = false;
    }
    score += hit.length * 10 * chain;
    for (final i in keep) {
      cells[i]!.burst = true;
    }
    clearing = hit.difference(keep);
    clearT = 0;
    _swap = null;
    phase = GemPhase.clearing;
    return GemEvent.cleared;
  }

  static List<int> _around(int i) => [
    if (i % kGemSide > 0) i - 1,
    if (i % kGemSide < kGemSide - 1) i + 1,
    if (i >= kGemSide) i - kGemSide,
    if (i + kGemSide < _cells) i + kGemSide,
  ];

  /// Takes acorns off the bottom row.
  bool _acornsOut() {
    clearing = {
      for (var x = 0; x < kGemSide; x++)
        if (cells[_cells - kGemSide + x]!.isAcorn) _cells - kGemSide + x,
    };
    acornsHome += clearing.length;
    score += clearing.length * 100;
    return clearing.isNotEmpty;
  }

  void _collapse() {
    for (final i in clearing) {
      cells[i] = null;
    }
    clearing = {};
    for (var x = 0; x < kGemSide; x++) {
      var to = kGemSide - 1;
      for (var y = kGemSide - 1; y >= 0; y--) {
        final g = cells[y * kGemSide + x];
        if (g == null) continue;
        cells[y * kGemSide + x] = null;
        cells[to * kGemSide + x] = g;
        g.oy = (y - to).toDouble();
        to--;
      }
      final missing = to + 1;
      for (; to >= 0; to--) {
        cells[to * kGemSide + x] = Gem(_rng.nextInt(level.kinds))..oy = -missing.toDouble();
      }
    }
    _fall = 0;
    phase = GemPhase.falling;
  }

  GemEvent _endTurn() {
    if (goalMet) {
      phase = GemPhase.won;
      score += movesLeft * 50;
      return GemEvent.won;
    }
    if (movesLeft <= 0) {
      phase = GemPhase.lost;
      return GemEvent.lost;
    }
    phase = GemPhase.idle;
    if (GemRules.moves(kinds).isNotEmpty) return GemEvent.none;
    _reshuffle();
    return GemEvent.reshuffled;
  }

  /// Mixes the gems, not the acorns, until the board rests and has a move.
  void _reshuffle() {
    final spots = [
      for (var i = 0; i < _cells; i++)
        if (!cells[i]!.isAcorn) i,
    ];
    final gems = [for (final i in spots) cells[i]!];
    for (var n = 0; ; n++) {
      // Should the mix of colours be hopeless, recolour a few.
      if (n > 1500) gems[_rng.nextInt(gems.length)].kind = _rng.nextInt(level.kinds);
      _rng.shuffle(gems);
      for (final (n, i) in spots.indexed) {
        cells[i] = gems[n];
      }
      final k = kinds;
      if (spots.any((i) => GemRules.matchAt(k, i)) || GemRules.moves(k).isEmpty) continue;
      break;
    }
  }

  @visibleForTesting
  void reshuffleForTest() => _reshuffle();

  /// 3 stars with a quarter of the moves left, 2 with a tenth.
  int get stars => phase != GemPhase.won ? 0 : starsHigherBetter(movesLeft / level.moves, 0.25, 0.1);
}
