import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_units.dart';

enum Terrain {
  grass,

  /// Hits on a unit in a bush do 1 less.
  bush,

  /// Nobody walks here (Zuzu flies over, but cannot stop).
  rock,

  /// Costs 2 steps to enter.
  mud,
}

class TacticsLevel {
  const TacticsLevel({
    required this.terrain,
    required this.team,
    required this.foes,
    required this.difficulty,
    required this.maxTurns,
    required this.par,
    this.safe = false,
  });

  static const size = 6;
  static const int cells = size * size;

  final List<Terrain> terrain;

  /// Start cells of the hero, Moss and Zuzu.
  final List<int> team;
  final List<(UnitKind, int)> foes;
  final double difficulty;

  /// The battle must be won within this many turns.
  final int maxTurns;

  /// Turn target for the third star.
  final int par;

  /// Story rule: nobody on the team may take a nap.
  final bool safe;

  static int distance(int a, int b) => (a % size - b % size).abs() + (a ~/ size - b ~/ size).abs();

  static Iterable<int> neighbours(int c) sync* {
    if (c >= size) yield c - size;
    if (c % size < size - 1) yield c + 1;
    if (c < cells - size) yield c + size;
    if (c % size > 0) yield c - 1;
  }
}

class FoePlan {
  const FoePlan(this.foe, this.to, this.target);

  final Unit foe;
  final int to;
  final Unit? target;
}

/// Rules and state of one battle. The view and the test bot both drive this.
class TacticsBattle {
  TacticsBattle(this.level, UnitStats hero) {
    const team = [UnitKind.hero, UnitKind.moss, UnitKind.zuzu];
    for (final (i, cell) in level.team.indexed) {
      units.add(Unit(i, team[i], i == 0 ? hero : UnitStats.of(team[i], level.difficulty), cell));
    }
    for (final (kind, cell) in level.foes) {
      units.add(Unit(units.length, kind, UnitStats.of(kind, level.difficulty), cell));
    }
  }

  final TacticsLevel level;
  final List<Unit> units = [];
  int turn = 1;
  bool foePhase = false;
  final List<Unit> _foeQueue = [];

  Unit get hero => units.first;
  Iterable<Unit> get team => units.where((u) => !u.foe && u.up);
  Iterable<Unit> get foes => units.where((u) => u.foe && u.up);
  int get naps => units.where((u) => !u.foe && !u.up).length;

  bool get won => foes.isEmpty && !(level.safe && naps > 0);
  bool get lost => team.isEmpty || turn > level.maxTurns || (level.safe && naps > 0);
  bool get over => won || lost;

  Unit? unitAt(int cell) {
    for (final u in units) {
      if (u.up && u.cell == cell) return u;
    }
    return null;
  }

  /// Cells [u] can stop on this turn, with their step cost. Includes its own.
  Map<int, int> reachable(Unit u) {
    final cost = {u.cell: 0};
    final open = [u.cell];
    while (open.isNotEmpty) {
      final c = open.removeAt(0);
      for (final n in TacticsLevel.neighbours(c)) {
        final t = level.terrain[n];
        if (t == Terrain.rock && !u.stats.flies) continue;
        final other = unitAt(n);
        if (other != null && other.foe != u.foe) continue;
        final next = cost[c]! + (t == Terrain.mud && !u.stats.flies ? 2 : 1);
        if (next > u.stats.move || (cost[n] ?? 99) <= next) continue;
        cost[n] = next;
        open.add(n);
      }
    }
    cost.removeWhere((c, _) => c != u.cell && (level.terrain[c] == Terrain.rock || unitAt(c) != null));
    return cost;
  }

  bool inRange(Unit u, Unit target, {int? from}) => TacticsLevel.distance(from ?? u.cell, target.cell) <= u.stats.range;

  Iterable<Unit> targets(Unit u) => u.acted ? const [] : units.where((t) => t.up && t.foe != u.foe && inRange(u, t));

  int damage(Unit from, Unit to, {int? at}) =>
      (from.stats.atk - to.stats.block - (level.terrain[at ?? to.cell] == Terrain.bush ? 1 : 0)).clamp(1, 99);

  bool canMove(Unit u, int cell) =>
      !over && !foePhase && !u.foe && u.up && !u.moved && !u.acted && cell != u.cell && reachable(u).containsKey(cell);

  void moveUnit(Unit u, int cell) {
    u
      ..cell = cell
      ..moved = true;
  }

  /// Hits [target] and ends the unit's turn. Returns the damage.
  int attack(Unit u, Unit target) {
    final d = damage(u, target);
    target.hp = (target.hp - d).clamp(0, 999);
    u
      ..moved = true
      ..acted = true;
    return d;
  }

  /// True while somebody on the team can still hit a foe.
  bool get teamDone => team.every((u) => u.acted);

  void endTurn() {
    if (over || foePhase) return;
    foePhase = true;
    _foeQueue
      ..clear()
      ..addAll(foes);
  }

  /// The next foe's plan, or null when the foes are done and a new turn began.
  FoePlan? nextFoe() {
    while (_foeQueue.isNotEmpty && !over) {
      final f = _foeQueue.removeAt(0);
      if (f.up) return planFoe(f);
    }
    foePhase = false;
    if (!over) turn++;
    for (final u in units) {
      u
        ..moved = false
        ..acted = false;
    }
    return null;
  }

  /// Foes are simple: hit the weakest target they can reach, else come closer.
  FoePlan planFoe(Unit f) {
    final cells = reachable(f);
    FoePlan? best;
    var bestScore = 1 << 30;
    for (final t in team) {
      for (final c in cells.keys) {
        if (!inRange(f, t, from: c)) continue;
        // Lowest hearts first, then a bush, then keeping some distance.
        final score = t.hp * 100 - (_cover(c) ? 20 : 0) - TacticsLevel.distance(c, t.cell) * 4 + cells[c]!;
        if (score < bestScore) {
          bestScore = score;
          best = FoePlan(f, c, t);
        }
      }
    }
    if (best != null) return best;
    final dist = _walkDistances(team.map((u) => u.cell), f);
    var to = f.cell;
    for (final c in cells.keys) {
      final d = dist[c] * 2 - (_cover(c) ? 1 : 0);
      if (d < dist[to] * 2 - (_cover(to) ? 1 : 0)) to = c;
    }
    return FoePlan(f, to, null);
  }

  bool _cover(int c) => level.terrain[c] == Terrain.bush;

  /// Steps from every cell to the nearest of [goals], ignoring units.
  List<int> _walkDistances(Iterable<int> goals, Unit u) {
    final dist = List.filled(TacticsLevel.cells, 99);
    final open = [...goals];
    for (final g in open) {
      dist[g] = 0;
    }
    while (open.isNotEmpty) {
      final c = open.removeAt(0);
      final step = level.terrain[c] == Terrain.mud && !u.stats.flies ? 2 : 1;
      for (final n in TacticsLevel.neighbours(c)) {
        if (level.terrain[n] == Terrain.rock && !u.stats.flies) continue;
        if (dist[c] + step >= dist[n]) continue;
        dist[n] = dist[c] + step;
        open.add(n);
      }
    }
    return dist;
  }

  List<int> walkDistances(Iterable<int> goals, Unit u) => _walkDistances(goals, u);

  int get potionHeal => (hero.stats.hp + 1) ~/ 2;
  bool get canDrink => !over && !foePhase && hero.up && hero.hp < hero.stats.hp;

  /// Drinking is free: the hero may still move and attack.
  void drink() => hero.hp = (hero.hp + potionHeal).clamp(0, hero.stats.hp);

  /// 3 stars: nobody napped and won within par. 2 stars: one of the two.
  static int starsFor({required int naps, required int turns, required int par}) =>
      1 + (naps == 0 ? 1 : 0) + (turns <= par ? 1 : 0);

  int get stars => won ? starsFor(naps: naps, turns: turn, par: level.par) : 0;

  int get score {
    if (!won) return 0;
    final hearts = team.fold(0, (s, u) => s + u.hp);
    return (300 + hearts * 8 + (level.maxTurns - turn) * 20).clamp(10, 99999);
  }

  LevelResult result(Duration time) => LevelResult(
    completed: won,
    stars: stars,
    score: score,
    time: time,
    stats: {
      'turns': turn,
      'naps': naps,
      'bosses': won ? units.where((u) => u.kind == UnitKind.kettle).length : 0,
      'poofs': units.where((u) => u.foe && !u.up).length,
    },
  );
}
