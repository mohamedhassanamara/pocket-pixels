import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_level.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// The hero's numbers for one floor. Points above the starter range count
/// half, so a well-geared hero has an easier time but still has to think.
class DashStats {
  const DashStats({required this.maxHp, required this.atk, required this.block, required this.freeEvery});

  factory DashStats.from(HeroStats s) => DashStats(
    maxHp: _soft(s.hp, 14),
    atk: _soft(s.atk, 6),
    block: _soft(s.def, 4) ~/ 2,
    freeEvery: (9 - _soft(s.spd, 5)).clamp(3, 7),
  );

  final int maxHp;
  final int atk;

  /// Taken off every bonk (a bonk always costs at least 1).
  final int block;

  /// Every n-th turn is free: the foes do not act.
  final int freeEvery;

  static int _soft(int v, int knee) => v <= knee ? v : knee + (v - knee + 1) ~/ 2;
}

class Foe {
  Foe(this.id, FoeSpec s) : kind = s.kind, cell = s.cell, hp = s.hp, maxHp = s.hp, atk = s.atk;

  final int id;
  final FoeKind kind;
  int cell;
  int hp;
  final int maxHp;
  final int atk;
  bool awake = false;
}

enum DashEventType { heroHit, foeHit, poof, spikes, key, goldKey, door, snack, shutStairs, freeTurn }

class DashEvent {
  const DashEvent(this.type, this.cell, [this.amount = 0]);

  final DashEventType type;
  final int cell;
  final int amount;
}

/// Turn-based rules for one floor.
class DungeonDashLogic {
  DungeonDashLogic(this.level, this.stats)
    : hero = level.start,
      hp = stats.maxHp,
      foes = [for (final (i, f) in level.foes.indexed) Foe(i, f)],
      doors = {...level.doors},
      keysLeft = {...level.keys},
      snacks = {...level.snacks};

  static const spikeDamage = 2;
  static const snackHeal = 4;
  static const sight = 5;

  final DungeonLevel level;
  final DashStats stats;
  int hero;
  int hp;
  int turn = 0;
  int ironKeys = 0;
  bool hasGold = false;
  bool won = false;
  final List<Foe> foes;
  final Set<int> doors;
  final Set<int> keysLeft;
  final Set<int> snacks;

  /// What happened during the last [act], in order.
  final List<DashEvent> events = [];

  bool get lost => hp <= 0;
  bool get over => won || lost;
  bool get goldMissing => level.goldKey != null && !hasGold;
  bool get stairsOpen => !goldMissing && !(level.needAllFoes && foes.isNotEmpty);

  /// Turns until the next free one, 1 = the coming turn is free.
  int get untilFree => stats.freeEvery - turn % stats.freeEvery;

  /// Spikes swap every turn. What is shown is what counts: ending a turn on
  /// spikes that were up when it began hurts.
  bool spikesUp(int cell) => (turn + cell).isOdd;

  Foe? foeAt(int cell) {
    for (final f in foes) {
      if (f.cell == cell) return f;
    }
    return null;
  }

  /// Whether [f] will act after the hero's coming turn.
  bool willAct(Foe f) => untilFree != 1 && _onBeat(f, turn + 1);

  bool _onBeat(Foe f, int t) => f.kind.every == 1 || (t + f.id).isEven;

  int damageFrom(Foe f) => (f.atk - stats.block).clamp(1, 99);

  /// Whether moving in [dir] uses up a turn (it is not a wall or shut door).
  bool canAct(int dir) {
    if (dir < 0) return true;
    final to = level.step(hero, dir);
    return to >= 0 && (!doors.contains(to) || ironKeys > 0);
  }

  /// Walks or bonks in [dir] (0 up, 1 right, 2 down, 3 left; -1 waits), then
  /// lets the foes act. Returns false if nothing happened.
  bool act(int dir) {
    events.clear();
    if (over || !canAct(dir)) return false;
    final startTurn = turn;
    if (dir >= 0) {
      final to = level.step(hero, dir);
      final foe = foeAt(to);
      if (foe != null) {
        _bonk(foe);
      } else {
        _enter(to);
        if (won) return true;
      }
    }
    if (level.traps.contains(hero) && (startTurn + hero).isOdd) {
      hp -= spikeDamage;
      events.add(DashEvent(DashEventType.spikes, hero, spikeDamage));
    }
    turn++;
    if (!lost) {
      if (turn % stats.freeEvery == 0) {
        events.add(DashEvent(DashEventType.freeTurn, hero));
      } else {
        _foesAct();
      }
    }
    if (hp < 0) hp = 0;
    return true;
  }

  void _bonk(Foe foe) {
    foe
      ..hp -= stats.atk
      ..awake = true;
    events.add(DashEvent(DashEventType.foeHit, foe.cell, stats.atk));
    if (foe.hp <= 0) {
      foes.remove(foe);
      events.add(DashEvent(DashEventType.poof, foe.cell));
    }
  }

  void _enter(int to) {
    if (doors.remove(to)) {
      ironKeys--;
      events.add(DashEvent(DashEventType.door, to));
    }
    hero = to;
    if (keysLeft.remove(to)) {
      ironKeys++;
      events.add(DashEvent(DashEventType.key, to));
    }
    if (to == level.goldKey && !hasGold) {
      hasGold = true;
      events.add(DashEvent(DashEventType.goldKey, to));
    }
    if (snacks.contains(to) && hp < stats.maxHp) {
      snacks.remove(to);
      final healed = (stats.maxHp - hp).clamp(0, snackHeal);
      hp += healed;
      events.add(DashEvent(DashEventType.snack, to, healed));
    }
    if (to == level.stairs) {
      turn += stairsOpen ? 1 : 0;
      if (stairsOpen) {
        won = true;
      } else {
        events.add(DashEvent(DashEventType.shutStairs, to));
      }
    }
  }

  /// Steps from the hero over floor a foe may walk on.
  List<int> foeDistances() {
    final dist = List.filled(level.cells, 999);
    dist[hero] = 0;
    var frontier = [hero];
    while (frontier.isNotEmpty) {
      final next = <int>[];
      for (final c in frontier) {
        for (var d = 0; d < 4; d++) {
          final n = level.step(c, d);
          if (n < 0 || dist[n] != 999 || doors.contains(n)) continue;
          dist[n] = dist[c] + 1;
          if (!level.traps.contains(n)) next.add(n);
        }
      }
      frontier = next;
    }
    return dist;
  }

  void _foesAct() {
    final dist = foeDistances();
    for (final f in foes) {
      if (dist[f.cell] <= sight) f.awake = true;
      if (!f.awake || !_onBeat(f, turn)) continue;
      if (level.adjacent(f.cell, hero)) {
        final dmg = damageFrom(f);
        hp -= dmg;
        events.add(DashEvent(DashEventType.heroHit, hero, dmg));
        if (lost) return;
      } else if (f.kind.moves) {
        var best = -1;
        for (var d = 0; d < 4; d++) {
          final n = level.step(f.cell, d);
          if (n < 0 || n == hero || dist[n] >= dist[f.cell] || level.traps.contains(n) || foeAt(n) != null) continue;
          if (best < 0 || dist[n] < dist[best]) best = n;
        }
        if (best >= 0) f.cell = best;
      }
    }
  }

  int get potionHeal => (stats.maxHp + 1) ~/ 2;
  bool get canDrink => !over && hp < stats.maxHp;

  /// Drinking is free: it does not use a turn.
  void drink() => hp = (hp + potionHeal).clamp(0, stats.maxHp);

  /// 3 stars: half your hearts left and within par. 2 stars: one of the two.
  static int starsFor({required int hp, required int maxHp, required int turns, required int par}) =>
      1 + (hp * 2 >= maxHp ? 1 : 0) + (turns <= par ? 1 : 0);

  int get stars => won ? starsFor(hp: hp, maxHp: stats.maxHp, turns: turn, par: level.par) : 0;

  int get score => won ? (300 + hp * 20 + (level.par - turn) * 5).clamp(10, 99999) : 0;

  LevelResult result(Duration time) => LevelResult(
    completed: won,
    stars: stars,
    score: score,
    time: time,
    stats: {'floors': won ? 1 : 0, 'turns': turn, 'poofs': level.foes.length - foes.length},
  );
}
