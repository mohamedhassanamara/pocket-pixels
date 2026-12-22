import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/mine_runner_game.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_boss.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sim.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_wardrobe.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_state.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';

const _game = MineRunnerGame();

RunnerSim _sim([int stage = 0]) => RunnerSim(runOf(_game, stage));

/// A stage whose tunnel is flat ground without anything.
RunnerSim _empty([int stage = 0]) {
  final s = _sim(stage);
  s.map
    ..columns.clear()
    ..rail.clear()
    ..alive.clear()
    ..checks.clear()
    ..fossils.clear()
    ..flat(400);
  return s;
}

void _run(RunnerSim s, int steps, [StagePad pad = StagePad.none]) {
  for (var i = 0; i < steps; i++) {
    s
      ..advance(pad)
      ..cues.clear();
  }
}

const _jump = StagePad(held: 1, pressed: 1);
const _holdJump = StagePad(held: 1);
const _slide = StagePad(held: 2, pressed: 2);
const _holdSlide = StagePad(held: 2);

/// Looks at what comes and jumps or slides in time, as a person would.
class _Player {
  int _hold = 0;
  int _low = 0;

  StagePad next(RunnerSim s) {
    final b = s.fight!;
    if (_hold > 0) {
      _hold--;
      return _holdJump;
    }
    if (_low > 0) {
      _low--;
      return _holdSlide;
    }
    for (final h in b.hazards) {
      final left = (h.x - h.wide - RunnerSim.heroScreen - 8) / -h.vx * 60;
      if (left < -20 || left > 60) continue;
      final over = 12 + h.wide * 2 / -h.vx * 60;
      final up = h.wave == 0 ? 0 : h.upIn((left + over / 2).round());
      if (h.bottom + up > 11) {
        if (left < 6) {
          _low = over.round() + 6;
          return _slide;
        }
      } else if (left < 9 && s.hero.grounded) {
        _hold = h.top + up > 20 ? 26 : 16;
        return _jump;
      }
    }
    final c = (s.hero.x / kMine).floor();
    if (s.hero.grounded && !s.map.solid(c + 1, kFloor)) {
      _hold = 24;
      return _jump;
    }
    for (final o in b.sparks) {
      if (!o.thrown && o.up > 20 && o.x < 72 && o.x > 60 && s.hero.grounded) {
        _hold = 10;
        return _jump;
      }
    }
    return StagePad.none;
  }
}

void main() {
  checkCampaignData(_game);
  checkCampaignOnScreen(_game);
  checkCampaignDrawing(_game, steps: 1500);

  group('running', () {
    test('a longer press jumps higher', () {
      double peak(int hold) {
        final s = _empty();
        _run(s, 1, _jump);
        var top = s.hero.y;
        for (var i = 0; i < 60; i++) {
          _run(s, 1, i < hold ? _holdJump : StagePad.none);
          if (s.hero.y < top) top = s.hero.y;
        }
        expect(s.hero.grounded, isTrue);
        return kFloorY - top;
      }

      expect(peak(40), inInclusiveRange(38, 50));
      expect(peak(2), inInclusiveRange(8, 26));
    });

    test('slides under what hangs low, on the ground and out of a jump', () {
      final s = _empty();
      _run(s, 1, _slide);
      expect(s.hero.height, lessThan(11));
      _run(s, 40);
      expect(s.hero.height, greaterThan(15));
      _run(s, 1, _jump);
      _run(s, 8, _holdJump);
      _run(s, 1, _slide);
      _run(s, 14);
      expect((s.hero.grounded, s.hero.slide > 0), (true, true));
    });

    test('fingers: a press jumps, a swipe down slides, a swipe up jumps', () {
      final press = _empty();
      _run(press, 9, const StagePad(touching: true));
      expect(press.hero.grounded, isFalse);
      final down = _empty();
      _run(down, 3, const StagePad(touching: true, drag: Offset(0, 5)));
      expect((down.hero.grounded, down.hero.slide > 0), (true, true));
      _run(down, 90, const StagePad(touching: true));
      expect(down.hero.slide > 0, isTrue, reason: 'stays low while held');
      final up = _empty();
      _run(up, 2, const StagePad(touching: true, drag: Offset(0, -6)));
      expect(up.hero.grounded, isFalse);
      final tap = _empty();
      _run(tap, 2, const StagePad(touching: true));
      _run(tap, 1, const StagePad(taps: [Offset(90, 90)]));
      expect(tap.hero.grounded, isFalse);
    });

    test('jumping on a mole is fine, running into it is not', () {
      final s = _empty()..map.columns[20][kFloor - 1] = 'm';
      s.map.alive[20] = true;
      _run(s, 200);
      expect(s.hits, 1);
      final t = _empty()..map.columns[20][kFloor - 1] = 'm';
      t.map.alive[20] = true;
      var jumped = false;
      while (t.hero.x < 25 * kMine) {
        final (x, _) = RunnerMap.creature('m', 20, kFloor - 1, t.hero.x);
        final go = !jumped && x - t.hero.x < 66;
        if (go) jumped = true;
        _run(t, 1, go ? _jump : (jumped && !t.hero.grounded && t.hero.vy < 0 ? _holdJump : StagePad.none));
      }
      expect((t.hits, t.gems), (0, 3));
    });

    test('a pit costs a heart and a balloon carries on', () {
      final s = _empty();
      for (var c = 15; c < 19; c++) {
        s.map.columns[c][kFloor] = '.';
        s.map.columns[c][kFloor + 1] = '.';
      }
      _run(s, 400);
      expect((s.hits, s.hearts, s.falls), (1, 3, 0));
      expect(s.hero.grounded, isTrue);
    });

    test('four hits lead back to the flag, with fossils and gems kept', () {
      final s = _empty()..map.checks.add(30);
      _run(s, 420);
      expect(s.checksPassed, 1);
      s
        ..secrets = 1
        ..gems = 9;
      final x = s.hero.x;
      for (var i = 0; i < 4; i++) {
        s
          ..safeSteps = 0
          ..hurt();
      }
      expect((s.falls, s.hearts, s.secrets, s.gems), (1, 4, 1, 9));
      expect(s.hero.x, lessThan(x));
      expect(s.hero.x, 30 * kMine);
    });

    test('the big one comes closer with every hit and falls back again', () {
      final s = _empty(2);
      expect(s.chase, isTrue);
      s
        ..hurt()
        ..safeSteps = 0
        ..hurt();
      _run(s, 200);
      expect(s.lead, lessThan(0.6));
      _run(s, 1100);
      expect(s.lead, greaterThan(0.7));
    });

    test('rails: A goes up, B goes down, barriers hurt only on their rail', () {
      final s = _empty();
      for (var c = 10; c < 60; c++) {
        s.map.columns[c] = ['-', '-', if (c == 30) 'x' else '-'];
        s.map.rail[c] = true;
      }
      _run(s, 80);
      expect(s.hero.onRail, isTrue);
      _run(s, 1, _jump);
      expect(s.hero.rail, 1);
      _run(s, 160);
      expect(s.hits, 0);
      _run(s, 1, _slide);
      expect(s.hero.rail, 2);
    });
  });

  group('after the ending', () {
    test('endless: faster, new depths, ends with the hearts, keeps the gems', () {
      final s = RunnerSim(runOf(_game, 30));
      final slow = s.speed;
      while (s.metres < 1300) {
        s.safeSteps = 5;
        _run(s, 1);
      }
      expect(s.speed, greaterThan(slow));
      expect(s.world, 5);
      s.gems = 7;
      while (!s.won) {
        s
          ..safeSteps = 0
          ..hurt();
      }
      expect(s.score, s.metres);
      expect(s.run.data['gems'], 7);
    });
  });

  group('outfitter', () {
    test('sells looks for gems found here, once', () {
      final shop = _game.shop;
      final c = CampaignState()..data['gems'] = 200;
      final moss = shop.items.firstWhere((i) => i.id == 'moss');
      final red = shop.items.firstWhere((i) => i.id == 'red');
      final gold = shop.items.firstWhere((i) => i.id == 'gold');
      expect((shop.owns(c, red), shop.uses(c, red), shop.owns(c, moss)), (true, true, false));
      expect(shop.take(c, gold), isFalse);
      expect(shop.take(c, moss), isTrue);
      expect((shop.money(c), shop.uses(c, moss), shop.uses(c, red)), (50, true, false));
      shop
        ..take(c, red)
        ..take(c, moss);
      expect(shop.money(c), 50);
      expect(RunnerSim(runOf(_game, 0, data: c.data)).outfit, 'moss');
      for (final i in shop.items.where((i) => i.slot == 'cart')) {
        expect(kCarts, contains(i.id));
      }
    });
  });

  group('bosses', () {
    for (var w = 0; w < 6; w++) {
      final name = RunnerBoss.names[w];
      test('$name: every attack can be dodged in both phases', () {
        final plan = kRunnerPlans[w];
        expect({...plan.first, ...plan.second}.length, greaterThanOrEqualTo(3));
        for (final second in [false, true]) {
          for (final attack in second ? plan.second : plan.first) {
            final s = _empty(w * 5 + 4);
            final b = s.fight = RunnerBoss(s, w);
            if (second) b.hp = plan.hp ~/ 2;
            expect(b.second, second);
            b.now(attack);
            final player = _Player();
            _run(s, b.tellSteps - 1, player.next(s));
            expect(b.hazards, isEmpty, reason: 'a warning first');
            var n = 0;
            while (b.mode != RunnerMode.open && n++ < 900) {
              _run(s, 1, player.next(s));
            }
            expect(n, lessThan(900), reason: '$attack never ends');
            expect(s.hits, 0, reason: '$attack second=$second');
          }
        }
      });

      test('$name can be beaten without a hit, in time', () {
        final s = _sim(w * 5 + 4)..toBoss();
        _run(s, 1);
        final b = s.fight!;
        final player = _Player();
        final from = s.time;
        var half = false;
        while (!s.won && s.time < 200) {
          _run(s, 1, player.next(s));
          if (b.second) half = true;
        }
        expect((s.won, half, s.hits), (true, true, 0), reason: '${b.hp} ${s.time - from}');
        final way = s.map.bossAt * kMine / RunnerSim.speedOf(w);
        expect(way + s.time - from, inInclusiveRange(50, s.stage.targetSeconds));
      });
    }
  });
}
