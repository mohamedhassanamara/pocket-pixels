import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_level.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_logic.dart';

/// A plain, careful player: hits what is next to it, lets walkers come to it,
/// fetches keys in order and eats when hungry. Never drinks a potion. The
/// generator uses it to throw away unfair floors.
abstract final class DashBot {
  static const maxTurns = 220;

  static DungeonDashLogic play(DungeonLevel level, DashStats stats) => _run(level, stats, []);

  /// The moves [play] makes, for replaying on screen.
  static List<int> moves(DungeonLevel level, DashStats stats) {
    final out = <int>[];
    _run(level, stats, out);
    return out;
  }

  static DungeonDashLogic _run(DungeonLevel level, DashStats stats, List<int> log) {
    final g = DungeonDashLogic(level, stats);
    var waits = 0;
    while (!g.over && g.turn < maxTurns) {
      var dir = _choose(g, canWait: waits < 3);
      if (dir == null) break;
      if (dir >= 0 && !g.canAct(dir)) dir = -1;
      waits = dir < 0 ? waits + 1 : 0;
      log.add(dir);
      g.act(dir);
    }
    return g;
  }

  /// A direction, -1 to wait, or null when there is nothing left to try.
  static int? _choose(DungeonDashLogic g, {required bool canWait}) {
    final l = g.level;
    int? hit;
    for (var d = 0; d < 4; d++) {
      final n = l.step(g.hero, d);
      final foe = n < 0 ? null : g.foeAt(n);
      if (foe == null) continue;
      // Leave a grumpcap alone unless it has to go.
      if (!foe.kind.moves && !l.needAllFoes && foe.hp > g.stats.atk) continue;
      if (hit == null || foe.hp < g.foeAt(l.step(g.hero, hit))!.hp) hit = d;
    }
    if (hit != null) return hit;
    final onSpikes = l.traps.contains(g.hero);
    if (canWait && !onSpikes) {
      // Someone is about to walk up: let them, and strike first.
      final dist = g.foeDistances();
      if (g.foes.any((f) => f.awake && f.kind.moves && dist[f.cell] == 2)) return -1;
    }
    final goals = <int>{};
    if (g.hp * 2 < g.stats.maxHp && g.snacks.isNotEmpty) {
      final d = _toward(g, g.snacks);
      if (d != null) return d;
    }
    goals.addAll(g.keysLeft);
    if (g.goldMissing) goals.add(l.goldKey!);
    if (g.stairsOpen) goals.add(l.stairs);
    if (l.needAllFoes) goals.addAll(g.foes.map((f) => f.cell));
    final fetch = _toward(g, goals.difference({if (g.keysLeft.isNotEmpty || g.goldMissing) l.stairs}));
    return fetch ?? _toward(g, goals);
  }

  /// First step of the cheapest walk to any of [goals].
  static int? _toward(DungeonDashLogic g, Set<int> goals) {
    final l = g.level;
    final cost = List.filled(l.cells, 1 << 20);
    final first = List.filled(l.cells, -1);
    final open = <int>{g.hero};
    cost[g.hero] = 0;
    while (open.isNotEmpty) {
      final c = open.reduce((a, b) => cost[a] <= cost[b] ? a : b);
      open.remove(c);
      if (goals.contains(c) && c != g.hero) return first[c];
      for (var d = 0; d < 4; d++) {
        final n = l.step(c, d);
        if (n < 0 || (g.doors.contains(n) && g.ironKeys == 0)) continue;
        var step = 1;
        if (l.traps.contains(n)) step += c == g.hero ? (g.spikesUp(n) ? 8 : 0) : 2;
        for (final f in g.foes) {
          if (f.cell == n) step += 12;
          if (l.adjacent(f.cell, n)) step += 3 * g.damageFrom(f);
        }
        if (cost[c] + step < cost[n]) {
          cost[n] = cost[c] + step;
          first[n] = c == g.hero ? d : first[c];
          open.add(n);
        }
      }
    }
    return null;
  }
}
