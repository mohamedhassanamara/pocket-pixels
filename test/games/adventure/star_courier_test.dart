import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_boss.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_courier_game.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_waves.dart';

import '../../helpers/campaign_harness.dart';

const _game = StarCourierGame();

StarSim _sim([int stage = 0]) => StarSim(runOf(_game, stage));

void _run(StarSim s, int steps, [StagePad pad = StagePad.none]) {
  for (var i = 0; i < steps; i++) {
    s
      ..advance(pad)
      ..cues.clear();
  }
}

/// Columns the ship can be in, row by row, when it may shoot rocks.
List<Set<int>> _ways(List<String> rows) {
  var now = {for (var c = 0; c < 9; c++) c};
  final out = <Set<int>>[];
  for (final r in rows) {
    final next = <int>{};
    // Straight on, then along this row, at most three columns.
    for (final c in now) {
      if (r[c] == '#') continue;
      for (final dir in const [-1, 1]) {
        for (var k = 0; k <= 3; k++) {
          final n = c + dir * k;
          if (n < 0 || n > 8 || r[n] == '#') break;
          next.add(n);
        }
      }
    }
    out.add(next);
    now = next;
  }
  return out;
}

void main() {
  checkCampaignData(_game);
  checkCampaignOnScreen(_game);
  checkCampaignDrawing(_game, steps: 1500);

  group('routes', () {
    test('chunks are nine columns of known glyphs', () {
      for (final MapEntry(:key, :value) in StarWaves.all.entries) {
        expect(value.length, 12, reason: key);
        for (final r in value) {
          expect(r, matches(RegExp(r'^[.#o1234Pw+b*]{9}$')), reason: '$key: $r');
        }
        expect(value.join().split('P').length - 1, key == key.toUpperCase() ? 1 : 0, reason: key);
      }
    });

    test('every route has a way through, its parcels in reach, a rest and a fight', () {
      expect(StarWaves.routes.length, 30);
      expect(StarWaves.routes.toSet().length, 30);
      for (final (i, route) in StarWaves.routes.indexed) {
        final stage = _game.spec.stageAt(i);
        expect('|'.allMatches(route).length, 1, reason: stage.label);
        expect(route.endsWith('Z'), stage.isBoss, reason: stage.label);
        expect(route.contains('M'), !stage.isBoss, reason: stage.label);
        expect(route, contains(RegExp('[wxyz]')), reason: '${stage.label}: a capsule');
        final rows = [
          for (final c in route.split(''))
            if (StarWaves.all.containsKey(c)) ...StarWaves.rowsOf(c),
        ];
        final ways = _ways(rows);
        var parcels = 0;
        for (final (n, r) in rows.indexed) {
          expect(ways[n], isNotEmpty, reason: '${stage.label} row $n');
          final p = r.indexOf('P');
          if (p < 0) continue;
          parcels++;
          expect(ways[n], contains(p), reason: '${stage.label} parcel in row $n');
        }
        expect(parcels, stage.secrets, reason: stage.label);
      }
    });

    test('stages last between two and five minutes and can beat their target', () {
      for (final stage in _game.spec.stages) {
        final s = StarSim(StageRun(stage));
        var turn = 1.0;
        while (!s.won && s.time < 400) {
          // Follows what is there to shoot, never hurt.
          s.safeSteps = 30;
          final goal =
              s.fight?.targets.firstOrNull?.$1 ?? (s.foes.isEmpty ? 90 : s.foes.reduce((a, b) => a.y > b.y ? a : b).x);
          if (s.frame % 90 == 0) turn = -turn;
          _run(s, 1, StagePad(x: (goal - s.x).clamp(-1, 1)));
        }
        expect(s.won, isTrue, reason: '${stage.label} never ends');
        expect(s.time, inInclusiveRange(stage.isBoss ? 80 : 118, 300), reason: stage.label);
        expect(s.time, lessThan(stage.targetSeconds), reason: '${stage.label} target');
      }
    });
  });

  group('ship', () {
    test('follows the finger, stays on screen and leans', () {
      final s = _sim();
      _run(s, 1, const StagePad(drag: Offset(10, -20)));
      expect(s.x, closeTo(101.5, 0.1));
      expect(s.y, closeTo(227, 0.1));
      _run(s, 60, const StagePad(drag: Offset(-20, 40)));
      expect((s.x, s.y), (9, kSkyH - 14));
    });

    test('weapons grow and change with capsules', () {
      final s = _sim();
      Item at(int age) => Item(Loot.capsule, s.x, s.y)..age = age;
      s.items.add(at(5));
      _run(s, 1);
      expect((s.weapon, s.power), (Weapon.spread, 2));
      s.items.add(at(85));
      _run(s, 1);
      expect((s.weapon, s.power), (Weapon.laser, 2));
      for (var i = 0; i < 5; i++) {
        s.items.add(at(85));
        _run(s, 1);
      }
      expect(s.power, 4);
      for (final w in Weapon.values) {
        final t = _sim()
          ..weapon = w
          ..power = 3;
        final f = t.spawn(3, 90, 60, kind: FoeKind.turret)..hp = 10;
        _run(t, 90);
        expect(f.hp, lessThanOrEqualTo(0), reason: w.name);
      }
    });

    test('a bomb clears shots and hurts everything; without bombs nothing happens', () {
      final s = _sim()..spawn(0, 40, 60);
      s.pellets.add(Pellet(100, 100, 0, 0));
      _run(s, 1, const StagePad(held: 1, pressed: 1));
      expect((s.pellets.length, s.foes.length, s.bombs), (0, 0, 1));
      s
        ..bombs = 0
        ..flash = 0
        ..pellets.add(Pellet(100, 100, 0, 0));
      _run(s, 1, const StagePad(held: 1, pressed: 1));
      expect(s.pellets.length, 1);
    });

    test('beating creatures in a row multiplies points, a hit halves the row', () {
      final s = _sim();
      for (var i = 0; i < 14; i++) {
        s.damage(s.spawn(0, 40, 60), 50);
      }
      expect(s.chain, 14);
      expect(s.multiplier, 3);
      s
        ..safeSteps = 0
        ..hurt();
      expect(s.chain, 7);
      for (var i = 0; i < 210; i++) {
        s.items.clear();
        s.shots.clear();
        _run(s, 1);
      }
      expect(s.multiplier, 1, reason: 'a pause ends it');
    });

    test('the last heart leads back to the checkpoint with parcels kept', () {
      final s = _sim();
      while (s.row < 100) {
        s.safeSteps = 30;
        _run(s, 1);
      }
      s.secrets = 1;
      final at = s.row;
      for (var i = 0; i < 4; i++) {
        s
          ..safeSteps = 0
          ..hurt();
      }
      expect((s.falls, s.hearts, s.secrets, s.failed), (1, 4, 1, false));
      expect(s.row, inInclusiveRange(60, at - 1));
      expect(s.foes, isEmpty);
    });

    test('score attack ends with the last heart or after three minutes', () {
      final a = StarSim(runOf(_game, 30));
      for (var i = 0; i < 4; i++) {
        a
          ..safeSteps = 0
          ..hurt();
      }
      expect(a.won, isTrue);
      final b = StarSim(runOf(_game, 30));
      final worlds = <int>{};
      while (!b.won && b.time < 200) {
        b.safeSteps = 30;
        worlds.add(b.world);
        _run(b, 1);
      }
      expect(b.time, closeTo(180, 1));
      expect(worlds.length, 6);
      expect(_game.spec.stageAt(30).mode!.record, RecordKind.score);
    });

    test('the hard loop is one world in a row with its boss at the end', () {
      for (var w = 0; w < 6; w++) {
        final s = StarSim(runOf(_game, 31 + w));
        expect(s.world, w);
        expect(s.chunks.last, 'Z');
        expect(s.pace, greaterThan(_sim(w * 5).pace));
      }
    });
  });

  group('bosses', () {
    StarSim arena(int world, StarAttack attack, {double x = 90, bool second = false}) {
      final s = _sim(world * 5 + 4)..toBoss();
      _run(s, 3);
      s
        ..x = x
        ..y = 262
        ..safeSteps = 0
        ..fight!.only = attack;
      if (second) s.fight!.parts.clear();
      return s;
    }

    test('six plans with three or more attacks; parts and core share the bar', () {
      for (final (w, p) in kStarPlans.indexed) {
        expect({...p.first, ...p.second}.length, greaterThanOrEqualTo(3));
        expect({...p.second}.difference({...p.first}), isNotEmpty);
        expect(p.each * p.parts.length, closeTo(p.core, p.core * 0.1), reason: StarBoss.names[w]);
      }
    });

    test('losing the last part starts phase two at half strength; then only the open core counts', () {
      for (var w = 0; w < 6; w++) {
        final s = arena(w, kStarPlans[w].first.first);
        final b = s.fight!;
        _run(s, 90);
        Shot at(double x, double y) => Shot(Weapon.spread, x, y, 0, 0, 1);
        expect(b.struck(at(b.x, b.y)), isTrue);
        expect(b.core, b.plan.core, reason: 'the core is closed');
        for (final p in b.parts.toList()) {
          expect(b.second, isFalse);
          p.hp = 1;
          b.struck(at(b.x + p.dx, b.y + p.dy));
        }
        expect(b.second, isTrue);
        expect(b.bar.$2, closeTo(0.5, 0.03));
        b.struck(at(b.x, b.y));
        expect(b.core, b.plan.core);
        b
          ..mode = StarMode.open
          ..struck(at(b.x, b.y));
        expect(b.core, b.plan.core - 1);
        b
          ..core = 1
          ..struck(at(b.x, b.y));
        _run(s, 200);
        expect(s.won, isTrue);
      }
    });

    for (final (w, plan) in kStarPlans.indexed) {
      test('${StarBoss.names[w]}: every attack can be dodged from three places', () {
        for (final (second, list) in [(false, plan.first), (true, plan.second)]) {
          for (final attack in list.toSet()) {
            for (final x in [90.0, 40.0, 140.0]) {
              // Looks a little ahead and steers to where nothing will be.
              final s = arena(w, attack, x: x, second: second);
              var steps = 0;
              // Holds the boss after its attack until the sky is clear.
              var over = false;
              while (!(over && s.pellets.isEmpty) && steps++ < 900) {
                over |= s.fight!.mode == StarMode.open;
                if (over) s.fight!.timer = 0;
                var best = StagePad.none;
                var bestCost = double.infinity;
                for (final (dx, dy) in const [
                  (0.0, 0.0), (-1.0, 0.0), (1.0, 0.0), (0.0, 1.0), (0.0, -1.0), //
                  (-0.7, 0.7), (0.7, 0.7), (-0.7, -0.7), (0.7, -0.7),
                ]) {
                  final cost = _danger(s, dx, dy);
                  if (cost < bestCost) {
                    bestCost = cost;
                    best = StagePad(x: dx, y: dy);
                  }
                }
                _run(s, 1, best);
              }
              expect(s.hits, 0, reason: '${attack.name} second=$second from $x');
              expect(steps, lessThan(900), reason: '${attack.name} never ends');
            }
          }
        }
      });
    }
  });
}

/// How bad it is to fly in a direction for the next half second.
double _danger(StarSim s, double dx, double dy) {
  final b = s.fight!;
  var cost = 0.0;
  for (var t = 1; t <= 34; t += 2) {
    final x = (s.x + dx * 2 * math.min(t, 16)).clamp(9.0, 171.0);
    final y = (s.y + dy * 2 * math.min(t, 16)).clamp(34.0, 306.0);
    for (final p in s.pellets) {
      final d = math.max((p.x + p.vx * t / 60 - x).abs(), (p.y + p.vy * t / 60 - y).abs());
      if (d < 7) cost += 200 / t;
      if (d < 12) cost += 6 / t;
    }
    for (final f in s.foes) {
      final d = math.max((f.x - x).abs(), (f.y + 44 * t / 60 - y).abs());
      if (d < 13) cost += 200 / t;
    }
    if (b.beamX >= 0 && (x - b.beamX).abs() < StarBoss.beamHalf + 5) cost += b.beamOn ? 100 : 20;
    if (b.attack == StarAttack.dive && b.mode != StarMode.open && (x - b.x).abs() < StarBoss.half + 6) cost += 30;
  }
  if (b.attack == StarAttack.curtain && s.pellets.isNotEmpty) {
    // Steers for the gap in the next row.
    final above = s.pellets.where((p) => p.y < s.y + 6);
    if (above.isNotEmpty) {
      final row = above.map((p) => p.y).reduce(math.max);
      final xs = [
        for (final p in s.pellets)
          if ((p.y - row).abs() < 2) p.x,
      ];
      final free = [
        for (var x = 9.0; x <= 171; x += 3)
          if (xs.every((p) => (p - x).abs() > 12)) x,
      ];
      if (free.isNotEmpty) {
        final gap = free.reduce((a, b) => a + b) / free.length;
        return cost + (s.x + dx * 4 - gap).abs() + dy.abs();
      }
    }
  }
  // Rather near the middle and the lower part.
  return cost + (s.x + dx * 20 - 90).abs() * 0.01 + (s.y + dy * 20 - 250).abs() * 0.01;
}
