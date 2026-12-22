import 'package:pocket_pixels/games/adventure/shadow_step/shadow_boss.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_map.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/shadow_route.dart';
import 'shadow_step_cases.dart';

typedef Spot = (int, int);

/// The pad for a lock: three presses, each in the middle.
StagePad _pickLock(ShadowSim s) {
  final lock = s.lock;
  final press = lock == null ? s.atLock : lock.good && lock.timer % 36 == 18;
  return press ? const StagePad(pressed: 1, held: 1) : StagePad.none;
}

/// Finds a way through the stage of [run] on which nobody ever sees or hears
/// the hero, and walks it in the real rules, the hall of a boss included.
/// Returns the finished stage and what went wrong, if anything.
(ShadowSim, String?) sneak(StageRun Function() run, {bool secrets = true, bool quick = false}) {
  final map = ShadowSim.mapOf(run());
  final search = ShadowSearch(map);
  final sim = ShadowSim(run());
  final at = sim.tile;
  final goals = <(Spot, String)>[
    if (secrets)
      for (final s in map.secrets) (s, 'secret'),
    if (map.treasure != null) (map.treasure!, 'treasure'),
    for (final l in map.locks.where((l) => l.$1 == 7)) ((7, l.$2 + 1), 'lock'),
    if (map.boss != null) ((7, (ShadowBoss.depth / kFloorTile).round() - 1), 'hall') else ((7, 1), 'exit'),
  ].where((g) => g.$1.$2 <= at.$2).toList()..sort((a, b) => b.$1.$2 - a.$1.$2);
  void unlock(int y) {
    for (var x = 0; x < kRoomWide; x++) {
      if (map.at(x, y) == 'D') map.cells[y][x] = '.';
    }
  }

  // The earliest way to a toy can be a trap: when nothing leads on from there,
  // the leg before is tried again a little later.
  String? wrong;
  bool leg(int n, Spot at) {
    if (n == goals.length) return true;
    final (to, what) = goals[n];
    final slice = search.slice;
    final known = search.moves.length;
    for (final wait in n == 0 ? const [0] : const [0, 6, 12, 18, 24, 30, 42, 54, 66, 80]) {
      search
        ..slice = slice
        ..moves.length = known;
      if (wait > 0 && !search.go(at, at, stay: wait)) return false;
      if (!search.go(at, to, stay: what == 'lock' ? kLockSlices : 0)) {
        wrong ??= 'no unseen way from $at to the $what at $to, height ${map.height}';
        return false;
      }
      if (what == 'lock') unlock(to.$2 - 1);
      if (leg(n + 1, to)) return true;
      if (what == 'lock') return false;
    }
    return false;
  }

  if (!leg(0, at)) return (sim, wrong);
  void step(StagePad pad) => sim
    ..advance(pad)
    ..cues.clear();
  // Rooms start at the flag, a little above the middle of its tile.
  for (final m in search.moves) {
    for (var i = 0; i < kSlice && !sim.won && !sim.failed; i++) {
      final (dx, dy) = m == 5 ? (0, 0) : ShadowSearch.steps[m];
      step(m == 5 ? _pickLock(sim) : StagePad(x: dx.toDouble(), y: dy.toDouble()));
    }
    if (sim.map.guards.any((g) => g.sure > 0.35)) return (sim, 'seen after ${sim.time.round()} s at ${sim.tile}');
  }
  for (var i = 0; i < 20 && !sim.won && sim.fight == null; i++) {
    step(const StagePad(y: -1));
  }
  if (sim.fight != null) {
    final thief = Thief(quick: quick);
    while (!sim.won && !sim.failed && sim.time < 240) {
      step(thief.next(sim));
    }
  }
  return (sim, sim.won ? null : 'does not arrive, ends at ${sim.tile} after ${sim.time.round()} s');
}

/// Something else than the bot had in mind, for a moment.
class Detour {
  const Detour(this.at, this.steps, this.x, this.y);

  final int at;
  final int steps;
  final int x;
  final int y;

  StagePad? pad(int frame) => frame < at || frame >= at + steps
      ? null
      : StagePad(x: x.toDouble(), y: y.toDouble(), held: x == 0 && y == 0 ? 0 : 2);
}

/// Runs for the treasure and the way out and lets everybody shout. Waits only
/// for light barriers.
class Runner {
  Runner(this.s, {this.quick = true});

  final ShadowSim s;

  /// Whether it also runs in the hall of a boss.
  final bool quick;
  late final Thief _thief = Thief(quick: quick);
  Map<Spot, int>? _far;
  Spot? _to;
  int _locks = -1;

  Spot get _goal {
    final map = s.map;
    if (!s.treasure && map.treasure != null) return map.treasure!;
    if (map.boss != null) return (7, (ShadowBoss.depth / kFloorTile).round() - 1);
    return (7, 1);
  }

  Map<Spot, int> _field(Spot to) {
    final locks = s.map.cells.where((r) => r.contains('D')).length;
    if (_far != null && _to == to && _locks == locks) return _far!;
    _to = to;
    _locks = locks;
    final out = {to: 0};
    var edge = [to];
    while (edge.isNotEmpty) {
      final next = <Spot>[];
      for (final (x, y) in edge) {
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final q = (x + dx, y + dy);
          // A locked door is on the way: it will be open by then.
          if (out.containsKey(q) || (s.map.solid(q.$1, q.$2) && s.map.at(q.$1, q.$2) != 'D')) continue;
          out[q] = out[(x, y)]! + 1;
          next.add(q);
        }
      }
      edge = next;
    }
    return _far = out;
  }

  int _dir = 0;

  StagePad next() {
    if (s.fight != null) return _thief.next(s);
    if (s.lock != null) return _pickLock(s);
    final far = _field(_goal);
    final (tx, ty) = s.tile;
    if (s.atLock && s.map.at(tx, ty - 1) == 'D') return _pickLock(s);
    if (s.map.at(tx, ty - 1) == 'E' || (_goal == (tx, ty) && s.map.boss != null)) return const StagePad(y: -1, held: 2);
    final here = far[(tx, ty)] ?? 999;
    const ways = [(0, -1), (1, 0), (-1, 0), (0, 1)];
    // Keeps its direction while that is as good as any.
    final order = [_dir, 0, 1, 2, 3];
    for (final d in order) {
      final (dx, dy) = ways[d];
      final q = (tx + dx, ty + dy);
      if ((far[q] ?? 999) >= here) continue;
      _dir = d;
      if (s.map.at(q.$1, q.$2) == '=' && s.map.at(tx, ty) != '=') {
        for (var i = 0; i < 26; i += 2) {
          if (ShadowMap.barrierOn(s.frame + i)) return StagePad.none;
        }
      }
      final off = dx != 0 ? (ty + 0.5) * kFloorTile - s.body.cy : (tx + 0.5) * kFloorTile - s.body.cx;
      final free = dx != 0
          ? s.map.solid(q.$1, ty + off.sign.toInt() * -1)
          : s.map.solid(tx + off.sign.toInt() * -1, q.$2);
      // Lines up before a corner, on the way there where it can.
      final side = off.abs() > 1.2 ? off.sign : 0.0;
      if (off.abs() > 1.9 && free) return dx != 0 ? StagePad(y: side, held: 2) : StagePad(x: side, held: 2);
      return StagePad(x: dx.toDouble(), y: dy.toDouble(), held: 2);
    }
    return StagePad.none;
  }
}

class ShadowResult {
  ShadowResult(this.sim, this.caughtAt);

  final ShadowSim sim;
  final List<int> caughtAt;

  @override
  String toString() =>
      '${sim.won ? 'won' : 'lost'} ${sim.time.toStringAsFixed(1)} s at ${sim.tile} ${sim.counts} falls ${sim.falls}';
}

ShadowResult race(
  ShadowSim Function() fresh, {
  List<Detour> detours = const [],
  int maxSteps = 60 * 200,
  int? most,
  bool quick = true,
}) {
  final s = fresh();
  final bot = Runner(s, quick: quick);
  final caughtAt = <int>[];
  while (!s.won && !s.failed && s.frame < maxSteps) {
    StagePad? pad;
    for (final d in detours) {
      pad ??= d.pad(s.frame);
    }
    pad ??= bot.next();
    final before = s.counts['caught']!;
    s
      ..advance(pad)
      ..cues.clear();
    if (s.counts['caught']! > before) caughtAt.add(s.frame);
    if (most != null && caughtAt.length > most) break;
  }
  return ShadowResult(s, caughtAt);
}

/// Races, and whenever the hero is caught once more than [most] goes back a
/// moment and tries another move there. Slow: its detours are written down in
/// `shadow_step_extras_runs.dart`.
(ShadowResult, List<Detour>) rehearse(
  ShadowSim Function() fresh, {
  int most = 0,
  bool quick = true,
  Duration limit = const Duration(seconds: 6),
}) {
  final watch = Stopwatch()..start();
  var detours = <Detour>[];
  ShadowResult run(List<Detour> d, {int maxSteps = 60 * 100}) =>
      race(fresh, detours: d, most: most, maxSteps: maxSteps, quick: quick);
  var r = run(detours);
  while (!r.sim.won && r.caughtAt.length > most) {
    final at = r.caughtAt.last;
    List<Detour>? best;
    var bestAt = at;
    search:
    for (final back in const [10, 20, 34, 50, 70, 100]) {
      for (final steps in const [10, 20, 36, 60]) {
        for (final (x, y) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)]) {
          final start = at - back;
          if (start < 1) continue;
          if (watch.elapsed > limit) return (r, detours);
          final next = [
            for (final d in detours)
              if (d.at + d.steps <= start) d,
            Detour(start, steps, x, y),
          ];
          final t = run(next, maxSteps: at + 120);
          final until = t.sim.won ? 1 << 30 : (t.caughtAt.length > most ? t.caughtAt.last : at + 120);
          if (until > bestAt) {
            best = next;
            bestAt = until;
            if (until >= at + 120) break search;
          }
        }
      }
    }
    if (best == null) break;
    detours = best;
    r = run(detours);
  }
  return (r, detours);
}
