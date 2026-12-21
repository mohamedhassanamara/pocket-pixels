import 'dart:collection';

import 'package:pocket_pixels/games/rune_gate/rune_gate_logic.dart';

/// Breadth-first search over whole positions, used by tests to prove that
/// every level can be solved and to find the fewest moves.
abstract final class RuneSolver {
  static const _bits = 7;

  /// Packs a position into one int. Stones of the same kind are swappable.
  static int key(RuneLevel l, RuneState s) {
    final codes = [for (var i = 0; i < s.stones.length; i++) l.stoneKinds[i].index << _bits | s.stones[i]]..sort();
    var k = s.hero;
    for (final c in codes) {
      k = k << _bits | (c & 127);
    }
    return (k << l.turners.length | s.turned) << 3 | s.levers;
  }

  /// The shortest list of directions to walk through the gate, or null.
  static List<int>? solve(RuneLevel l, {int maxStates = 2000000}) {
    assert(l.cells <= 128 && l.stoneKinds.length <= 5, 'position does not fit the key');
    final start = l.initial;
    final from = HashMap<int, (int, int)>();
    final startKey = key(l, start);
    from[startKey] = (-1, -1);
    var frontier = [start];
    while (frontier.isNotEmpty && from.length < maxStates) {
      final next = <RuneState>[];
      for (final s in frontier) {
        final sk = key(l, s);
        for (var d = 0; d < 4; d++) {
          final (n, move) = RuneRules.move(l, s, d);
          if (move == RuneMove.blocked) continue;
          final nk = key(l, n);
          if (from.containsKey(nk)) continue;
          from[nk] = (sk, d);
          if (move == RuneMove.through) return _path(from, nk);
          next.add(n);
        }
      }
      frontier = next;
    }
    return null;
  }

  static List<int> _path(Map<int, (int, int)> from, int end) {
    final out = <int>[];
    for (var k = end; ;) {
      final (prev, dir) = from[k]!;
      if (dir < 0) return out.reversed.toList();
      out.add(dir);
      k = prev;
    }
  }
}
