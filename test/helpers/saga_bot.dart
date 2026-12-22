import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_battle.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_map.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_rules.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_sim.dart';

/// Plays Tiny Saga. Every [every]th ring is met, the others are missed; 1 is a
/// master, 0 never presses.
class SagaBot {
  SagaBot(this.s, {this.every = 2, this.wait = 25, this.perfect = false, this.sneaks = false});

  final SagaSim s;
  final int every;

  /// Whether the rings are met to the step.
  final bool perfect;

  /// Walks around foes where there is room.
  final bool sneaks;

  /// Steps to think about a menu.
  final int wait;
  int _rings = 0;
  int _think = 0;
  Strike? _last;
  int _lastTimes = 0;

  void _step([StagePad pad = StagePad.none]) {
    s
      ..advance(pad)
      ..cues.clear();
  }

  /// Fights until the battle is over.
  void fight() {
    while (s.battle != null && !s.won && !s.failed) {
      final b = s.battle!;
      final strike = b.strike;
      if (b.phase == BattlePhase.strike && strike != null) {
        if (!identical(strike, _last) || _lastTimes != strike.times) {
          _rings++;
          _last = strike;
          _lastTimes = strike.times;
        }
        final hit = every > 0 && _rings % every == 0 && strike.timer == strike.ring - (perfect ? 1 : 6);
        _step(StagePad(pressed: hit ? 1 : 0));
        continue;
      }
      if (b.phase == BattlePhase.choose && ++_think >= wait) {
        _think = 0;
        _choose(b);
      }
      _step(StagePad(pressed: b.phase == BattlePhase.won && b.timer > 60 ? 1 : 0));
    }
  }

  void _choose(SagaBattle b) {
    final h = b.active!;
    final party = b.party;
    // Keeps to the rule of a challenge room.
    bool may(String what) => (s.counts[what] ?? 0) < (s.run.rule.most[what] ?? 1 << 30);
    bool target(int i) {
      if (b.phase != BattlePhase.choose) return true;
      b.menu!.items[i].pick();
      return true;
    }

    bool item(Item i, List<HeroFighter> among, HeroFighter on) {
      if (party.bag[i]! <= 0 || !may('items')) return false;
      b.menu!.choose('ITEM');
      b.menu!.choose(i.title);
      return target(among.indexOf(on));
    }

    bool skill(String name, [int? on]) {
      final k = h.state.skills.where((k) => k.name == name).firstOrNull;
      if (k == null || h.state.mp < k.cost || !may('skills')) return false;
      b.menu!.choose('SKILL');
      b.menu!.choose(name);
      return on == null || target(on);
    }

    final up = b.heroes.where((f) => f.up).toList();
    final down = b.heroes.where((f) => !f.up).toList();
    final hurt = [...up]..sort((x, y) => (x.hp / x.maxHp).compareTo(y.hp / y.maxHp));
    final weakest = hurt.first;
    final foes = b.foes.where((f) => f.up).toList();
    final big = b.boss != null;
    if (down.isNotEmpty && item(Item.bell, down, down.first)) return;
    if (h.name == 'Olli') {
      if (hurt.where((f) => f.hp < f.maxHp * 0.6).length > 1 && skill('Feast')) return;
      if (weakest.hp < weakest.maxHp * 0.5 && skill('Warm Bun', up.indexOf(weakest))) return;
    }
    if (weakest.hp < weakest.maxHp * 0.35 && item(Item.bun, up, weakest)) return;
    if (big && h.state.mp < 4 && item(Item.tea, up, h)) return;
    if (big && h.wall == 0 && skill('Bulwark')) return;
    if (big && h.strong == 0 && skill('Overclock')) return;
    if (big && foes.first.soft == 0 && skill('Lullaby')) return;
    for (final k in h.state.skills.toList().reversed) {
      if (k.power == 0 || h.state.mp < k.cost) continue;
      final on = foes.indexWhere((f) => f.kind.weak == k.element);
      if (on < 0) continue;
      if (k.all && foes.length < 2) continue;
      if (skill(k.name, k.all ? null : on)) return;
    }
    b.menu!.choose('ATTACK');
    final low = foes.reduce((x, y) => x.hp <= y.hp ? x : y);
    target(foes.indexOf(low));
  }

  /// Walks to a tile, fighting whatever is met. False when there is no way or
  /// it takes far too long.
  bool walk((int, int) to, {bool beside = false}) {
    for (var n = 0; n < 60 * 600; n++) {
      if (s.won) return true;
      if (s.failed) return false;
      if (s.battle != null) {
        fight();
        continue;
      }
      if (s.talk.isNotEmpty) {
        _step(StagePad(pressed: s.frame % 40 == 0 ? 1 : 0));
        continue;
      }
      final around = {
        ...s.brambles,
        if (sneaks)
          for (final b in s.bands)
            if (!b.beaten && !b.guard)
              for (var dy = -1; dy <= 1; dy++)
                for (var dx = -3; dx <= 3; dx++) (b.tile.$1 + dx, b.tile.$2 + dy),
      };
      final path =
          way(s.map, s.tile, to, beside: beside, avoid: around) ??
          way(s.map, s.tile, to, beside: beside, avoid: s.brambles) ??
          way(s.map, s.tile, to, beside: beside);
      if (path == null) return false;
      if (path.isEmpty) return true;
      final (tx, ty) = path.first;
      final dx = (tx + 0.5) * kSagaTile - s.body.cx;
      final dy = (ty + 0.5) * kSagaTile - s.body.cy;
      if (tx != s.tile.$1) {
        _step(dy.abs() > 1.3 ? StagePad(y: dy.sign) : StagePad(x: dx.sign));
      } else {
        _step(dx.abs() > 1.3 ? StagePad(x: dx.sign) : StagePad(y: dy.sign));
      }
    }
    return false;
  }

  /// Uses what stands at a tile.
  bool use((int, int) t) {
    if (!walk(t, beside: true)) return false;
    _step(StagePad(x: (t.$1 - s.tile.$1).toDouble(), y: (t.$2 - s.tile.$2).toDouble()));
    _step(const StagePad(pressed: 1));
    return true;
  }

  /// Buys gear first, then buns and bells.
  void goShopping() {
    final at = s.map.shop;
    if (at == null || !use(at)) return;
    for (var n = 0; n < 40; n++) {
      final m = s.menu!;
      final gear = m.items.indexWhere((c) => c.open && c.label.contains('+'));
      final p = s.party;
      final need = [
        if (p.bag[Item.bun]! < 6) Item.bun.title,
        if (p.bag[Item.bell]! < 2) Item.bell.title,
        if (p.bag[Item.tea]! < 3) Item.tea.title,
      ];
      if (gear >= 0) {
        m.items[gear].pick();
      } else if (!need.any(m.choose)) {
        break;
      }
    }
    s.menu!.choose('LEAVE');
  }

  /// The whole stage. Says what went wrong, or null.
  String? play({bool notes = true, bool shop = true, bool rest = true}) {
    if (s.battle != null) {
      fight();
      return s.won ? null : 'lost the battle';
    }
    if (shop) goShopping();
    if (notes) {
      for (final n in s.map.secrets) {
        if (!walk(n)) return 'no way to the note at $n';
      }
      for (final c in s.map.chests.toList()) {
        if (!walk(c)) return 'no way to the chest at $c';
      }
    }
    if (s.map.key != null && !s.key && !walk(s.map.key!)) return 'no way to the key';
    if (rest && s.map.fires.isNotEmpty && !use(s.map.fires.last)) return 'no way to the fire';
    final end = s.map.exit ?? s.map.boss!;
    if (!walk(end)) return 'no way out';
    return s.won ? null : 'does not end';
  }

  /// Tiles from [from] to [to]; gates count as open once there is the key.
  static List<(int, int)>? way(
    SagaMap map,
    (int, int) from,
    (int, int) to, {
    bool beside = false,
    Set<(int, int)> avoid = const {},
  }) {
    bool done((int, int) p) => beside ? (p.$1 - to.$1).abs() + (p.$2 - to.$2).abs() == 1 : p == to;
    if (done(from)) return const [];
    final back = <(int, int), (int, int)>{from: from};
    var edge = [from];
    while (edge.isNotEmpty) {
      final next = <(int, int)>[];
      for (final p in edge) {
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final q = (p.$1 + dx, p.$2 + dy);
          final shut = map.solid(q.$1, q.$2) && map.at(q.$1, q.$2) != 'D';
          if (shut || back.containsKey(q) || (avoid.contains(q) && q != to)) continue;
          back[q] = p;
          if (done(q)) {
            final out = [q];
            while (back[out.last] != from) {
              out.add(back[out.last]!);
            }
            return out.reversed.toList();
          }
          next.add(q);
        }
      }
      edge = next;
    }
    return null;
  }
}
