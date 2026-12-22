import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_boss.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_hero.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_tracks.dart';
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
      map = RunnerMap.of(RunnerTracks.routes[stage.index]);
    }
    hero = RunnerHero(map);
    _hearts = maxHearts;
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
  double get speed => endless ? 90 + math.min(46, hero.x / 700) : speedOf(world, chase: chase && !stage.isBoss);

  /// Where the runner stands on screen.
  static const double heroScreen = 46;
  double get camera => hero.x - heroScreen;
  int get checksPassed => _nextCheck;
  int get metres => (hero.x / 20).floor();

  @override
  int get hearts => _hearts;
  @override
  int get maxHearts => 4;
  @override
  (String, double)? get boss => fight?.bar;
  @override
  double get progress => endless ? (metres / 2000).clamp(0, 1) : (hero.x / map.width).clamp(0, 1);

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
    final t = _advance(_read(pad));
    if (t.jumped) cue(hero.onRail ? Sfx.tick : Sfx.whoosh);
    if (t.slid) cue(Sfx.tick);
    if (t.landed) puff(hero.x, hero.y, 14, count: 3);
    if (t.hooked) cue(Sfx.select, haptic: Haptic.light);
    if (t.stomped) {
      final (c, r) = t.creature!;
      map.columns[c][r] = '.';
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
      final col = map.columns[x];
      for (var r = 0; r < col.length; r++) {
        if (col[r] != '*') continue;
        final cy = onRail ? kRailY[r] - 8 : (r + 0.5) * kMine;
        if ((hero.y - hero.height / 2 - cy).abs() > hero.height / 2 + 7) continue;
        col[r] = onRail ? '-' : '.';
        gems++;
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
    _hearts--;
    _unhurt = 0;
    safeSteps = 90;
    puff(hero.x, hero.y - 12, 5, count: 14, sfx: Sfx.fail, shake: 3, freeze: 6);
    if (_hearts > 0) return;
    if (endless) {
      won = true;
      _bank();
      return;
    }
    falls++;
    _hearts = maxHearts;
    safeSteps = 100;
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
