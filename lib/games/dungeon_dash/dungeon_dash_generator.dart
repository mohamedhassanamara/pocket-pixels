import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_bot.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_level.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Builds floors by splitting the grid into rooms joined by single gaps, so
/// the rooms form a tree and there is exactly one way to the stairs. Locked
/// doors sit on that way, each with its key somewhere before it.
///
/// A draft is kept only if a simple bot clears it with every starter hero and
/// no potion, so any seed gives a fair floor.
abstract final class DungeonDashGenerator {
  static final List<DashStats> _starters = [
    for (final c in HeroClass.values) DashStats.from(HeroContext.starter(c).stats),
  ];

  static DungeonLevel generate(LevelConfig config) => generateCounted(config).$1;

  /// Also returns how many drafts were needed (for tests).
  static (DungeonLevel, int) generateCounted(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final plan = DungeonPlan(config);
    var losses = 0;
    for (var attempt = 1; ; attempt++) {
      // After many unlucky drafts, thin out the foes so this always ends.
      final foes = (plan.foes - losses ~/ 30).clamp(0, plan.foes);
      final level = _Draft(rng, plan, foes, exactDoors: attempt < 200).build();
      if (level == null) continue;
      losses++;
      if (_starters.every((s) => DashBot.play(level, s).won)) return (level, attempt);
    }
  }
}

class _Draft {
  _Draft(this.rng, this.plan, this.foeCount, {required this.exactDoors})
    : size = plan.size,
      walls = List.filled(plan.size * plan.size, false);

  final SeededRng rng;
  final DungeonPlan plan;
  final int foeCount;

  /// Reject layouts with fewer rooms on the way than the plan wants doors.
  final bool exactDoors;
  final int size;
  final List<bool> walls;
  final List<({bool vertical, int at, int from, int to})> _splits = [];
  final Set<int> _gaps = {};
  final Set<int> _used = {};
  int _rooms = 1;

  void _split(int x, int y, int w, int h) {
    if (_rooms >= plan.maxRooms) return;
    final canV = w >= 7;
    final canH = h >= 7;
    if (!canV && !canH) return;
    final vertical = canV && (!canH || (w == h ? rng.chance(0.5) : w > h));
    _rooms++;
    if (vertical) {
      final at = x + rng.range(3, w - 4);
      for (var i = y; i < y + h; i++) {
        walls[i * size + at] = true;
      }
      _splits.add((vertical: true, at: at, from: y, to: y + h - 1));
      _split(x, y, at - x, h);
      _split(at + 1, y, x + w - at - 1, h);
    } else {
      final at = y + rng.range(3, h - 4);
      for (var i = x; i < x + w; i++) {
        walls[at * size + i] = true;
      }
      _splits.add((vertical: false, at: at, from: x, to: x + w - 1));
      _split(x, y, w, at - y);
      _split(x, at + 1, w, y + h - at - 1);
    }
  }

  void _openGaps() {
    for (final s in _splits) {
      final options = <int>[];
      for (var i = s.from; i <= s.to; i++) {
        final cell = s.vertical ? i * size + s.at : s.at * size + i;
        final side = s.vertical ? 1 : size;
        if (!walls[cell - side] && !walls[cell + side]) options.add(cell);
      }
      _gaps.add(rng.pick(options));
    }
    for (final g in _gaps) {
      walls[g] = false;
    }
  }

  Set<int> _flood(int from, Set<int> blocked) {
    final seen = {from};
    final stack = [from];
    while (stack.isNotEmpty) {
      final c = stack.removeLast();
      for (var d = 0; d < 4; d++) {
        final n = gridStep(size, c, d);
        if (n >= 0 && !walls[n] && !blocked.contains(n) && seen.add(n)) stack.add(n);
      }
    }
    return seen;
  }

  bool _nearGap(int c) => _gaps.contains(c) || [0, 1, 2, 3].any((d) => _gaps.contains(gridStep(size, c, d)));

  void _addPillars() {
    for (var i = 0; i < plan.pillars; i++) {
      final c = rng.nextInt(size * size);
      if (walls[c] || _nearGap(c)) continue;
      walls[c] = true;
      final floor = [
        for (var j = 0; j < size * size; j++)
          if (!walls[j]) j,
      ];
      if (_flood(floor.first, const {}).length != floor.length) walls[c] = false;
    }
  }

  /// Takes a random unused cell out of [from], never in a gap.
  int? _take(Iterable<int> from) {
    final options = [
      for (final c in from)
        if (!_used.contains(c) && !_gaps.contains(c)) c,
    ]..sort();
    if (options.isEmpty) return null;
    final c = rng.pick(options);
    _used.add(c);
    return c;
  }

  Map<int, int> _distances(int from) {
    final dist = {from: 0};
    var frontier = [from];
    while (frontier.isNotEmpty) {
      final next = <int>[];
      for (final c in frontier) {
        for (var d = 0; d < 4; d++) {
          final n = gridStep(size, c, d);
          if (n < 0 || walls[n] || dist.containsKey(n)) continue;
          dist[n] = dist[c]! + 1;
          next.add(n);
        }
      }
      frontier = next;
    }
    return dist;
  }

  DungeonLevel? build() {
    _split(0, 0, size, size);
    _openGaps();
    _addPillars();
    final floor = {
      for (var i = 0; i < size * size; i++)
        if (!walls[i]) i,
    };
    final start = _take(floor);
    if (start == null) return null;
    final dist = _distances(start);
    final longest = dist.values.reduce((a, b) => a > b ? a : b);
    final stairs = _take(floor.where((c) => dist[c]! >= longest * 0.75));
    if (stairs == null) return null;

    // Gaps every walk to the stairs must cross, nearest first.
    final onWay = [
      for (final g in _gaps)
        if (!_flood(start, {g}).contains(stairs)) g,
    ]..sort((a, b) => dist[a]!.compareTo(dist[b]!));
    final doors = (rng.sample(onWay, plan.doors)..sort((a, b) => dist[a]!.compareTo(dist[b]!))).toSet();
    if (exactDoors && doors.length < plan.doors) return null;
    final keys = <int>{};
    var before = <int>{};
    for (final door in doors) {
      final zone = _flood(start, {...doors.skip(keys.length)});
      // Prefer the newly opened part, away from the start.
      final fresh = zone.difference(before).where((c) => dist[c]! >= 2);
      final key = _take(fresh) ?? _take(zone);
      if (key == null || !zone.any((c) => _touches(c, door))) return null;
      keys.add(key);
      before = zone;
    }
    final gold = plan.goldKey ? _take(floor.where((c) => dist[c]! >= 3 && !_sameRoom(c, stairs))) : null;
    if (plan.goldKey && gold == null) return null;

    final foes = <FoeSpec>[];
    for (var i = 0; i < foeCount; i++) {
      final cell = _take(floor.where((c) => dist[c]! >= 4 && !_nearGap(c)));
      if (cell == null) return null;
      final featured = plan.featured;
      final kind = i == 0 && featured != null ? featured : rng.pick(plan.kinds);
      foes.add(FoeSpec(kind, cell, kind.hpAt(plan.difficulty), kind.atkAt(plan.difficulty)));
    }
    final traps = <int>{};
    for (var i = 0; i < plan.traps; i++) {
      final cell = _take(floor.where((c) => dist[c]! >= 2));
      if (cell != null) traps.add(cell);
    }
    final snacks = <int>{};
    for (var i = 0; i < plan.snacks; i++) {
      final cell = _take(floor.where((c) => dist[c]! >= 3));
      if (cell != null) snacks.add(cell);
    }

    DungeonLevel make(int par) => DungeonLevel(
      size: size,
      walls: walls,
      start: start,
      stairs: stairs,
      doors: doors,
      keys: keys,
      traps: traps,
      snacks: snacks,
      foes: foes,
      goldKey: gold,
      needAllFoes: plan.allFoes,
      par: par,
    );
    final route = make(0).shortestRoute();
    if (route == null) return null;
    return make(route + foes.length * (plan.allFoes ? 5 : 2) + 6);
  }

  bool _touches(int c, int other) => [0, 1, 2, 3].any((d) => gridStep(size, c, d) == other);

  bool _sameRoom(int a, int b) => _flood(a, _gaps).contains(b);
}
