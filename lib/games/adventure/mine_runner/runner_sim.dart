import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_boss.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_extras.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_hero.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_tracks.dart';
import 'package:pocket_pixels/games/adventure/shared/ghost.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

class RunnerSim extends StageSim {
  RunnerSim(super.run) {
    endless = stage.isPost;
    world = stage.isPost ? 0 : stage.world;
    chase = stage.slot == 2 || stage.isBoss;
    outfit = run.data['outfit'] as String? ?? 'red';
    cart = run.data['cart'] as String? ?? 'wood';
    if (endless) {
      map = RunnerMap()..flat(6);
      _grow();
    } else {
      map = mapFor(run);
    }
    hero = RunnerHero(map);
    _hearts = maxHearts;
    if (run.from > 0 && run.from <= map.checks.length) {
      _nextCheck = run.from;
      _checkX = map.checks[run.from - 1] * kMine;
      hero.x = _checkX;
    }
  }

  /// The same moment once more. The bot of the tests looks ahead with it.
  RunnerSim.copy(RunnerSim o) : super(o.run) {
    endless = o.endless;
    world = o.world;
    chase = o.chase;
    outfit = o.outfit;
    cart = o.cart;
    map = RunnerMap.copy(o.map);
    hero = RunnerHero(map)..copyFrom(o.hero);
    _hearts = o._hearts;
    gems = o.gems;
    jumps = o.jumps;
    slides = o.slides;
    swings = o.swings;
    stomps = o.stomps;
    dash = o.dash;
    safeSteps = o.safeSteps;
    walked = o.walked;
    _checkX = o._checkX;
    _nextCheck = o._nextCheck;
    _unhurt = o._unhurt;
    balloon = o.balloon;
    _drag = o._drag;
    _lastY = o._lastY;
    _touch = o._touch;
    _low = o._low;
    _decided = o._decided;
    lead = o.lead;
    frame = o.frame;
    secrets = o.secrets;
    hits = o.hits;
    falls = o.falls;
    score = o.score;
    won = o.won;
    failed = o.failed;
    ruleBroken = o.ruleBroken;
    if (o.fight != null) fight = RunnerBoss.copy(this, o.fight!);
  }

  /// The tunnel of a run: in the Master Quest with more in the way, in a room
  /// perhaps only a few pieces of it.
  static RunnerMap mapFor(StageRun run) {
    var route = RunnerTracks.routes[run.stage.index];
    final take = run.options['take']?.toInt();
    if (take != null) {
      final skip = run.options['skip']?.toInt() ?? 0;
      route = route.replaceAll('|', '');
      route = route.substring(skip, math.min(route.length, skip + take));
    }
    final map = RunnerMap.of(route);
    if (run.master) addMasterDangers(map, run.stage);
    return map;
  }

  late final bool endless;
  late int world;

  /// Something big runs behind: it comes closer with every hit.
  late final bool chase;
  late final String outfit;
  late final String cart;
  late final RunnerMap map;
  late final RunnerHero hero;
  late final SeededRng rng = SeededRng(stage.index * 811 + 17);
  late int _hearts;
  int gems = 0;

  /// For the rules of challenge rooms.
  int jumps = 0;
  int slides = 0;
  int swings = 0;
  int stomps = 0;

  /// Against the clock, gems make her faster and a bump takes it all away.
  /// 0 is the speed of the campaign, 1 the most.
  double dash = 0;
  late final bool dashes = run.kind == PlayKind.trial || run.options.containsKey('dash');
  late final double _haste = (run.options['speed'] ?? 1).toDouble();
  int safeSteps = 0;
  int walked = 0;
  double _checkX = 30;
  int _nextCheck = 0;
  int _unhurt = 0;

  /// Steps left in the balloon that carries over a pit.
  int balloon = 0;
  RunnerBoss? fight;
  double _drag = 0;
  double _lastY = 0;
  int _touch = 0;
  bool _low = false;
  bool _decided = false;

  /// Distance of the pursuer: 0 is right behind.
  double lead = 1;

  static double speedOf(int world, {bool chase = false}) => (90.0 + world * 4) * (chase ? 1.06 : 1);
  double get speed => endless ? 90 + math.min(46, hero.x / 700) : _ownSpeed;

  double get _ownSpeed {
    final usual = speedOf(world, chase: chase && !stage.isBoss) * _haste;
    return dashes && fight == null ? usual * (1 + dash * kDash) : usual;
  }

  /// Where the runner stands on screen.
  static const double heroScreen = 46;
  double get camera => hero.x - heroScreen;
  int get checksPassed => _nextCheck;
  int get metres => (hero.x / 20).floor();

  @override
  int get hearts => _hearts;
  @override
  late final int maxHearts = run.options['hearts']?.toInt() ?? 4;
  @override
  (String, double)? get boss => fight?.bar;
  @override
  double get progress => endless ? (metres / 2000).clamp(0, 1) : (hero.x / map.width).clamp(0, 1);

  @override
  Map<String, int> get counts => {
    'gems': gems,
    'jumps': jumps,
    'slides': slides,
    'swings': swings,
    'stomps': stomps,
    'fossils': [for (var i = 0; i < 3; i++) secrets >> i & 1].fold(0, (a, b) => a + b),
  };

  /// 0 cart, 1 on the rope, 2 slide, 3 in the air, 4 running.
  int get heroPose => hero.onRail
      ? 0
      : hero.ring != null
      ? 1
      : hero.slide > 0 && hero.grounded
      ? 2
      : !hero.grounded
      ? 3
      : 4;

  @override
  GhostPose get ghostPose => (x: hero.x, y: hero.y, pose: heroPose);

  /// Fossils the runner touches now, one bit each.
  static int fossilsAt(RunnerMap map, RunnerHero h) {
    var bits = 0;
    for (final (i, (c, r)) in map.fossils.indexed) {
      if (((c + 0.5) * kMine - h.x).abs() > 12) continue;
      if (map.isRail(c)) {
        if ((h.y - kRailY[r]).abs() < 10) bits |= 1 << i;
      } else if (h.y > r * kMine - 4 && h.y - h.height < (r + 1) * kMine + 4) {
        bits |= 1 << i;
      }
    }
    return bits;
  }

  void _grow() {
    final far = map.length;
    final keys = far < 300 ? 'abcdfghi' : (far < 900 ? 'abcdefghijkmsnoq' : 'abcdefghijklmnopqstuw');
    if (rng.nextInt(7) == 0) {
      for (var i = 0; i < 2; i++) {
        map.add('${1 + rng.nextInt(6)}');
      }
    } else {
      map.add(keys[rng.nextInt(keys.length)]);
    }
  }

  @override
  void step(StagePad pad) {
    if (safeSteps > 0) safeSteps--;
    if (balloon > 0) balloon--;
    _unhurt++;
    lead += ((_hearts / maxHearts) - lead) * 0.03;
    // Getting away from the pursuer for a while gives a heart back.
    if (chase && _hearts < maxHearts && _unhurt > 720) {
      _hearts++;
      _unhurt = 0;
      puff(hero.x, hero.y - 20, 5, sfx: Sfx.chime3);
    }
    walked++;
    if (dashes) {
      if (frame == 1) say(hero.x + 66, kFloorY - 78, 'GEMS = SPEED', color: 11);
      dash = math.max(0, dash - kDashFades);
    }
    final t = _advance(_read(pad));
    if (t.jumped) jumps++;
    if (t.slid) slides++;
    if (t.hooked) swings++;
    if (t.jumped) cue(hero.onRail ? Sfx.tick : Sfx.whoosh);
    if (t.slid) cue(Sfx.tick);
    if (t.landed) puff(hero.x, hero.y, 14, count: 3);
    if (t.hooked) cue(Sfx.select, haptic: Haptic.light);
    if (t.stomped) {
      final (c, r) = t.creature!;
      map.set(c, r, '.');
      stomps++;
      score += 30;
      gems += 3;
      puff(hero.x, hero.y, 7, count: 12, sfx: Sfx.pop, freeze: 3);
    }
    if (t.fell) {
      hurt();
      hero
        ..y = kFloorY - 70
        ..vy = 0
        ..ring = null;
      balloon = 50;
    } else if (t.hurt) {
      hurt();
    }
    _collect();
    if (endless) {
      while (map.length < hero.x / kMine + 40) {
        _grow();
      }
      world = metres ~/ 250 % 6;
      score = metres;
      return;
    }
    if (_nextCheck < map.checks.length && hero.x > map.checks[_nextCheck] * kMine) {
      _checkX = map.checks[_nextCheck++] * kMine;
      _hearts = maxHearts;
      puff(hero.x, hero.y - 20, 8, count: 16, sfx: Sfx.levelUp);
      say(hero.x + 30, hero.y - 50, 'CHECKPOINT', color: 8);
    }
    if (map.bossAt >= 0) {
      if (fight == null && hero.x > map.bossAt * kMine) {
        fight = RunnerBoss(this, world);
        cue(Sfx.chime1, shake: 2);
      }
      fight?.step();
      if (fight != null) {
        while (map.length < hero.x / kMine + 40) {
          map.flat(8);
        }
      }
    } else if (hero.x > map.width - 90) {
      won = true;
      _bank();
    }
  }

  /// Fingers on the open play area: a swipe down slides, anything else jumps.
  /// The jump waits a moment, to tell the two apart; the buttons never wait.
  RunnerInput _read(StagePad pad) {
    var up = pad.aDown || (pad.y < 0 && _lastY >= 0) || (pad.taps.isNotEmpty && !_decided);
    var down = pad.bDown || (pad.y > 0 && _lastY <= 0);
    _lastY = pad.y;
    if (pad.touching) {
      _touch++;
      _drag += pad.drag.dy;
      if (_drag > 9) {
        down = true;
        _drag = 0;
        _low = true;
        _decided = true;
      } else if (_drag < -9 || (!_decided && _touch > 5 && _drag < 4)) {
        up = true;
        _drag = 0;
        _low = false;
        _decided = true;
      }
    } else {
      _touch = 0;
      _drag = 0;
      _low = false;
      _decided = false;
    }
    // A sleeping button does not wake up for a finger either.
    final banned = run.rule.banned;
    if (banned & 1 != 0) up = false;
    if (banned & 2 != 0) down = false;
    return RunnerInput(
      jump: up,
      hold: pad.a || pad.y < 0 || (pad.touching && !_low),
      slide: down,
      low: pad.b || pad.y > 0 || (pad.touching && _low),
    );
  }

  RunnerTouch _advance(RunnerInput i) {
    if (balloon > 0) {
      // Hangs on the balloon until there is ground below.
      hero
        ..x += speed * kStep
        ..grounded = false
        ..vy = 0
        ..onRail = false;
      final c = (hero.x / kMine).floor();
      if (balloon == 1 && !map.isRail(c) && !(map.solid(c, kFloor) && map.solid(c + 1, kFloor))) balloon = 2;
      if (map.isRail(c)) balloon = 0;
      return RunnerTouch();
    }
    return hero.step(speed, i);
  }

  void _collect() {
    final c = (hero.x / kMine).floor();
    for (var x = c - 1; x <= c + 1; x++) {
      if (x < 0 || x >= map.length) continue;
      final onRail = map.rail[x];
      for (var r = 0; r < map.columns[x].length; r++) {
        if (map.columns[x][r] != '*') continue;
        final cy = onRail ? kRailY[r] - 8 : (r + 0.5) * kMine;
        if ((hero.y - hero.height / 2 - cy).abs() > hero.height / 2 + 7) continue;
        map.set(x, r, onRail ? '-' : '.');
        gems++;
        dash = math.min(1, dash + kDashGem);
        if (!endless) score += 10;
        puff((x + 0.5) * kMine, cy, 11, count: 4, sfx: gems.isEven ? Sfx.chime2 : Sfx.chime3);
      }
    }
    final found = fossilsAt(map, hero) & ~secrets;
    if (found == 0) return;
    secrets |= found;
    score += 150;
    puff(hero.x, hero.y - 16, 14, count: 20, sfx: Sfx.star, freeze: 4);
    say(hero.x + 10, hero.y - 40, 'FOSSIL!', color: 7);
  }

  void hurt() {
    if (safeSteps > 0 || won) return;
    hits++;
    dash = 0;
    _hearts--;
    _unhurt = 0;
    safeSteps = mercy(90);
    puff(hero.x, hero.y - 12, 5, count: 14, sfx: Sfx.fail, shake: 3, freeze: 6);
    if (_hearts > 0) return;
    if (endless) {
      won = true;
      _bank();
      return;
    }
    falls++;
    _hearts = maxHearts;
    safeSteps = mercy(100);
    balloon = 0;
    fight = null;
    hero
      ..x = _checkX
      ..y = kFloorY
      ..vy = 0
      ..slide = 0
      ..ring = null
      ..onRail = false
      ..grounded = true;
    lead = 1;
  }

  /// Gems are money for the outfitter.
  void _bank() => run.data['gems'] = ((run.data['gems'] as num?) ?? 0).toInt() + gems;

  void bossBeaten() {
    fight = null;
    gems += 25;
    won = true;
    _bank();
  }

  /// Test hook: jumps to the boss.
  void toBoss() {
    _nextCheck = map.checks.length;
    hero
      ..x = map.bossAt * kMine + 1
      ..y = kFloorY;
  }
}
