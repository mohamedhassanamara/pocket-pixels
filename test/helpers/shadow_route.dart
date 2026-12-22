import 'package:pocket_pixels/games/adventure/shadow_step/shadow_boss.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_map.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_rooms.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_sim.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_step_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

/// Steps the hero needs for one tile when it sneaks.
const int kSlice = 15;

/// Slices a lock may take.
const int kLockSlices = 16;

/// A search through space and time: where can the hero be after each slice
/// without anybody ever seeing it? Guards on their rounds only depend on the
/// clock, so this is exact.
class ShadowSearch {
  ShadowSearch(this.map);

  final ShadowMap map;
  int slice = 0;

  /// Moves of the whole way: 0 wait, 1 right, 2 left, 3 down, 4 up, 5 lock.
  final List<int> moves = [];
  static const List<(int, int)> steps = [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)];

  final Map<int, List<(double, double, double)>> _poses = {};

  /// Where all guards are at a step.
  List<(double, double, double)> _at(int frame) => _poses[frame] ??= [
    for (final g in map.guards)
      () {
        g.pose(frame);
        return (g.x, g.y, g.angle);
      }(),
  ];

  bool _safe((int, int) from, (int, int) to, int slice) {
    final bush = map.at(from.$1, from.$2) == 'b' && map.at(to.$1, to.$2) == 'b';
    for (var i = 1; i <= kSlice; i++) {
      final f = i / kSlice;
      final x = (from.$1 + (to.$1 - from.$1) * f + 0.5) * kFloorTile;
      final y = (from.$2 + (to.$2 - from.$2) * f + 0.5) * kFloorTile;
      final frame = slice * kSlice + i;
      final ground = map.at((x / kFloorTile).floor(), (y / kFloorTile).floor());
      if (ground == '=' && (ShadowMap.barrierOn(frame) || ShadowMap.barrierOn(frame + 2))) return false;
      if (bush || ground == 'b') continue;
      for (final (n, (gx, gy, a)) in _at(frame).indexed) {
        if ((gy - y).abs() > 70) continue;
        final g = map.guards[n]
          ..x = gx
          ..y = gy
          ..angle = a;
        if (g.sees(map, x, y, dark: ground == 's')) return false;
      }
    }
    return true;
  }

  /// Goes from [from] to [to] as early as possible, then stays for [stay]
  /// slices. False when there is no unseen way.
  bool go((int, int) from, (int, int) to, {int stay = 0}) {
    var now = {from};
    final back = <Map<(int, int), int>>[];
    final start = slice;
    for (var n = 0; n < 700; n++) {
      if (now.contains(to)) {
        var ok = true;
        for (var k = 0; ok && k < stay; k++) {
          ok = _safe(to, to, start + n + k);
        }
        if (ok) {
          final way = <int>[];
          var at = to;
          for (var k = n - 1; k >= 0; k--) {
            final m = back[k][at]!;
            way.add(m);
            at = (at.$1 - steps[m].$1, at.$2 - steps[m].$2);
          }
          moves
            ..addAll(way.reversed)
            ..addAll(List.filled(stay, 5));
          slice = start + n + stay;
          return true;
        }
      }
      final next = <(int, int), int>{};
      for (final p in now) {
        for (final (m, (dx, dy)) in steps.indexed) {
          final q = (p.$1 + dx, p.$2 + dy);
          if (next.containsKey(q) || map.solid(q.$1, q.$2) || q.$2 > from.$2 + 8 || q.$2 < to.$2 - 6) continue;
          if (_safe(p, q, start + n)) next[q] = m;
        }
      }
      if (next.isEmpty) return false;
      back.add(next);
      now = next.keys.toSet();
    }
    return false;
  }
}

/// Finds the whole way of a route, or says where it ends.
(ShadowSearch, String?) findRoute(int index) {
  final map = ShadowMap(ShadowRooms.routes[index]);
  final search = ShadowSearch(map);
  // Everything to visit, from the bottom up.
  final goals = <((int, int), String)>[
    for (final s in map.secrets) (s, 'secret'),
    if (map.treasure != null) (map.treasure!, 'treasure'),
    for (final l in map.locks.where((l) => l.$1 == 7)) ((7, l.$2 + 1), 'lock'),
    if (map.boss != null) ((7, (ShadowBoss.depth / kFloorTile).round() - 1), 'hall') else ((7, 1), 'exit'),
  ]..sort((a, b) => b.$1.$2 - a.$1.$2);
  var at = map.start;
  for (final (to, what) in goals) {
    if (!search.go(at, to, stay: what == 'lock' ? kLockSlices : 0)) {
      return (search, 'no unseen way from $at to the $what at $to, height ${map.height}');
    }
    if (what == 'lock') {
      for (var x = 0; x < kRoomWide; x++) {
        if (map.at(x, to.$2 - 1) == 'D') map.cells[to.$2 - 1][x] = '.';
      }
    }
    at = to;
  }
  return (search, null);
}

/// Finds an unseen way and then walks it in the real rules. Returns what went
/// wrong, or null.
String? checkRoute(int index) {
  final (search, wrong) = findRoute(index);
  if (wrong != null) return wrong;
  const game = ShadowStepGame();
  final stage = game.spec.stageAt(index < 30 ? index : index + 6);
  final sim = ShadowSim(StageRun(stage));
  if (ShadowSim.routeOf(sim.run) != index) return 'plays another route';
  for (final m in search.moves) {
    for (var i = 0; i < kSlice; i++) {
      var pad = StagePad.none;
      if (m == 5) {
        final lock = sim.lock;
        final press = lock == null ? sim.atLock : lock.good && lock.timer % 36 == 18;
        if (press) pad = const StagePad(pressed: 1, held: 1);
      } else {
        final (dx, dy) = ShadowSearch.steps[m];
        pad = StagePad(x: dx.toDouble(), y: dy.toDouble());
      }
      sim
        ..advance(pad)
        ..cues.clear();
      if (sim.map.guards.any((g) => g.sure > 0.2)) return 'seen after ${sim.time.round()} s at ${sim.tile}';
      if (sim.won) break;
    }
  }
  for (var i = 0; i < 20 && !sim.won && sim.fight == null; i++) {
    sim.advance(const StagePad(y: -1));
  }
  if (sim.hits > 0) return 'was noticed';
  if (sim.map.boss != null ? sim.fight == null : !sim.won) return 'does not arrive, ends at ${sim.tile}';
  if (!stage.isPost && sim.secrets != (1 << stage.secrets) - 1) return 'misses a toy: ${sim.secrets}';
  if (!stage.isPost && !stage.isBoss && (sim.time < 40 || sim.time > stage.targetSeconds * 0.7)) {
    return 'takes ${sim.time.round()} of ${stage.targetSeconds} s';
  }
  return null;
}
