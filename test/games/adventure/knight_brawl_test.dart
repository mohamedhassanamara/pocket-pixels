import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_boss.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_sim.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_streets.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/knight_brawl_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';

const _game = KnightBrawlGame();
const _a = StagePad(held: 1, pressed: 1);
const _b = StagePad(held: 2, pressed: 2);

BrawlSim _sim([int stage = 0]) => BrawlSim(runOf(_game, stage));

void _run(BrawlSim s, int steps, [StagePad pad = StagePad.none]) {
  for (var i = 0; i < steps; i++) {
    s
      ..advance(pad)
      ..cues.clear();
  }
}

/// A quiet place: nobody around, nothing to come.
BrawlSim _lab({int stage = 0}) {
  final s = _sim(stage)
    ..x = 60
    ..crates.clear()
    ..traps.clear()
    ..fights.clear()
    ..locked = true
    ..safeSteps = 0;
  s.fight = null;
  return s;
}

/// Fights like a simple player: goes to the next rascal or crate and hits it.
StagePad _bot(BrawlSim s) {
  final b = s.fight;
  if (b != null && s.foes.isEmpty) {
    if (!b.weak) return StagePad.none;
    if (s.lane != b.lane) return StagePad(y: b.lane > s.lane ? 1 : -1);
    final d = b.x - s.x;
    if (d.abs() > 26 || d.sign != s.face) return StagePad(x: d.sign);
    return s.frame.isEven ? _a : StagePad.none;
  }
  Object? best;
  var near = double.infinity;
  for (final (o, x) in [
    for (final f in s.foes)
      if (f.state != FoeState.down && f.state != FoeState.thrown) (f, f.x),
    if (s.foes.isEmpty) ...[for (final c in s.crates) (c, c.x), for (final d in s.drops) (d, d.x)],
  ]) {
    if (x < s.camera + 4 || x > s.camera + 176) continue;
    final d = (x - s.x).abs();
    if (d < near) {
      near = d;
      best = o;
    }
  }
  if (best == null) return s.foes.isEmpty ? const StagePad(x: 1) : StagePad.none;
  final (x, lane) = switch (best) {
    final Bruiser f => (f.x, f.lane),
    final Crate c => (c.x, c.lane),
    final Drop d => (d.x, d.lane),
    _ => (0.0, 0),
  };
  if (lane != s.lane) return StagePad(y: lane > s.lane ? 1 : -1);
  final d = x - s.x;
  if (best is Drop) return StagePad(x: d.sign);
  if (d.abs() > 20 || (d != 0 && d.sign != s.face)) return StagePad(x: d == 0 ? 1 : d.sign);
  final heavy = best is Bruiser && best.kind == BruiserKind.guard;
  return s.frame.isEven ? (heavy ? _b : _a) : StagePad.none;
}

void main() {
  checkCampaignData(_game);
  checkCampaignOnScreen(_game);
  checkCampaignDrawing(_game, prepare: (s) => (s as BrawlSim)..arm = Arm.lance);

  group('streets', () {
    test('blocks are two lanes of nine known cells', () {
      for (final MapEntry(:key, :value) in BrawlStreets.all.entries) {
        for (final r in [value.back, value.front]) {
          expect(r, matches(RegExp(r'^[.cfwPh]{9}$')), reason: '$key: $r');
        }
        expect('${value.back}${value.front}'.split('P').length - 1, key == key.toUpperCase() ? 1 : 0, reason: key);
        for (final w in value.waves) {
          expect(w, matches(RegExp(r'^[1-4]{1,4}$')), reason: key);
        }
      }
    });

    test('every route has a rest, enough fights and its pages', () {
      expect(BrawlStreets.routes.toSet().length, 30);
      for (final (i, r) in BrawlStreets.routes.indexed) {
        final stage = _game.spec.stageAt(i);
        final s = BrawlSim(StageRun(stage));
        expect('|'.allMatches(r).length, 1, reason: stage.label);
        expect(r.endsWith('Z'), stage.isBoss, reason: stage.label);
        expect(s.pages, stage.secrets, reason: stage.label);
        expect(s.fights.length, greaterThanOrEqualTo(stage.isBoss ? 2 : 6), reason: stage.label);
        // A trap never closes both lanes at the same spot.
        for (final t in s.traps) {
          expect(s.traps.where((o) => o.lane != t.lane && (o.x - t.x).abs() < 20), isEmpty, reason: stage.label);
        }
      }
    });

    test('a simple fighter finishes every stage with all pages, in good time', () {
      for (final stage in _game.spec.stages) {
        final s = BrawlSim(StageRun(stage));
        while (!s.won && s.time < 420) {
          s.safeSteps = 30;
          _run(s, 1, _bot(s));
        }
        expect(s.won, isTrue, reason: '${stage.label} stuck at ${s.x.round()} of ${s.length}');
        expect(s.time, inInclusiveRange(45, 300), reason: stage.label);
        expect(s.time, lessThan(stage.targetSeconds), reason: '${stage.label} target');
        expect(s.secrets, stage.allSecrets, reason: '${stage.label} pages');
      }
    });
  });

  group('blows', () {
    test('three quick punches are a combo that knocks down', () {
      final s = _lab();
      final f = s.spawn(0, 78, 1)
        ..hp = 20
        ..wait = 999;
      for (var i = 0; i < 60; i++) {
        _run(s, 1, i % 4 == 0 ? _a : StagePad.none);
        if (f.state == FoeState.down) break;
      }
      expect(f.state, FoeState.down);
      expect(20 - f.hp, 4);
    });

    test('blows only reach their own lane, the special reaches both and costs a heart', () {
      final s = _lab();
      final f = s.spawn(0, 78, 0)
        ..hp = 20
        ..wait = 999;
      _run(s, 1, _a);
      _run(s, 10);
      expect(f.hp, 20);
      _run(s, 12);
      _run(s, 1, const StagePad(held: 8, pressed: 8));
      _run(s, 20);
      expect(f.hp, lessThan(20));
      expect(s.hearts, 5);
      expect(s.hits, 0, reason: 'not a hit');
    });

    test('a shield stops punches but not heavy blows', () {
      final s = _lab(stage: 26);
      final f = s.spawn(0, 78, 1)
        ..wait = 999
        ..face = -1;
      expect(f.kind, BruiserKind.guard);
      final hp = f.hp;
      s.hit(f, 1);
      expect(f.hp, hp);
      s.hit(f, 3, heavy: true, knock: true);
      expect(f.hp, hp - 3);
    });

    test('walking into a dazed rascal grabs it; thrown, it bowls others over', () {
      final s = _lab();
      final f = s.spawn(0, 76, 1)
        ..hp = 20
        ..to(FoeState.dazed);
      final o = s.spawn(1, 130, 1)
        ..hp = 20
        ..wait = 999
        ..to(FoeState.recover);
      _run(s, 4, const StagePad(x: 1));
      expect((s.move, s.holding), (Move.hold, f));
      _run(s, 1, _a);
      expect(f.hp, lessThan(20));
      _run(s, 1, const StagePad(x: 1, held: 2, pressed: 2));
      expect(f.state, FoeState.thrown);
      _run(s, 40);
      expect(o.hp, lessThan(20));
      expect(f.state, FoeState.down);
    });

    test('a flying kick, a jump over a shot, a shot batted away', () {
      final s = _lab()..missiles.add(Missile(100, 1, -90));
      _run(s, 8);
      _run(s, 1, const StagePad(held: 4, pressed: 4));
      _run(s, 50);
      expect(s.hits, 0);
      final f = s.spawn(0, 96, 1)
        ..hp = 20
        ..wait = 999;
      _run(s, 1, const StagePad(held: 4, pressed: 4));
      _run(s, 6);
      _run(s, 1, _a);
      _run(s, 40);
      expect(f.hp, lessThan(20));
      s
        ..foes.clear()
        ..missiles.add(Missile(s.x + 14, 1, -90));
      _run(s, 1, _a);
      _run(s, 12);
      expect((s.hits, s.missiles.length), (0, 0));
    });

    test('weapons wear out, meals heal', () {
      final s = _lab()
        ..arm = Arm.club
        ..armUses = 1;
      final f = s.spawn(0, 82, 1)
        ..hp = 20
        ..wait = 999;
      _run(s, 1, _a);
      _run(s, 8);
      expect((f.hp, s.arm), (18, null));
      s.foes.clear();
      _run(s, 1);
      s
        ..hurt(0)
        ..safeSteps = 0
        ..hurt(0);
      expect(s.hearts, 4);
      s.drops.add(Drop(s.x, 1, Loot.meal)..age = 20);
      _run(s, 1);
      expect(s.hearts, 6);
    });

    test('every rascal warns for half a second and can be avoided by changing lanes', () {
      for (final k in BruiserKind.values) {
        expect(kRules[k]!.windup, greaterThanOrEqualTo(30), reason: k.name);
        final world = kBruisers.indexWhere((l) => l.contains(k));
        final s = _lab(stage: world * 5);
        final f = s.spawn(kBruisers[world].indexOf(k), 60 + kRules[k]!.reach - 6, 1)..to(FoeState.windup);
        s.x = 60;
        _run(s, kRules[k]!.windup - 14);
        _run(s, 1, const StagePad(y: -1));
        for (var i = 0; i < 50 && f.state != FoeState.recover; i++) {
          _run(s, 1);
        }
        expect(s.hits, 0, reason: k.name);
      }
    });

    test('no more than two strike at the same time', () {
      final s = _lab(stage: 20);
      for (var i = 0; i < 4; i++) {
        s.spawn(i, 90 + i * 14, i % 2);
      }
      for (var i = 0; i < 900; i++) {
        s.safeSteps = 30;
        _run(s, 1);
        expect(
          s.foes.where((f) => f.state == FoeState.windup || f.state == FoeState.strike).length,
          lessThanOrEqualTo(2),
        );
      }
    });

    test('back to the checkpoint with pages kept; the fights there start again', () {
      final s = _sim();
      while (s.x < 6 * kView) {
        s.safeSteps = 30;
        _run(s, 1, _bot(s));
      }
      final pages = s.secrets;
      expect(pages, isNot(0));
      for (var i = 0; i < 6; i++) {
        s
          ..safeSteps = 0
          ..hurt(0);
      }
      expect((s.falls, s.hearts, s.secrets), (1, 6, pages));
      expect(s.x, closeTo(5 * kView + 24, 1));
      while (!s.won && s.time < 400) {
        s.safeSteps = 30;
        _run(s, 1, _bot(s));
      }
      expect(s.won, isTrue);
    });
  });

  group('after the ending', () {
    test('Petra joins with the last boss and can be chosen', () {
      final s = _sim(29)..toBoss();
      s.bossBeaten();
      expect(s.run.data['petra'], isTrue);
      final again = BrawlSim(runOf(_game, 3, data: s.run.data));
      expect(again.hero, 0);
      again.advance(const StagePad(taps: [Offset(16, 28)]));
      expect(again.hero, 1);
      expect(BrawlSim(runOf(_game, 4, data: again.run.data)).hero, 1);
      expect(BrawlSim(runOf(_game, 4)).petraKnown, isFalse);
    });

    test('survival gets harder and ends with the last heart', () {
      final s = BrawlSim(runOf(_game, 30));
      final seen = <int>{};
      while (s.round < 8 && s.time < 400) {
        s.safeSteps = 30;
        seen.add(s.world);
        _run(s, 1, _bot(s));
      }
      expect(s.round, 8);
      expect(seen.length, 3);
      for (var i = 0; i < 6; i++) {
        s
          ..safeSteps = 0
          ..hurt(0);
      }
      expect(s.won, isTrue);
      expect(s.score, greaterThan(0));
    });
  });

  group('bosses', () {
    BrawlSim arena(int world, BrawlAttack attack, {double dx = 78, int lane = 1, bool second = false}) {
      final s = _sim(world * 5 + 4)
        ..toBoss()
        ..safeSteps = 0
        ..lane = lane
        ..crates.clear();
      s
        ..x = s.camera + dx
        ..y = kLaneY[lane]
        ..fight!.only = attack;
      if (second) s.fight!.hp = s.fight!.plan.hp / 2;
      return s;
    }

    test('six plans, three attacks or more, something new at half strength', () {
      for (final (w, p) in kBrawlPlans.indexed) {
        expect({...p.first, ...p.second}.length, greaterThanOrEqualTo(3));
        expect({...p.second}.difference({...p.first}), isNotEmpty);
        final b = arena(w, p.first.first).fight!;
        expect(b.second, isFalse);
        b.hp = p.hp / 2 + 0.1;
        expect(b.second, isFalse);
        b.hp = p.hp / 2;
        expect(b.second, isTrue);
        expect(b.tellSteps, greaterThanOrEqualTo(30));
      }
    });

    test('blows count in full only while the boss sees stars', () {
      final s = arena(0, BrawlAttack.swing);
      final b = s.fight!
        ..x = s.x + 20
        ..mode = BrawlMode.wait;
      final hp = b.hp;
      expect(b.struck(2, reach: 24, facing: true), isTrue);
      expect(b.hp, hp - 0.5);
      b
        ..flash = 0
        ..mode = BrawlMode.open
        ..struck(2, reach: 24, facing: true);
      expect(b.hp, hp - 2.5);
    });

    for (final (w, plan) in kBrawlPlans.indexed) {
      test('${BrawlBoss.names[w]}: every attack can be dodged from both lanes', () {
        for (final (second, list) in [(false, plan.first), (true, plan.second)]) {
          for (final attack in list.toSet()) {
            for (final (dx, lane) in [(78.0, 1), (40.0, 0), (130.0, 1)]) {
              final s = arena(w, attack, dx: dx, lane: lane, second: second);
              final b = s.fight!;
              var steps = 0;
              while (b.mode != BrawlMode.open && steps++ < 1200) {
                _run(s, 1, _dodge(s, b));
              }
              expect(s.hits, 0, reason: '${attack.name} second=$second from $dx lane $lane');
              expect(steps, lessThan(1200), reason: attack.name);
            }
          }
        }
      });
    }
  });
}

/// What a careful player does, seen only from what is on screen.
StagePad _dodge(BrawlSim s, BrawlBoss b) {
  const jump = StagePad(held: 4, pressed: 4);
  final d = s.x - b.x;
  final away = d >= 0 ? 1.0 : -1.0;
  final middle = s.camera + 90 - s.x;
  // Shocks: jump when they are close.
  for (final (x, lane, dir) in b.shocks) {
    final gap = (s.x - x) * dir;
    if ((lane == 2 || lane == s.lane) && gap > 0 && gap < 26 && s.z == 0) return jump;
  }
  // Something falls here: a step to the side.
  if (b.falling.isNotEmpty) {
    var best = StagePad.none;
    var least = 99.0;
    for (final (dir, other) in const [(0.0, false), (1.0, false), (-1.0, false), (0.0, true)]) {
      final inLane = other ? 1 - s.lane : s.lane;
      var cost = other ? 0.2 : dir.abs() * 0.1;
      for (final (x, lane, left) in b.falling) {
        final at = (s.x + dir * 1.23 * left).clamp(s.camera + 10, s.camera + 170);
        if (lane == inLane && (x - at).abs() < 15) cost += 1 + 1 / left;
      }
      if (cost < least) {
        least = cost;
        best = other ? StagePad(y: s.lane == 0 ? 1 : -1) : StagePad(x: dir);
      }
    }
    return best;
  }
  if (b.hotLane >= 0) return s.lane == b.hotLane && !b.burning ? StagePad(y: s.lane == 0 ? 1 : -1) : StagePad.none;
  // Helpers are beaten off or left behind.
  for (final f in s.foes) {
    if (f.lane == s.lane && f.state == FoeState.windup && f.timer > 8) return StagePad(y: s.lane == 0 ? 1 : -1);
  }
  final acting = b.mode == BrawlMode.act || (b.mode == BrawlMode.tell && b.timer > b.tellSteps - 12);
  switch (b.attack) {
    case BrawlAttack.swing || BrawlAttack.charge:
      if (acting && s.lane == b.lane) return StagePad(y: s.lane == 0 ? 1 : -1);
    case BrawlAttack.whirl:
      if (b.mode == BrawlMode.act || b.mode == BrawlMode.tell) {
        final wall = away > 0 ? s.x > s.camera + 160 : s.x < s.camera + 20;
        // Cornered: over the top, and on.
        if (wall && d.abs() < 41 && s.z == 0) return StagePad(x: -away, held: 4, pressed: 4);
        if (s.z > 0) return StagePad(x: s.face.toDouble());
        return wall ? StagePad.none : StagePad(x: away);
      }
    case BrawlAttack.leap:
      if (b.mode == BrawlMode.act && b.timer > 40 && b.timer < 76) {
        return b.timer < 60
            ? StagePad(x: middle.sign)
            : (s.lane == b.lane ? StagePad(y: s.lane == 0 ? 1 : -1) : StagePad.none);
      }
    case _:
      break;
  }
  return StagePad.none;
}
