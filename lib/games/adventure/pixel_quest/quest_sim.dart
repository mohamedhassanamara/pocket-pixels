import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_boss.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_hero.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_map.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_stages.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/tile_world.dart';

enum FoeKind { walk, hop, fly, drop, roll, shoot, ghost, pop }

/// Behaviour of the four creatures `1`-`4` in each world.
const List<List<FoeKind>> kFoes = [
  [FoeKind.walk, FoeKind.fly, FoeKind.hop, FoeKind.shoot],
  [FoeKind.walk, FoeKind.drop, FoeKind.roll, FoeKind.shoot],
  [FoeKind.roll, FoeKind.fly, FoeKind.pop, FoeKind.shoot],
  [FoeKind.walk, FoeKind.drop, FoeKind.hop, FoeKind.shoot],
  [FoeKind.walk, FoeKind.fly, FoeKind.hop, FoeKind.shoot],
  [FoeKind.walk, FoeKind.ghost, FoeKind.roll, FoeKind.shoot],
];

/// Creatures you must not jump on, by world: index into [kFoes].
const List<int?> kSpiky = [null, 2, 2, null, 0, null];

class Foe {
  Foe(this.type, this.kind, this.body, {required this.spiky}) : homeX = body.x, homeY = body.y;

  /// 0-3, picks the picture.
  final int type;
  final FoeKind kind;
  final Body body;
  final bool spiky;
  final double homeX;
  final double homeY;
  double dir = -1;
  int timer = 0;

  /// 0 normal; other values depend on the kind (warning, rushing, dizzy).
  int mode = 0;
  bool gone = false;

  /// Hidden creatures neither hurt nor can be hit.
  bool get hidden => kind == FoeKind.pop && mode == 0;
  bool get warning => mode == 1;
}

/// Something thrown.
class Shot {
  Shot(this.x, this.y, this.vx, this.vy, {this.gravity = 0, this.friendly = false, this.life = 240, this.size = 6});

  double x;
  double y;
  double vx;
  double vy;
  final double gravity;
  final bool friendly;
  int life;
  final double size;
}

class Item {
  Item(this.body);

  final Body body;
}

class Mover {
  Mover(this.x0, this.y0, this.reach, {required this.vertical});

  final double x0;
  final double y0;
  final double reach;
  final bool vertical;
  double x = 0;
  double y = 0;
  static const double width = kTile * 3;

  void at(double time) {
    final turn = reach <= 0 ? 0.0 : (1 - math.cos(time * 60 / math.max(30, reach) * 0.9)) / 2 * reach;
    x = x0 + (vertical ? 0 : turn);
    y = y0 + (vertical ? turn : 0);
  }
}

enum QuestPower { small, big, spark }

class QuestSim extends StageSim {
  QuestSim(super.run) : map = QuestMap.join(chunksFor(run.stage)) {
    world = run.stage.isPost ? (run.stage.mode!.id == 'blank' ? 5 : run.stage.variant) : run.stage.world;
    _load();
  }

  static List<String> chunksFor(StageSpec s) {
    if (s.mode?.id == 'blank') return ['start', ...QuestStages.blankPage[s.variant], 'bell'];
    if (s.mode != null) {
      final first = s.variant * kStagesPerWorld;
      return [
        'start',
        for (var i = 0; i < 4; i++) ...[if (i > 0) 'point', ...QuestStages.all[first + i]],
        'bell',
      ];
    }
    return [
      'start',
      ...QuestStages.all[s.index],
      if (s.isBoss) 'point' else 'bell',
      if (s.isBoss) ...['start', 'start'],
    ];
  }

  final QuestMap map;
  late final int world;
  late final QuestHero hero = QuestHero(map)..gone = tileGone;
  final List<Foe> foes = [];
  final List<Shot> shots = [];
  final List<Item> items = [];
  final List<Mover> movers = [];

  /// Crumbling tiles: steps left until they fall, then until they return.
  final Map<(int, int), int> crumbling = {};
  final Map<(int, int), int> bumped = {};
  final List<(int, int)> stars = [];
  QuestPower power = QuestPower.small;
  int coins = 0;
  int _hearts = 3;
  int safeSteps = 0;
  double checkX = 0;
  double checkY = 0;
  double _groundX = 0;
  double _groundY = 0;
  int bellAt = 0;
  int bellRung = -1;
  Mover? riding;
  QuestBoss? fight;

  /// Left edge of the boss arena in pixels, or -1.
  double arenaX = -1;
  static const double arenaWidth = 180;
  static const double floorY = (QuestMap.height - 2) * kTile;

  @override
  int get hearts => _hearts;
  @override
  int get maxHearts => 3;
  @override
  (String, double)? get boss => fight?.bar;
  @override
  double get progress => hero.body.cx / map.pixelWidth;

  Body get body => hero.body;
  bool get safe => safeSteps > 0;

  void _load() {
    for (var x = 0; x < map.width; x++) {
      for (var y = 0; y < QuestMap.height; y++) {
        final g = map.at(x, y);
        switch (g) {
          case '1' || '2' || '3' || '4':
            final type = int.parse(g) - 1;
            foes.add(
              Foe(type, kFoes[world][type], Body(x * kTile + 1, y * kTile + 2, 10, 10), spiky: kSpiky[world] == type),
            );
            map.set(x, y, '.');
          case '*':
            stars.add((x, y));
          case 'H' || 'V':
            var n = 1;
            while (map.at(g == 'H' ? x + n : x, g == 'H' ? y : y + n) == (g == 'H' ? '-' : '/')) {
              n++;
            }
            movers.add(Mover(x * kTile, y * kTile, (g == 'H' ? n - 3 : n - 1) * kTile, vertical: g == 'V')..at(0));
          case 'G':
            bellAt = x;
        }
      }
    }
    hero.place(3 * kTile, floorY);
    checkX = 3 * kTile;
    checkY = floorY;
    _groundX = checkX;
    _groundY = checkY;
    if (stage.isBoss) arenaX = map.pixelWidth - arenaWidth;
  }

  static const int blinkPeriod = 200;
  static const int blinkOn = 128;

  /// Steps into the period of a blinking group.
  int blinkPhase(String group) => (frame + (group == 'd' ? blinkPeriod ~/ 2 : 0)) % blinkPeriod;

  bool tileGone(int x, int y) {
    final g = map.at(x, y);
    if (g == 'c') return (crumbling[(x, y)] ?? 1) < 0;
    if (g == 'b' || g == 'd') return blinkPhase(g) >= blinkOn;
    return false;
  }

  void heal() {
    if (_hearts < maxHearts) _hearts++;
  }

  @override
  void step(StagePad pad) {
    if (bellRung >= 0) {
      if (++bellRung > 70) won = true;
      return;
    }
    if (safeSteps > 0) safeSteps--;
    _moveMovers();
    final push = fight?.wind ?? 0;
    final t = hero.step(pad, onPlatform: riding != null, push: push);
    if (t.jumped) {
      riding = null;
      cue(Sfx.select);
    }
    if (t.landed) puff(body.cx, body.bottom, 3, count: 3);
    if (t.sprung) cue(Sfx.whoosh, haptic: Haptic.light);
    if (t.block != null) _hitBlock(t.block!);
    _ride();
    _pickUp();
    _crumble();
    if (fight == null || !fight!.closed) {
      if (hero.grounded && hero.map.at((body.cx / kTile).floor(), (body.bottom / kTile).floor()) != 'c') {
        _groundX = body.x;
        _groundY = body.bottom;
      }
    }
    if (pad.bDown && power == QuestPower.spark && shots.where((s) => s.friendly).length < 2) {
      shots.add(Shot(body.cx, body.y + 5, hero.left ? -150 : 150, 40, gravity: 620, friendly: true, life: 100));
      cue(Sfx.pop);
    }
    _moveFoes();
    _moveShots();
    _moveItems();
    if (arenaX >= 0) _boss();
    if (t.fell) {
      _fall();
    } else if (t.spikes) {
      hurt();
      if (!won) hero.body.vy = -200;
    }
  }

  void _moveMovers() {
    for (final m in movers) {
      final ox = m.x;
      final oy = m.y;
      m.at(time);
      if (identical(riding, m)) {
        hero.collider.moveX(body, m.x - ox);
        body.y += m.y - oy;
      }
    }
  }

  void _ride() {
    riding = null;
    if (body.vy < 0) return;
    for (final m in movers) {
      final over = body.right > m.x + 1 && body.x < m.x + Mover.width - 1;
      final gap = m.y - body.bottom;
      if (over && gap <= 1.5 && gap >= -7) {
        body
          ..y = m.y - body.h
          ..vy = 0;
        riding = m;
        return;
      }
    }
  }

  void _hitBlock((int, int) at) {
    final (x, y) = at;
    final g = map.at(x, y);
    bumped[at] = frame;
    final cx = (x + 0.5) * kTile;
    switch (g) {
      case '?':
        map.set(x, y, 'U');
        _coin(cx, y * kTile - 6);
      case 'P':
        map.set(x, y, 'U');
        items.add(Item(Body(x * kTile + 1, y * kTile - 11, 10, 10)..vx = hero.left ? -26 : 26));
        cue(Sfx.chime3);
      case 'B' when power != QuestPower.small:
        map.set(x, y, '.');
        puff(cx, (y + 0.5) * kTile, 15, count: 10, sfx: Sfx.bump, shake: 1);
        score += 5;
      default:
        cue(Sfx.bump);
    }
    // A creature standing on the block is knocked off.
    for (final f in foes) {
      if (!f.gone && f.body.touches(x * kTile, y * kTile - 4, kTile, 4)) _poof(f);
    }
  }

  void _coin(double x, double y) {
    coins++;
    score += 10;
    puff(x, y, 7, count: 4, sfx: Sfx.tick);
    if (coins % 40 == 0) {
      heal();
      say(x, y - 8, '+HEART', color: 13);
    }
  }

  void _pickUp() {
    for (var tx = (body.x / kTile).floor(); tx <= (body.right / kTile).floor(); tx++) {
      for (var ty = (body.y / kTile).floor(); ty <= ((body.bottom - 1) / kTile).floor(); ty++) {
        final cx = (tx + 0.5) * kTile;
        final cy = (ty + 0.5) * kTile;
        switch (map.at(tx, ty)) {
          case 'o':
            map.set(tx, ty, '.');
            _coin(cx, cy);
          case '*':
            map.set(tx, ty, '.');
            secrets |= 1 << stars.indexWhere((s) => s.$1 == tx && s.$2 == ty);
            puff(cx, cy, 7, count: 16, sfx: Sfx.star);
            say(cx, cy - 10, 'STAR COIN', color: 7);
          case 'C':
            if (checkX < tx * kTile) {
              checkX = tx * kTile;
              checkY = (ty + 1) * kTile;
              heal();
              puff(cx, cy - 8, 8, count: 12, sfx: Sfx.levelUp);
            }
          case 'G' when bellRung < 0:
            _ring(cx, cy);
        }
      }
    }
    // The bell hangs high; its rope reaches the ground.
    if (bellAt > 0 && bellRung < 0 && body.cx >= (bellAt + 0.5) * kTile) _ring(body.cx, body.y - 14);
  }

  void _ring(double x, double y) {
    bellRung = 0;
    puff(x, y, 7, count: 24, sfx: Sfx.levelUp, shake: 1);
  }

  void _crumble() {
    if (hero.grounded) {
      final ty = (body.bottom / kTile).floor();
      for (var tx = ((body.x + 1) / kTile).floor(); tx <= ((body.right - 1) / kTile).floor(); tx++) {
        if (map.at(tx, ty) == 'c' && !crumbling.containsKey((tx, ty))) {
          crumbling[(tx, ty)] = 28;
          cue(Sfx.tick);
        }
      }
    }
    crumbling
      ..updateAll((k, v) => v - 1)
      ..removeWhere((k, v) => v < -170);
  }

  // --- creatures -------------------------------------------------------------

  bool _wall(double x, double y) => map.solid((x / kTile).floor(), (y / kTile).floor());
  bool _floor(double x, double y) {
    final g = map.at((x / kTile).floor(), (y / kTile).floor());
    return QuestMap.isSolid(g) || g == '=';
  }

  /// Walks and turns at walls and ledges; true when it had to turn.
  bool _walk(Foe f, double speed, {bool ledges = true}) {
    final b = f.body;
    final nx = b.x + f.dir * speed * kStep;
    final front = f.dir > 0 ? nx + b.w : nx;
    if (_wall(front, b.cy) || (ledges && !_floor(front, b.bottom + 2))) {
      f.dir = -f.dir;
      return true;
    }
    b.x = nx;
    return false;
  }

  void _settle(Foe f) {
    final b = f.body;
    b.vy = math.min(b.vy + 900 * kStep, 300);
    if (TileCollider(kTile, solid: map.solid, oneWay: (x, y) => map.at(x, y) == '=').moveY(b, b.vy * kStep) != 0) {
      b.vy = 0;
    }
  }

  void _moveFoes() {
    for (final f in foes) {
      final b = f.body;
      final dx = body.cx - b.cx;
      if (f.gone || dx.abs() > 150) continue;
      f.timer++;
      switch (f.kind) {
        case FoeKind.walk:
          _settle(f);
          _walk(f, 22);
        case FoeKind.hop:
          _settle(f);
          if (b.vy != 0 || !_floor(b.cx, b.bottom + 1)) {
            _walk(f, 34, ledges: false);
          } else if (f.timer % 80 > 60) {
            f.mode = 1;
          } else if (f.timer % 80 == 0) {
            f.mode = 0;
            f.dir = dx.sign;
            // Only hop where there is ground to land on.
            b.vy = _floor(b.cx + f.dir * 22, b.bottom + 2) ? -210 : -150;
            if (b.vy > -200) f.dir = 0;
          }
        case FoeKind.fly:
          b
            ..x = f.homeX + math.sin(f.timer / 38) * 26
            ..y = f.homeY + math.sin(f.timer / 17) * 7;
          f.dir = math.cos(f.timer / 38);
        case FoeKind.drop:
          switch (f.mode) {
            case 0:
              if (dx.abs() < 30 && body.y > b.y) {
                f
                  ..mode = 1
                  ..timer = 0;
              }
            case 1:
              if (f.timer > 22) f.mode = 2;
            case 2:
              _settle(f);
              if (b.vy == 0) {
                f
                  ..mode = 3
                  ..timer = 0;
              }
            default:
              if (f.timer > 50) b.y = math.max(f.homeY, b.y - 0.5);
              if (b.y == f.homeY) f.mode = 0;
          }
        case FoeKind.roll:
          _settle(f);
          switch (f.mode) {
            case 0:
              _walk(f, 18);
              if (dx.abs() < 72 && (body.bottom - b.bottom).abs() < 14) {
                f
                  ..mode = 1
                  ..dir = dx.sign
                  ..timer = 0;
              }
            case 1:
              if (f.timer > 26) f.mode = 2;
            case 2:
              if (_walk(f, 104) || f.timer > 110) {
                f
                  ..mode = 3
                  ..timer = 0;
              }
            default:
              if (f.timer > 70) f.mode = 0;
          }
        case FoeKind.shoot:
          _settle(f);
          f.dir = dx.sign;
          final beat = f.timer % 140;
          f.mode = beat > 108 ? 1 : 0;
          if (beat == 139 && dx.abs() < 120) {
            shots.add(Shot(b.cx, b.y, (dx / 1.05).clamp(-85, 85), -170, gravity: 330));
            cue(Sfx.pop);
          }
        case FoeKind.ghost:
          final seen = (dx < 0) != hero.left;
          f.mode = seen ? 0 : 1;
          if (!seen) {
            final d = math.max(1, math.sqrt(dx * dx + math.pow(body.cy - b.cy, 2)));
            b
              ..x += dx / d * 24 * kStep
              ..y += (body.cy - b.cy) / d * 24 * kStep;
          }
          f.dir = dx.sign;
        case FoeKind.pop:
          final beat = f.timer % 170;
          f.mode = beat < 70 ? 0 : (beat < 96 ? 1 : 2);
      }
      if (!f.hidden && f.mode != 1 || f.kind != FoeKind.pop) _meet(f);
    }
  }

  void _meet(Foe f) {
    final b = f.body;
    if (f.hidden || !body.overlaps(b)) return;
    final above = body.vy > 20 && body.bottom - b.y < 9;
    if (above && !f.spiky) {
      _poof(f);
      _bounce();
    } else {
      hurt();
    }
  }

  void _bounce() {
    body.vy = hero.buffer > 0 ? -QuestHero.jumpSpeed : -215;
    hero.buffer = 0;
  }

  void _poof(Foe f) {
    f.gone = true;
    score += 50;
    puff(f.body.cx, f.body.cy, 4, count: 12, sfx: Sfx.pop, freeze: 4);
  }

  void _moveShots() {
    for (final s in shots) {
      s
        ..vy += s.gravity * kStep
        ..x += s.vx * kStep
        ..y += s.vy * kStep
        ..life -= 1;
      if (s.friendly) {
        if (_floor(s.x, s.y + 3) && s.vy > 0) {
          s
            ..vy = -150
            ..y = ((s.y + 3) / kTile).floor() * kTile - 3;
        }
        if (_wall(s.x + s.vx.sign * 3, s.y)) s.life = 0;
        for (final f in foes) {
          if (!f.gone && !f.hidden && f.body.touches(s.x - 3, s.y - 3, 6, 6)) {
            _poof(f);
            s.life = 0;
          }
        }
        if (fight?.spark(s.x, s.y) ?? false) s.life = 0;
      } else {
        if (s.gravity > 0 && s.vy > 0 && _wall(s.x, s.y)) {
          s.life = 0;
          puff(s.x, s.y, 3, count: 4);
        }
        final r = s.size / 2;
        if (s.life > 0 && body.touches(s.x - r, s.y - r, s.size, s.size)) {
          s.life = 0;
          hurt();
        }
      }
      if (s.y > QuestMap.height * kTile + 20) s.life = 0;
    }
    shots.removeWhere((s) => s.life <= 0);
  }

  void _moveItems() {
    final c = TileCollider(kTile, solid: map.solid, oneWay: (x, y) => map.at(x, y) == '=');
    items.removeWhere((it) {
      final b = it.body;
      b.vy = math.min(b.vy + 700 * kStep, 240);
      if (c.moveX(b, b.vx * kStep)) b.vx = -b.vx;
      if (c.moveY(b, b.vy * kStep) == 1) b.vy = 0;
      if (b.y > 300) return true;
      if (!b.overlaps(body)) return false;
      if (power == QuestPower.spark) {
        heal();
        score += 100;
      } else {
        power = QuestPower.values[power.index + 1];
        say(b.cx, b.y - 8, power == QuestPower.big ? 'BIG!' : 'SPARKS!', color: 7);
      }
      puff(b.cx, b.cy, 13, count: 14, sfx: Sfx.levelUp, freeze: 8);
      return true;
    });
  }

  // --- trouble ---------------------------------------------------------------

  void hurt() {
    if (safe || won || bellRung >= 0) return;
    hits++;
    safeSteps = 80;
    puff(body.cx, body.cy, 5, count: 10, sfx: Sfx.fail, shake: 2, freeze: 5);
    if (power != QuestPower.small) {
      power = QuestPower.small;
      return;
    }
    _hearts--;
    if (_hearts <= 0) _toCheckpoint();
  }

  /// A fall costs a heart and puts the hero back on the last firm ground.
  void _fall() {
    if (safe && _hearts == 1) safeSteps = 0;
    final before = falls;
    safeSteps = 0;
    hurt();
    if (falls != before) return;
    hero.place(_groundX, _groundY);
    riding = null;
  }

  void _toCheckpoint() {
    falls++;
    _hearts = maxHearts;
    safeSteps = 90;
    shots.clear();
    hero.place(checkX, checkY);
    riding = null;
    final f = fight;
    if (f != null) {
      fight = null;
      _gate('.');
      f.closed = false;
    }
  }

  /// A walker the boss calls into the arena.
  Foe calledFoe(double x) {
    final kind = kSpiky[world] == 0 ? FoeKind.hop : kFoes[world][0];
    return Foe(0, kind, Body(x - 5, floorY - 40, 10, 10), spiky: false)..dir = body.cx < x ? -1 : 1;
  }

  // --- the boss --------------------------------------------------------------

  void _gate(String g) {
    final x = (arenaX / kTile).floor();
    for (var y = 0; y < QuestMap.height - 2; y++) {
      map.set(x, y, g);
    }
  }

  void _boss() {
    if (fight == null && body.x > arenaX + kTile * 2) {
      _gate('X');
      fight = QuestBoss(this, world)..closed = true;
      cue(Sfx.bump, shake: 2);
    }
    fight?.step();
  }

  /// Test hook: starts the fight at once.
  void enterArena({double at = 90}) {
    hero
      ..place(arenaX + at, floorY)
      ..grounded = true;
    checkX = arenaX - 60;
    _boss();
  }
}
