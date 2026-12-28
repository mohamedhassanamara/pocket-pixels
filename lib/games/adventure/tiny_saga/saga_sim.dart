import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/tile_world.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_battle.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_extras.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_foes.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_map.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_menu.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_rules.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_talk.dart';

/// A group of foes that walks to and fro on the map.
class Band {
  Band(this.tile, this.foes, {required this.sort, this.guard = false, this.boss = false});

  final (int, int) tile;
  final List<FoeFighter> Function() foes;

  /// Stands still in the way.
  final bool guard;
  final bool boss;

  /// Picture of the foe that is seen on the map.
  final int sort;
  double x = 0;
  double y = 0;
  bool beaten = false;

  /// Lets the party go for a moment after a lost battle.
  int calm = 0;
}

class SagaSim extends StageSim {
  SagaSim(super.run) {
    final mode = stage.mode?.id;
    place = mode == 'echo' ? 34 : (mode == 'well' ? 30 + stage.variant : stage.index);
    world = stage.isPost ? 5 : stage.world;
    map = SagaMap(SagaMaps.stages[place]);
    party = run.kind == PlayKind.room ? _guests() : Party.of(run.data);
    // Catches up with stages that were skipped.
    final least = stage.isPost ? 20 : (run.master ? kMasterFloor : floorLevel(stage.index));
    final gear = math.min(kMaxGear - 1, stage.isPost || run.master ? 5 : stage.world);
    for (final h in party.heroes) {
      if (h.level >= least || run.kind == PlayKind.room) continue;
      h
        ..level = least
        ..xp = 0
        ..weapon = math.max(h.weapon, gear)
        ..armour = math.max(h.armour, gear);
    }
    party.rest();
    level = mode == 'echo'
        ? 32
        : (mode == 'well'
              ? 23 + stage.variant * 2
              : (run.master ? masterLevel(stage.index, party.heroes) : foeLevel(stage.index)));
    if (run.options['solo'] case final solo?) {
      for (final (i, h) in party.heroes.indexed) {
        if (i != solo) h.hp = 0;
      }
    }
    final (sx, sy) = map.start;
    body = Body((sx + 0.5) * kSagaTile - 4, (sy + 0.5) * kSagaTile - 4, 8, 8);
    _homeX = body.x;
    _homeY = body.y;
    final rng = SeededRng(place * 31 + 7);
    for (final (i, t) in map.foes.indexed) {
      final n = 2 + (rng.nextInt(10) < (stage.isPost ? 8 : 3 + world) ? 1 : 0);
      final sorts = [for (var k = 0; k < n; k++) rng.nextInt(3)];
      final from = stage.isPost ? rng.nextInt(6) : world;
      bands.add(
        Band(t, sort: from * 3 + sorts.first, () => [for (final s in sorts) _foe(from, s, level - (i.isEven ? 0 : 1))]),
      );
    }
    final g = map.guardian;
    if (g != null) {
      final s = rng.nextInt(3);
      final from = stage.isPost ? stage.variant : world;
      bands.add(
        Band(
          g,
          guard: true,
          sort: from * 3 + s,
          () => [
            _foe(from, (s + 1) % 3, level - 1),
            if (stage.index > 3) _foe(from, (s + 2) % 3, level - 1),
            FoeFighter(_foes[from][s], level + 1, world: from, sort: s, elite: true),
          ],
        ),
      );
    }
    final b = map.boss;
    if (b != null) {
      final who = mode == 'echo' ? kFirstEcho : (run.master ? kMasterBosses : kSagaBosses)[world];
      bands.add(
        Band(b, boss: true, guard: true, sort: 0, () => [FoeFighter(who.first, level + 1, world: world, boss: who)]),
      );
    }
    if (run.master) {
      final spots = masterSpots(map, stage.index);
      brambles.addAll(spots.brambles);
      final s = rng.nextInt(3);
      bands.insert(
        0,
        Band(spots.band, sort: world * 3 + s, () => [for (var i = 0; i < 3; i++) _foe(world, (s + i) % 3, level - 1)]),
      );
    }
    for (final b in bands) {
      b
        ..x = (b.tile.$1 + 0.5) * kSagaTile
        ..y = (b.tile.$2 + 0.5) * kSagaTile;
    }
    _startAt(run.from);
    if (run.options['fight'] case final n?) meet(n < 0 ? bands.last : bands[n.toInt() % bands.length]);
  }

  /// The party of a challenge room is the same for everybody, whatever they
  /// have in their bags at home.
  Party _guests() {
    int option(String name, int or) => run.options[name]?.toInt() ?? or;
    final gear = option('gear', math.min(kMaxGear - 1, stage.world + 1));
    final p = Party()
      ..bag[Item.bun] = option('buns', 3)
      ..bag[Item.tea] = option('teas', 1)
      ..bag[Item.bell] = option('bells', 1);
    for (final h in p.heroes) {
      h
        ..level = option('level', run.master ? kMasterFloor + 1 : foeLevel(stage.index) + 1)
        ..weapon = gear
        ..armour = gear;
    }
    return p;
  }

  /// 1 starts at the last fire before the way out, with the key. Without a fire it is the beginning.
  void _startAt(int from) {
    final fire = map.fires.firstOrNull;
    if (from != 1 || fire == null) return;
    final (x, y) = [
      (fire.$1, fire.$2 + 1),
      (fire.$1 + 1, fire.$2),
      (fire.$1 - 1, fire.$2),
      (fire.$1, fire.$2 - 1),
    ].firstWhere((t) => !map.solid(t.$1, t.$2));
    body
      ..x = (x + 0.5) * kSagaTile - 4
      ..y = (y + 0.5) * kSagaTile - 4;
    _homeX = body.x;
    _homeY = body.y;
    lit = fire;
    key = map.key != null;
  }

  List<List<FoeKind>> get _foes => run.master ? kMasterFoes : kFoes;

  FoeFighter _foe(int world, int sort, int level) =>
      FoeFighter(_foes[world][sort], math.max(1, level), world: world, sort: sort);

  /// Which of the maps this is.
  late final int place;
  late final int world;

  /// Level of the foes.
  late final int level;
  late final SagaMap map;
  late final Party party;
  late final Body body;
  late final TileCollider _collider = TileCollider(kSagaTile, solid: map.solid);
  final List<Band> bands = [];
  SagaBattle? battle;
  Band? _against;
  SagaMenu? menu;

  /// Lines somebody says, shown one after the other.
  final List<(String, String)> talk = [];
  int _talkAge = 0;
  bool key = false;
  double lookX = 0;
  double lookY = 1;
  double walked = 0;
  bool moving = false;

  /// Where the party walked, for the two who follow.
  final List<(double, double)> trail = [];
  late double _homeX;
  late double _homeY;
  int _battles = 0;

  /// Tiles that prick, only in the Master Quest.
  final Set<(int, int)> brambles = {};
  (int, int)? _pricked;

  final Map<String, int> _counts = {};

  /// What the party did, for the rules of challenge rooms.
  @override
  Map<String, int> get counts => _counts;

  void count(String what) => _counts[what] = (_counts[what] ?? 0) + 1;

  /// Whether this room is one battle and nothing else.
  bool get _onlyFight => run.options.containsKey('fight');

  /// The spot whose fire burns.
  (int, int)? lit;

  @override
  int get hearts => 0;
  @override
  int get maxHearts => 0;
  @override
  (String, double)? get boss {
    final b = battle?.boss;
    return b == null ? null : (b.name, b.hp / b.maxHp);
  }

  @override
  double get progress => bands.isEmpty ? 0 : bands.where((b) => b.beaten).length / bands.length;

  (int, int) get tile => ((body.cx / kSagaTile).floor(), (body.cy / kSagaTile).floor());

  @override
  void step(StagePad pad) {
    if (battle != null) return _fight(pad);
    if (talk.isNotEmpty) {
      _talkAge++;
      if (_talkAge > 12 && (pad.aDown || pad.bDown || pad.taps.isNotEmpty)) {
        talk.removeAt(0);
        _talkAge = 0;
        cue(Sfx.tick);
      }
      return;
    }
    if (menu != null) {
      final sfx = menu!.step(pad);
      if (sfx != null) cue(sfx);
      return;
    }
    _walk(pad);
    _bands();
    if (battle != null) return;
    _touch();
    if (pad.aDown) _look();
  }

  // --- on the road ------------------------------------------------------------------------

  void _walk(StagePad pad) {
    moving = pad.x != 0 || pad.y != 0;
    if (!moving) return;
    lookX = pad.x;
    lookY = pad.y;
    final v = (pad.x != 0 && pad.y != 0 ? 0.7071 : 1) * 72 / 60;
    final (x, y) = (body.x, body.y);
    _collider
      ..moveX(body, pad.x * v)
      ..moveY(body, pad.y * v);
    if (body.x == x && body.y == y) _slide(pad);
    if (body.x == x && body.y == y) return;
    walked += v;
    trail.add((body.cx, body.cy));
    if (trail.length > 28) trail.removeAt(0);
  }

  /// Helps around corners that nearly fit.
  void _slide(StagePad pad) {
    final (tx, ty) = tile;
    if (pad.x == 0 && !map.solid(tx, ty + pad.y.toInt())) {
      _collider.moveX(body, ((tx + 0.5) * kSagaTile - body.cx).clamp(-1.0, 1.0));
    } else if (pad.y == 0 && !map.solid(tx + pad.x.toInt(), ty)) {
      _collider.moveY(body, ((ty + 0.5) * kSagaTile - body.cy).clamp(-1.0, 1.0));
    }
  }

  void _bands() {
    for (final b in bands) {
      if (b.beaten) continue;
      if (b.calm > 0) b.calm--;
      if (!b.guard) {
        final x = (b.tile.$1 + 0.5) * kSagaTile + math.sin(frame / 70 + b.tile.$1) * 16;
        if (!map.solid((x / kSagaTile).floor(), b.tile.$2)) b.x = x;
      }
      final near = b.boss ? 17.0 : 11.0;
      if (b.calm > 0 || (b.x - body.cx).abs() > near || (b.y - body.cy).abs() > near) continue;
      return meet(b);
    }
  }

  /// Starts the battle with [b].
  void meet(Band b) {
    _against = b;
    count('battles');
    battle = SagaBattle(this, party, b.foes(), seed: place * 100 + _battles++);
    moving = false;
    cue(b.boss ? Sfx.levelUp : Sfx.whoosh, shake: 2);
  }

  bool _at((int, int) t) => tile == t;

  void _touch() {
    if (brambles.contains(tile)) {
      if (_pricked != tile) _prick();
    } else {
      _pricked = null;
    }
    if (!stage.isPost) {
      for (final (i, s) in map.secrets.indexed) {
        if (secrets >> i & 1 == 1 || !_at(s)) continue;
        secrets |= 1 << i;
        score += 150;
        puff(body.cx, body.cy, 13, count: 18, sfx: Sfx.star, freeze: 4);
        say(body.cx, body.cy - 16, 'A LOST NOTE!', color: 7);
      }
    }
    final chest = map.chests.where(_at).firstOrNull;
    if (chest != null) {
      map.chests.remove(chest);
      count('chests');
      score += 50;
      final i = Item.values[(chest.$1 + chest.$2) % 3];
      final coins = 10 + level * 4;
      party.coins += coins;
      if (party.bag[i]! < kMaxItem) party.bag[i] = party.bag[i]! + 1;
      puff(body.cx, body.cy, 7, count: 18, sfx: Sfx.chime4);
      talk.add(('', '${i.title} and $coins buttons!'));
    }
    if (!key && map.key != null && _at(map.key!)) {
      key = true;
      puff(body.cx, body.cy, 7, count: 18, sfx: Sfx.levelUp);
      talk.add(('', 'The key to the gate!'));
    }
    if (key) {
      final (tx, ty) = tile;
      if (map.at(tx, ty - 1) == 'D') {
        map.cells[ty - 1][tx] = '.';
        puff(body.cx, body.cy - 12, 7, count: 16, sfx: Sfx.success);
      }
    }
    if (map.exit != null && _at(map.exit!)) _win();
  }

  /// Hurts everybody a little, but never puts anybody to sleep.
  void _prick() {
    _pricked = tile;
    hits++;
    count('brambles');
    for (final h in party.heroes) {
      if (h.awake) h.hp = math.max(1, h.hp - h.maxHp ~/ 12);
    }
    puff(body.cx, body.cy, 5, sfx: Sfx.bump, shake: 1);
    say(body.cx, body.cy - 16, 'OUCH!', color: 5);
  }

  void _win() {
    won = true;
    cue(Sfx.success);
    party.save(run.data);
  }

  /// What stands next to the party.
  (int, int)? get beside {
    final (tx, ty) = tile;
    for (final (dx, dy) in [
      (lookX.toInt(), 0),
      (0, lookY.toInt()),
      const (0, -1),
      const (1, 0),
      const (-1, 0),
      const (0, 1),
    ]) {
      if ((dx != 0 || dy != 0) && 'IPVFD'.contains(map.at(tx + dx, ty + dy))) return (tx + dx, ty + dy);
    }
    return null;
  }

  void _look() {
    final t = beside;
    if (t == null) return;
    cue(Sfx.select);
    _talkAge = 0;
    switch (map.at(t.$1, t.$2)) {
      case 'I':
        menu = SagaMenu('The inn', [
          Choice('SLEEP', _sleep, note: '${math.min(party.coins, innPrice)}', text: 'HP, MP and a safe spot'),
          Choice('LEAVE', _close),
        ], back: _close);
      case 'P':
        _shop();
      case 'F':
        party.rest();
        count('rests');
        _keep(t);
        talk.add(('', 'The fire warms everybody. All HP and MP are back.'));
      case 'V':
        final n = map.folk.indexOf(t);
        final lines = stage.isPost ? kWellTalk : kSagaTalk[world];
        talk.add(lines[(stage.isPost ? stage.variant : stage.slot * 2 + n) % lines.length]);
      case _:
        talk.add(('', 'Locked. The key must be somewhere near.'));
    }
  }

  int get innPrice => 4 + world * 3;

  void _close() => menu = null;

  void _keep((int, int) at) {
    lit = at;
    _homeX = body.x;
    _homeY = body.y;
    puff(body.cx, body.cy, 8, count: 16, sfx: Sfx.levelUp);
  }

  void _sleep() {
    count('rests');
    party
      ..coins -= math.min(party.coins, innPrice)
      ..rest();
    _keep(map.inn!);
    menu = null;
    talk.add(('Host', 'Slept like loaves, the three of you!'));
  }

  // --- the shop -------------------------------------------------------------------------------

  /// Best gear on sale here.
  int get tier => stage.isPost || run.master ? kMaxGear : world + 1;

  void _shop([int at = 0]) {
    final goods = <Choice>[
      for (final i in Item.values)
        Choice(
          i.title,
          () => _buy(i.price, () => party.bag[i] = party.bag[i]! + 1),
          note: '${i.price}',
          text: '${i.text}, have ${party.bag[i]}',
          open: party.coins >= i.price && party.bag[i]! < kMaxItem,
        ),
      for (final h in party.heroes) ...[
        if (h.weapon < tier)
          Choice(
            '${h.kind.weapon} +$tier',
            () => _buy(weaponPrice(tier), () => h.weapon = tier),
            note: '${weaponPrice(tier)}',
            text: '${h.kind.name} hits harder',
            open: party.coins >= weaponPrice(tier),
          ),
        if (h.armour < tier)
          Choice(
            '${h.kind.armour} +$tier',
            () => _buy(armourPrice(tier), () => h.armour = tier),
            note: '${armourPrice(tier)}',
            text: '${h.kind.name} gets hurt less',
            open: party.coins >= armourPrice(tier),
          ),
      ],
      Choice('LEAVE', _close),
    ];
    menu = SagaMenu('Shop: ${party.coins} buttons', goods, back: _close, index: math.min(at, goods.length - 1));
  }

  void _buy(int price, void Function() get) {
    final at = menu!.index;
    party.coins -= price;
    count('buys');
    get();
    cue(Sfx.chime3);
    _shop(at);
  }

  // --- battles ----------------------------------------------------------------------------------

  void _fight(StagePad pad) {
    final b = battle!..step(pad);
    if (b.phase != BattlePhase.over) return;
    final lost = b.heroes.every((h) => !h.up);
    battle = null;
    if (!lost) {
      _against!.beaten = true;
      if (_against!.boss || _onlyFight) _win();
      return;
    }
    if (_onlyFight) {
      failed = true;
      return;
    }
    // Back to the last bed or fire; nothing that was earned is lost, the bag
    // has the most needed again, and foes hit a little softer.
    falls++;
    party
      ..rest()
      ..bag[Item.bun] = math.max(party.bag[Item.bun]!, 3)
      ..bag[Item.bell] = math.max(party.bag[Item.bell]!, 1);
    body
      ..x = _homeX
      ..y = _homeY;
    trail.clear();
    for (final o in bands) {
      o.calm = 90;
    }
    talk.add(('Olli', 'Up we get. I kept some soup warm.'));
  }
}
