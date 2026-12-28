import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_extras.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_foes.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_menu.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_rules.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_sim.dart';

/// Somebody in a battle.
sealed class Fighter {
  int flash = 0;

  /// Turns that somebody hits softer, or harder.
  int soft = 0;
  int strong = 0;
  double x = 0;
  double y = 0;

  String get name;
  int get hp;
  set hp(int v);
  int get maxHp;
  int get spd;
  bool get up => hp > 0;
  double get boost => (soft > 0 ? 0.65 : 1) * (strong > 0 ? 1.45 : 1);
}

class HeroFighter extends Fighter {
  HeroFighter(this.state, this.slot);

  final HeroState state;
  final int slot;
  bool guards = false;
  int wall = 0;

  @override
  String get name => state.kind.name;
  @override
  int get hp => state.hp;
  @override
  set hp(int v) => state.hp = v.clamp(0, state.maxHp);
  @override
  int get maxHp => state.maxHp;
  @override
  int get spd => state.spd;
}

class FoeFighter extends Fighter {
  FoeFighter(this.kind, this.level, {this.world = 0, this.sort = 0, this.boss, this.elite = false}) {
    final b = boss;
    maxHp = b != null
        ? ((16 + 6.5 * level) * 8.4 * b.hp).round()
        : ((16 + 6.5 * level) * kind.hp * (elite ? 2.1 : 1.3)).round();
    hp = maxHp;
  }

  FoeKind kind;
  final int level;
  final int world;
  final int sort;
  final SagaBoss? boss;
  final bool elite;
  bool second = false;
  bool gathered = false;
  int turn = 0;

  /// Turns that its shell stays closed, see [Trick.shell].
  int shell = 0;

  @override
  late int hp;
  @override
  late final int maxHp;
  @override
  String get name => kind.name;
  @override
  int get spd => kind.spd + (elite ? 2 : 0);
  int get atk => ((10 + 3.5 * level) * kind.atk * (boss != null ? 1.2 : 1)).round();
  int get def => ((4 + 1.6 * level) * kind.def).round();
}

/// A strike under way, with a ring that closes on the target.
class Strike {
  Strike(
    this.actor,
    this.name,
    this.targets,
    this.land, {
    this.times = 1,
    this.ring = 44,
    this.element = Element.none,
    this.trick = Trick.none,
  });

  final Fighter actor;
  final String name;
  final List<Fighter> targets;
  final void Function(Timing) land;
  int times;

  /// Steps until the ring meets the mark.
  int ring;
  final Element element;
  final Trick trick;
  int timer = 0;
  int? pressed;

  /// Steps a press may be off on top, for people.
  int grace = 0;

  static const int late = 5;

  /// Where a feint waits, and where the ring of a hush is lost from sight.
  static const int feintAt = 22;
  static const int hushAt = 13;

  /// How far the ring still is from its mark to the eye; null when it cannot
  /// be seen.
  int? get seen {
    final left = ring - timer;
    switch (trick) {
      case Trick.feint:
        // Rushes to the halt, waits, and closes at the usual pace.
        return left <= feintAt ? left.abs() : math.max(feintAt, ring - timer * 2);
      case Trick.hush:
        return left < hushAt && left > -2 ? null : left.abs();
      case _:
        return left.abs();
    }
  }

  /// How the press counts.
  Timing get timing {
    final p = pressed;
    if (p == null) return Timing.none;
    final off = (p - ring).abs();
    return off <= 3 + grace ~/ 2 ? Timing.perfect : (off <= 9 + grace ? Timing.good : Timing.none);
  }
}

enum BattlePhase { intro, choose, strike, pause, won, lost, over }

class SagaBattle {
  SagaBattle(this.sim, this.party, this.foes, {required int seed}) : _rng = SeededRng(seed) {
    heroes = [for (final (i, h) in party.heroes.indexed) HeroFighter(h, i)..x = 34.0 + i * 56];
    for (final h in heroes) {
      h.y = 140;
    }
    for (final (i, f) in foes.indexed) {
      f
        ..x = 90 + (i - (foes.length - 1) / 2) * 54
        ..y = 86;
    }
  }

  final SagaSim sim;
  final Party party;
  final List<FoeFighter> foes;
  late final List<HeroFighter> heroes;
  final SeededRng _rng;
  BattlePhase phase = BattlePhase.intro;
  int timer = 0;
  SagaMenu? menu;
  Strike? strike;
  String banner = '';
  final List<Fighter> _order = [];
  HeroFighter? active;

  /// While a target is chosen.
  List<Fighter> targets = const [];

  /// Reward, shown after the battle.
  List<String> report = const [];
  int blocks = 0;
  int perfects = 0;

  FoeFighter? get boss => foes.where((f) => f.boss != null).firstOrNull;
  double get _roll => _rng.nextInt(101) / 100;

  void _to(BattlePhase p) {
    phase = p;
    timer = 0;
  }

  void step(StagePad pad) {
    timer++;
    for (final f in <Fighter>[...heroes, ...foes]) {
      if (f.flash > 0) f.flash--;
    }
    switch (phase) {
      case BattlePhase.intro:
        if (timer > 50) _next();
      case BattlePhase.choose:
        final sfx = menu?.step(pad);
        if (sfx != null) sim.cue(sfx);
      case BattlePhase.strike:
        _strike(pad);
      case BattlePhase.pause:
        if (timer > 34) _next();
      case BattlePhase.won:
        if ((timer > 30 && (pad.aDown || pad.taps.isNotEmpty)) || timer > 260) _to(BattlePhase.over);
      case BattlePhase.lost:
        if (timer > 100) _to(BattlePhase.over);
      case BattlePhase.over:
        break;
    }
  }

  void _next() {
    if (heroes.every((h) => !h.up)) {
      banner = 'Everybody needs a rest';
      sim.cue(Sfx.fail);
      return _to(BattlePhase.lost);
    }
    if (foes.every((f) => !f.up)) return _win();
    final b = boss;
    if (b != null && !b.second && b.hp * 2 <= b.maxHp) {
      b
        ..second = true
        ..kind = b.boss!.second
        ..turn = 0
        ..gathered = false
        ..flash = 30;
      banner = b.boss!.shout;
      sim.puff(b.x, b.y - 20, 5, count: 30, sfx: Sfx.levelUp, shake: 3, freeze: 6);
      return _to(BattlePhase.pause);
    }
    while (true) {
      if (_order.isEmpty) {
        _order
          ..addAll([...heroes, ...foes].where((f) => f.up))
          ..sort((x, y) => y.spd - x.spd);
      }
      final f = _order.removeAt(0);
      if (!f.up) continue;
      switch (f) {
        case HeroFighter():
          sim.count('turns');
          active = f..guards = false;
          _to(BattlePhase.choose);
          _main();
        case FoeFighter():
          _foeTurn(f);
      }
      return;
    }
  }

  // --- the heroes --------------------------------------------------------------------------

  void _main() {
    final h = active!;
    targets = const [];
    menu = SagaMenu(h.name, [
      Choice('ATTACK', () => _target(foes, _attack), text: 'A when the ring closes'),
      Choice('SKILL', _skills, note: '${h.state.mp} MP'),
      Choice('ITEM', _items, open: party.bag.values.any((n) => n > 0)),
      Choice('GUARD', _guard, text: 'Half damage, some MP'),
    ]);
  }

  void _skills() {
    final h = active!;
    menu = SagaMenu('${h.name}: skills', [
      for (final s in h.state.skills)
        Choice(s.name, () => _useSkill(s), note: '${s.cost}', text: s.text, open: h.state.mp >= s.cost),
    ], back: _main);
  }

  void _items() {
    menu = SagaMenu('Bag', [
      for (final i in Item.values)
        Choice(
          i.title,
          () => _target(
            heroes.where((h) => i == Item.bell ? !h.up : h.up).toList(),
            (t) => _useItem(i, t as HeroFighter),
          ),
          note: 'x${party.bag[i]}',
          text: i.text,
          open: party.bag[i]! > 0 && (i != Item.bell || heroes.any((h) => !h.up)),
        ),
    ], back: _main);
  }

  void _target(List<Fighter> among, void Function(Fighter) then) {
    final list = among.where((f) => f.up || f is HeroFighter).toList();
    if (list.length == 1) return then(list.first);
    targets = list;
    menu = SagaMenu('On whom?', [for (final f in list) Choice(f.name, () => then(f), note: '${f.hp}')], back: _main);
  }

  void _start(Strike s) {
    menu = null;
    targets = const [];
    strike = s;
    banner = s.name;
    _to(BattlePhase.strike);
  }

  void _attack(Fighter t) {
    final h = active!;
    sim.count('attacks');
    _start(Strike(h, 'Attack', [t], (how) => _hurt(h, t, h.state.atk, 1, Element.none, attack: how)));
  }

  void _guard() {
    sim.count('guards');
    final h = active!..guards = true;
    h.state.mp = math.min(h.state.maxMp, h.state.mp + 2 + h.state.maxMp ~/ 10);
    menu = null;
    banner = '${h.name} is on guard';
    sim.cue(Sfx.chime1);
    _to(BattlePhase.pause);
  }

  void _useSkill(Skill s) {
    final h = active!;
    void run(List<Fighter> on) {
      sim.count('skills');
      h.state.mp -= s.cost;
      _start(
        Strike(h, s.name, on, element: s.element, (how) {
          final bonus = switch (how) {
            Timing.none => 1.0,
            Timing.good => 1.15,
            Timing.perfect => 1.3,
          };
          for (final t in on.where((t) => t.up)) {
            if (s.power > 0) _hurt(h, t, h.state.mag, s.power, s.element, attack: how);
            if (s.heal > 0) _heal(t, (t.maxHp * s.heal * bonus).round());
            switch (s.effect) {
              case Effect.wall:
                (t as HeroFighter).wall = 3;
              case Effect.power:
                t.strong = 3;
              case Effect.weaken:
                t.soft = 3;
              case Effect.none:
                break;
            }
            if (s.effect != Effect.none) sim.puff(t.x, t.y - 14, 12, count: 10);
          }
          sim.cue(Sfx.chime3);
        }),
      );
    }

    final side = s.onFriends ? heroes : foes;
    final alive = side.where((f) => f.up).toList();
    if (s.all) return run(alive);
    _target(alive, (t) => run([t]));
  }

  void _useItem(Item i, HeroFighter t) {
    sim.count('items');
    party.bag[i] = party.bag[i]! - 1;
    menu = null;
    targets = const [];
    banner = '${i.title} for ${t.name}';
    switch (i) {
      case Item.bun:
        _heal(t, (t.maxHp * 0.6).round());
      case Item.tea:
        t.state.mp = math.min(t.state.maxMp, t.state.mp + (t.state.maxMp / 2).ceil());
        sim.puff(t.x, t.y - 14, 11, count: 10);
      case Item.bell:
        _heal(t, t.maxHp ~/ 2);
    }
    sim.cue(Sfx.chime2);
    _to(BattlePhase.pause);
  }

  void _heal(Fighter t, int n) {
    t.hp = math.min(t.maxHp, t.hp + n);
    sim
      ..puff(t.x, t.y - 14, 8, count: 10)
      ..say(t.x, t.y - 34, '+$n', color: 8);
  }

  // --- the foes -----------------------------------------------------------------------------

  void _foeTurn(FoeFighter f) {
    active = null;
    final moves = f.kind.moves;
    var m = moves[(f.turn++ + (f.boss == null ? f.sort : 0)) % moves.length];
    // Does not gather twice, nor heal when it is well.
    if ((f.gathered && m.gather) || (m.heal > 0 && f.hp > f.maxHp * 0.8)) m = moves[f.turn++ % moves.length];
    if (m.gather) {
      f.gathered = true;
      banner = '${f.name}: ${m.name}... watch out!';
      sim.puff(f.x, f.y - 16, 6, count: 14, sfx: Sfx.chime5);
      _fade(f);
      return _to(BattlePhase.pause);
    }
    if (m.heal > 0) {
      banner = '${f.name}: ${m.name}';
      _heal(f, (f.maxHp * m.heal).round());
      sim.cue(Sfx.chime2);
      _fade(f);
      return _to(BattlePhase.pause);
    }
    if (!m.strikes) return _trick(f, m);
    final alive = heroes.where((h) => h.up).toList();
    final ring = m.slow ? 78 : (m.times > 1 ? 40 : (m.trick == Trick.feint || m.trick == Trick.hush ? 70 : 52));
    final on = m.all ? alive : [_rng.pick(alive)];
    final big = f.gathered ? 1.7 : 1.0;
    f.gathered = false;
    _start(
      Strike(
        f,
        m.name,
        on,
        times: m.times,
        ring: sim.run.master ? masterRing(ring, boss: f.boss != null) : ring,
        element: m.element,
        trick: m.trick,
        (how) {
          for (final t in on) {
            if (t.up) _hurt(f, t, f.atk, m.power * big * (1 - 0.12 * math.min(4, sim.falls)), m.element, block: how);
            if (m.trick == Trick.sap && how == Timing.none) {
              t.state.mp = math.max(0, t.state.mp - t.state.maxMp ~/ 6);
            }
          }
          if (how == Timing.none) {
            sim.hits++;
          } else {
            blocks++;
            if (how != Timing.perfect) return;
            perfects++;
            sim.count('perfects');
          }
        },
      ),
    );
  }

  /// A turn without a strike that changes [f] itself.
  void _trick(FoeFighter f, Move m) {
    banner = '${f.name}: ${m.name}';
    if (m.trick == Trick.shell) {
      f.shell = 3;
      sim.say(f.x, f.y - 34, 'SHUT!', color: 3);
    } else {
      final k = f.kind;
      // Goes round the four elements, past the one it does not mind.
      var next = k.weak;
      do {
        next = Element.values[next.index % 4 + 1];
      } while (next == k.strong);
      f.kind = FoeKind(
        k.name,
        weak: next,
        strong: k.strong,
        hp: k.hp,
        atk: k.atk,
        def: k.def,
        spd: k.spd,
        moves: k.moves,
      );
      sim.say(f.x, f.y - 34, 'FEARS ${next.name.toUpperCase()}', color: 7);
    }
    sim.puff(f.x, f.y - 16, 12, count: 16, sfx: Sfx.chime5);
    _fade(f);
    _to(BattlePhase.pause);
  }

  /// One turn of [f] is over.
  void _fade(Fighter f) {
    if (f.soft > 0) f.soft--;
    if (f.strong > 0) f.strong--;
    if (f is HeroFighter && f.wall > 0) f.wall--;
    if (f is FoeFighter && f.shell > 0) f.shell--;
  }

  void _strike(StagePad pad) {
    final s = strike!..timer += 1;
    if (pad.thumbs) s.grace = 4;
    // Only the first press counts, so mashing does not help.
    if (s.pressed == null && s.timer > 8 && (pad.aDown || pad.taps.isNotEmpty)) {
      s.pressed = s.timer;
      if (s.timing == Timing.none) sim.cue(Sfx.tick);
    }
    // The rest of the bar is counted aloud.
    if (s.trick == Trick.hush) {
      final left = s.ring - s.timer;
      if (left == 36 || left == 24 || left == 12) sim.cue(Sfx.tick, haptic: Haptic.light);
    }
    if (s.timer < s.ring + Strike.late) return;
    final how = s.timing;
    if (how != Timing.none) {
      final t = s.targets.first;
      sim
        ..say(t.x, t.y - 46, how == Timing.perfect ? 'PERFECT!' : 'GOOD!', color: how == Timing.perfect ? 7 : 4)
        ..cue(how == Timing.perfect ? Sfx.chime4 : Sfx.chime1, haptic: Haptic.light);
    }
    s
      ..land(how)
      ..times -= 1
      ..timer = 0
      ..pressed = null;
    if (s.trick == Trick.hurry) s.ring = math.max(22, (s.ring * 0.84).round());
    if (s.times > 0 && s.targets.any((t) => t.up)) return;
    strike = null;
    _fade(s.actor);
    _to(BattlePhase.pause);
  }

  void _hurt(
    Fighter from,
    Fighter to,
    int power,
    double skill,
    Element element, {
    Timing attack = Timing.none,
    Timing block = Timing.none,
  }) {
    final foe = to is FoeFighter ? to : null;
    final hero = to is HeroFighter ? to : null;
    final factor = foe == null ? 1.0 : elementFactor(element, weak: foe.kind.weak, strong: foe.kind.strong);
    final n = damage(
      power: power,
      defence: foe?.def ?? hero!.state.def,
      skill: skill,
      element: factor * ((foe?.shell ?? 0) > 0 && factor <= 1 ? 0.4 : 1),
      attack: attack,
      block: block,
      guards: hero?.guards ?? false,
      wall: (hero?.wall ?? 0) > 0,
      boost: from.boost,
      roll: _roll,
    );
    if (n == 0) {
      sim.say(to.x, to.y - 34, 'DODGED', color: 11);
      return;
    }
    to
      ..hp = math.max(0, to.hp - n)
      ..flash = 14;
    sim
      ..puff(
        to.x,
        to.y - 14,
        factor > 1 ? 7 : 4,
        count: factor > 1 ? 18 : 9,
        sfx: foe != null ? Sfx.pop : Sfx.bump,
        shake: factor > 1 || foe == null ? 2 : 1,
        freeze: 3,
      )
      ..say(to.x, to.y - 34, '$n${factor > 1 ? '!' : ''}', color: factor > 1 ? 7 : (factor < 1 ? 3 : 4));
    if (!to.up) sim.puff(to.x, to.y - 12, 4, count: 24, sfx: Sfx.whoosh);
  }

  void _win() {
    var xp = 0;
    var coins = 0;
    for (final f in foes) {
      final worth = f.boss != null ? 8.0 : (f.elite ? 2.0 : 1.0);
      xp += ((20 + 12 * f.level) * 0.062 * worth).round();
      coins += ((3 + f.level) * worth).round();
    }
    party.coins += coins;
    sim.score += xp * 5;
    final lines = ['+$xp XP   +$coins buttons'];
    for (final h in party.heroes) {
      if (!h.awake) h.hp = math.max(1, h.maxHp ~/ 4);
      final before = h.skills.length;
      if (h.learn(xp)) {
        lines.add('${h.kind.name} is level ${h.level}!');
        if (h.skills.length > before) lines.add('${h.kind.name} learns ${h.skills.last.name}');
      }
      h.mp = math.min(h.maxMp, h.mp + (h.maxMp * 0.2).ceil());
    }
    report = lines;
    banner = 'Well done!';
    sim.cue(lines.length > 1 ? Sfx.levelUp : Sfx.success);
    _to(BattlePhase.won);
  }
}
