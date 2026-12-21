import 'package:pocket_pixels/games/tactics_camp/tactics_camp_battle.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_units.dart';

/// One order for one team member.
class BotOrder {
  const BotOrder(this.unit, this.to, this.target);

  final Unit unit;
  final int to;
  final Unit? target;
}

/// A one-step-ahead player: takes the best single hit, prefers knocking foes
/// out and stands where few foes can answer. Never drinks a potion.
abstract final class TacticsBot {
  static TacticsBattle play(TacticsLevel level, UnitStats hero) {
    final b = TacticsBattle(level, hero);
    while (!b.over) {
      for (var o = next(b); o != null; o = next(b)) {
        b.moveUnit(o.unit, o.to);
        if (o.target != null) {
          b.attack(o.unit, o.target!);
        } else {
          o.unit.acted = true;
        }
      }
      b.endTurn();
      for (var p = b.nextFoe(); p != null; p = b.nextFoe()) {
        b.moveUnit(p.foe, p.to);
        if (p.target != null) b.attack(p.foe, p.target!);
      }
    }
    return b;
  }

  /// The best order left this turn, or null when everyone has gone.
  static BotOrder? next(TacticsBattle b) {
    if (b.over) return null;
    BotOrder? best;
    var bestScore = -1 << 30;
    for (final u in b.team) {
      if (u.acted) continue;
      final toFoe = b.walkDistances(b.foes.map((f) => f.cell), u);
      for (final c in u.moved ? [u.cell] : b.reachable(u).keys) {
        final risk = _risk(b, u, c);
        for (final t in b.foes) {
          if (!b.inRange(u, t, from: c)) continue;
          final d = b.damage(u, t);
          final score = 1000 + (d >= t.hp ? 200 : 0) + d * 20 - t.hp * 2 - risk * 6;
          if (score > bestScore) {
            bestScore = score;
            best = BotOrder(u, c, t);
          }
        }
        // Nobody in reach: come closer, more carefully in the first turns.
        final score = -toFoe[c] * 6 - risk * (b.turn < 3 ? 6 : 1);
        if (score > bestScore) {
          bestScore = score;
          best = BotOrder(u, c, null);
        }
      }
    }
    return best;
  }

  /// Hearts [u] could lose at [cell] if every foe nearby went for it.
  static int _risk(TacticsBattle b, Unit u, int cell) {
    var sum = 0;
    for (final f in b.foes) {
      if (TacticsLevel.distance(f.cell, cell) <= f.stats.move + f.stats.range) sum += b.damage(f, u, at: cell);
    }
    return sum >= u.hp ? sum * 2 : sum;
  }
}
