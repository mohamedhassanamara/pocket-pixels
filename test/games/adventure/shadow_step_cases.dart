import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_boss.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_extras.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_guard.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_map.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_sim.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_step_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import '../../helpers/parts.dart';

const _game = ShadowStepGame();

ShadowSim _sim([int stage = 0, bool master = false]) => ShadowSim(runOf(_game, stage, master: master));

void _run(ShadowSim s, int steps, [StagePad pad = StagePad.none]) {
  for (var i = 0; i < steps; i++) {
    s
      ..advance(pad)
      ..cues.clear();
  }
}

/// An empty hall with one guard looking right, the hero [dx], [dy] tiles off.
ShadowSim _hall(int dx, int dy, {GuardKind kind = GuardKind.watch}) {
  final s = _sim();
  for (var y = 1; y < s.map.height - 1; y++) {
    for (var x = 1; x < 14; x++) {
      s.map.cells[y][x] = '.';
    }
  }
  final y = s.map.height - 20;
  s.map.guards
    ..clear()
    ..add(Guard(kind, 5, y, '>4'));
  s.map.secrets.clear();
  s.map.treasure = null;
  s.body
    ..x = (5 + dx + 0.5) * kFloorTile - 4
    ..y = (y + dy + 0.5) * kFloorTile - 4;
  return s;
}

typedef _Plan = ({(int, int) at, List<(double, double)> lights, double cost, List<(int, int)> path, int got});

/// Plays a boss hall: looks ahead a few seconds and takes the way that is
/// least watched and leads to the next toy.
class Thief {
  Thief({this.far = 22, this.wide = 50, this.patient = false, this.quick = false});

  /// How many moves it looks ahead when lights follow it, and how many plans
  /// it keeps in mind.
  final int far;
  final int wide;

  /// Waits for the end of a warning before it goes on.
  final bool patient;

  /// Runs while nobody is looking.
  final bool quick;

  (int, int)? _goal;

  StagePad next(ShadowSim s) {
    final b = s.fight!;
    if (patient && b.mode == HeistMode.tell) return StagePad.none;
    final listens = b.sense == Sense.listen;
    if (listens && (b.mode == HeistMode.act || (b.mode == HeistMode.tell && b.timer > b.tell - 14))) {
      return StagePad.none;
    }
    final goal = _goal;
    if (goal != null) {
      final pad = _to(s, goal);
      if (pad.x != 0 || pad.y != 0) return pad;
    }
    _goal = _best(s, b);
    return _to(s, _goal!);
  }

  StagePad _to(ShadowSim s, (int, int) t) {
    final dx = (t.$1 + 0.5) * kFloorTile - s.body.cx;
    final dy = (t.$2 + 0.5) * kFloorTile - s.body.cy;
    // Runs once it is noticed.
    final b = s.fight!;
    final hurry = (b.sure > 0.1 && b.sense == Sense.spots) || (quick && b.mode != HeistMode.act);
    if (dx.abs() > 0.9 && (dy.abs() <= 0.9 || t.$1 == s.tile.$1)) {
      return StagePad(x: dx.sign, held: hurry && dx.abs() > 2 ? 2 : 0);
    }
    if (dy.abs() > 0.9) return StagePad(y: dy.sign, held: hurry && dy.abs() > 2 ? 2 : 0);
    return StagePad.none;
  }

  (int, int) _best(ShadowSim s, ShadowBoss b) {
    var plans = <_Plan>[(at: s.tile, lights: b.lights, cost: 0, path: const [], got: 0)];
    double toToy(_Plan p) =>
        p.got > 0 || s.map.loot.isEmpty ? 0 : s.map.loot.map((l) => _far(s, l)[p.at] ?? 99).reduce(math.min).toDouble();
    final spots = b.mode == HeistMode.act && b.sense == Sense.spots;
    final watched = b.mode == HeistMode.act;
    final fidget = watched && b.sense == Sense.fidget;
    for (var n = 0; n < (spots ? far : 10); n++) {
      final next = <((int, int), int), _Plan>{};
      for (final p in plans) {
        for (final (dx, dy) in const [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final q = (p.at.$1 + dx, p.at.$2 + dy);
          if (s.map.solid(q.$1, q.$2) || q.$2 > 13) continue;
          var cost = p.cost + (fidget && dx == 0 && dy == 0 ? 100 : 0);
          var lights = p.lights;
          for (final f in watched ? const [0.2, 0.4, 0.6, 0.8, 1.0] : const <double>[]) {
            final x = (p.at.$1 + dx * f + 0.5) * kFloorTile;
            final y = (p.at.$2 + dy * f + 0.5) * kFloorTile;
            if (spots) lights = _follow(lights, x, y);
            if (_seen(b, s, x, y, (n * 15 + f * 15).round(), lights)) cost += 100;
          }
          final got = p.got > 0 || s.map.loot.contains(q) ? 1 : 0;
          final plan = (at: q, lights: lights, cost: cost - got, path: p.path.isEmpty ? [q] : p.path, got: got);
          final old = next[(q, got)];
          if (old == null || plan.cost < old.cost) next[(q, got)] = plan;
        }
      }
      plans = next.values.toList();
      if (plans.length > wide) {
        plans.sort((x, y) => (x.cost + toToy(x)).compareTo(y.cost + toToy(y)));
        plans.length = wide;
      }
    }
    plans.sort((x, y) => (x.cost + toToy(x)).compareTo(y.cost + toToy(y)));
    return plans.first.path.first;
  }

  List<(double, double)> _follow(List<(double, double)> lights, double x, double y) => [
    for (final (i, (lx, ly)) in lights.indexed)
      () {
        final gx = x + (i - 1) * 14 - lx;
        final gy = y + (i == 2 ? 12 : -6) - ly;
        final d = math.max(1, math.sqrt(gx * gx + gy * gy));
        return (lx + gx / d * 1.2, ly + gy / d * 1.2);
      }(),
  ];

  final Map<(int, int), Map<(int, int), int>> _dist = {};
  Map<(int, int), int> _far(ShadowSim s, (int, int) to) => _dist[to] ??= () {
    final out = {to: 0};
    var edge = [to];
    while (edge.isNotEmpty) {
      final next = <(int, int)>[];
      for (final p in edge) {
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final q = (p.$1 + dx, p.$2 + dy);
          if (out.containsKey(q) || s.map.solid(q.$1, q.$2)) continue;
          out[q] = out[p]! + 1;
          next.add(q);
        }
      }
      edge = next;
    }
    return out;
  }();

  /// Whether a place is watched some steps from now.
  bool _seen(ShadowBoss b, ShadowSim s, double x, double y, int later, List<(double, double)> lights) {
    if (b.mode != HeistMode.act) return false;
    final dx = x - b.x;
    final dy = y - b.y;
    const period = ShadowBoss.tileWarn + ShadowBoss.tileOn;
    final at = b.timer + later;
    final on = at % period >= ShadowBoss.tileWarn - 4;
    final half = b.half + (at ~/ period - b.timer ~/ period);
    switch (b.sense) {
      case Sense.beam:
        final a = b.angle + later * (b.second ? 1.0 : 0.8) / 60;
        final to = math.atan2(dy, dx);
        final hit = turnBetween(a, to).abs() < 0.24 || (b.second && turnBetween(a + math.pi, to).abs() < 0.24);
        return hit && s.map.clear(b.x, b.y, x, y);
      case Sense.listen:
        return false;
      case Sense.spots:
        return lights.any((l) => math.sqrt(math.pow(l.$1 - x, 2) + math.pow(l.$2 - y, 2)) < ShadowBoss.spotSize + 3);
      case Sense.pulse:
        final r = b.ring + later * 74 / 60;
        return (math.sqrt(dx * dx + dy * dy) - r).abs() < 10 && s.map.clear(b.x, b.y, x, y);
      case Sense.tiles:
        return on && ((x / 36).floor() + (y / 36).floor() + half).isEven;
      case Sense.runners:
        return on && ((y / kFloorTile).floor() + half * 2) % 4 == 0;
      case Sense.fidget:
        return false;
      case Sense.curtain:
        final c = b.curtain + later * b.curtainWay * ShadowBoss.curtainPace;
        return (x - c).abs() < ShadowBoss.curtainSize + 2;
      case Sense.flare:
        const round = ShadowBoss.flareWarn + ShadowBoss.flareOn;
        return at % round >= ShadowBoss.flareWarn - 4 && s.map.clear(b.x, b.y, x, y);
    }
  }
}

void shadowStepCases(Part part) {
  final test = part.test;
  checkCampaignData(_game);
  checkCampaignOnScreen(_game);
  checkCampaignDrawing(_game);

  group('eyes', () {
    test('a guard sees ahead, not behind, not through crates, not in a bush', () {
      final ahead = _hall(3, 0);
      _run(ahead, 60);
      expect(ahead.hits, 1);
      final behind = _hall(-3, 0);
      _run(behind, 200);
      expect((behind.hits, behind.map.guards.first.sure), (0, 0));
      final crate = _hall(3, 0);
      crate.map.cells[crate.tile.$2][crate.tile.$1 - 1] = 'c';
      _run(crate, 200);
      expect(crate.hits, 0);
      final bush = _hall(3, 0);
      bush.map.cells[bush.tile.$2][bush.tile.$1] = 'b';
      _run(bush, 200);
      expect(bush.hits, 0);
      final shade = _hall(3, 0);
      shade.map.cells[shade.tile.$2][shade.tile.$1] = 's';
      _run(shade, 200);
      expect(shade.hits, 0);
    });

    test('being noticed takes a moment, longer from afar', () {
      int until(int dx) {
        final s = _hall(dx, 0);
        var n = 0;
        while (s.hits == 0 && n++ < 200) {
          _run(s, 1);
        }
        return n;
      }

      expect(until(2), greaterThan(15));
      expect(until(4), greaterThan(until(2)));
    });

    test('a chase ends in the last room, or in a bush', () {
      final s = _hall(3, 0);
      _run(s, 240);
      expect((s.hearts, s.falls), (2, 0));
      final t = _hall(4, 0);
      while (t.hits == 0) {
        _run(t, 1);
      }
      final g = t.map.guards.first;
      expect(g.mood, GuardMood.chase);
      // Somebody who runs gets away.
      _run(t, 60, const StagePad(x: 1, held: 2));
      _run(t, 60, const StagePad(y: 1, held: 2));
      expect(t.hearts, 3);
    });
  });

  group('ears', () {
    test('running is heard, sneaking is not', () {
      final s = _hall(-3, 0);
      _run(s, 20, const StagePad(y: 1));
      expect(s.map.guards.first.mood, GuardMood.round);
      final t = _hall(-3, 0);
      _run(t, 30, const StagePad(y: 1, held: 2));
      expect(t.map.guards.first.mood, GuardMood.curious);
    });

    test('a pebble lures a guard away, and it comes back to its round', () {
      final s = _hall(-3, 0)
        ..lookX = 0
        ..lookY = 1;
      final g = s.map.guards.first;
      final (x, y) = (g.x, g.y);
      _run(s, 1, const StagePad(held: 1, pressed: 1));
      expect(s.pebbles, 2);
      _run(s, 60);
      expect(g.mood, GuardMood.curious);
      _run(s, 60);
      expect((g.x - x).abs() + (g.y - y).abs(), greaterThan(6));
      s.safeSteps = 2000;
      _run(s, 700);
      expect(g.mood, GuardMood.round);
      expect((g.x - x).abs() + (g.y - y).abs(), lessThan(1));
    });

    test('hounds hear twice as far, lamps nothing', () {
      final hound = _hall(-6, 0, kind: GuardKind.hound)..noise(5.5 * 12 - 80, 0, 0);
      final g = hound.map.guards.first;
      hound.noise(g.x - 80, g.y, 46);
      expect(g.mood, GuardMood.curious);
      final lamp = _hall(-3, 0, kind: GuardKind.lamp);
      lamp.noise(lamp.map.guards.first.x, lamp.map.guards.first.y, 60);
      expect(lamp.map.guards.first.mood, GuardMood.round);
    });
  });

  group('doors', () {
    test('a lock opens with three good presses; a bad one is loud', () {
      final s = _sim(7);
      final (x, y) = s.map.locks.firstWhere((l) => l.$1 == 7);
      s.map.guards.clear();
      s.body
        ..x = (x + 0.5) * kFloorTile - 4
        ..y = (y + 1.5) * kFloorTile - 4;
      expect(s.atLock, isTrue);
      _run(s, 1, const StagePad(pressed: 1));
      expect(s.lock, isNotNull);
      _run(s, 3);
      _run(s, 1, const StagePad(pressed: 1));
      expect((s.lock!.pins, s.noises.length), (0, 1));
      var n = 0;
      while (s.lock != null && n++ < 600) {
        final good = s.lock!.good && s.lock!.timer % 36 == 18;
        _run(s, 1, StagePad(pressed: good ? 1 : 0));
      }
      expect(s.map.at(x, y), '.');
      expect(n, lessThan(240));
    });

    test('the way out needs the treasure', () {
      final s = _sim();
      s.map.guards.clear();
      final exit = s.map.cells.indexWhere((r) => r.contains('E'));
      s.body
        ..x = 7.5 * kFloorTile - 4
        ..y = (exit + 1) * kFloorTile + 1;
      _run(s, 30, const StagePad(y: -1));
      expect(s.won, isFalse);
      s.treasure = true;
      _run(s, 3, const StagePad(y: -1));
      expect(s.won, isTrue);
    });

    test('a light barrier that is on raises the alarm', () {
      final s = _hall(-3, 6);
      s.map.guards.clear();
      s.map.cells[s.tile.$2][s.tile.$1] = '=';
      _run(s, 1);
      expect((s.hearts, s.hits), (2, 1));
    });

    test('three times caught leads back to the flag; treasure and toys stay', () {
      final s = _sim();
      s.map.guards.clear();
      final (fx, fy) = s.map.flags.first;
      s.body
        ..x = (fx + 0.5) * kFloorTile - 4
        ..y = (fy + 0.5) * kFloorTile - 4;
      _run(s, 1);
      expect(s.checked((fx, fy)), isTrue);
      s
        ..treasure = true
        ..secrets = 1;
      for (var i = 0; i < 3; i++) {
        s
          ..safeSteps = 0
          ..caught();
      }
      expect((s.hearts, s.falls, s.treasure, s.secrets), (3, 1, true, 1));
      expect((s.body.cy - fy * 12).abs(), lessThan(14));
    });
  });

  group('halls', () {
    test('six owners, each with an own mix of senses', () {
      expect({for (final h in kHeists) '${h.first}${h.second}'}.length, 6);
      expect({for (final h in kHeists) h.second.first}.length, greaterThan(4));
      for (final h in kHeists) {
        expect({...h.first, ...h.second}.length, greaterThanOrEqualTo(3), reason: h.name);
        expect(h.second.length, greaterThan(h.first.length), reason: h.name);
      }
    });

    for (final (w, master) in [
      for (var w = 0; w < 6; w++) ...[(w, false), (w, true)],
    ]) {
      final name = '${master ? 'Master ' : ''}${kHeists[w].name}';
      test('$name: every sense can be fooled from anywhere, in both phases', () {
        for (final second in [false, true]) {
          final plan = master ? masterHeist(w) : kHeists[w];
          for (final sense in {...second ? plan.second : plan.first}) {
            for (final (x, y) in const [(2, 13), (12, 2), (7, 9), (1, 7), (12, 11)]) {
              /// Hits with one way to play, or null for a place inside a crate.
              int? hitsOf(Thief thief) {
                final s = _sim(w * 5 + 4, master)..toBoss();
                _run(s, 1);
                if (second) s.map.loot.removeRange(0, (s.fight!.total + 1) ~/ 2);
                if (s.map.solid(x, y)) return null;
                expect(s.fight!.second, second);
                s.body
                  ..x = (x + 0.5) * kFloorTile - 4
                  ..y = (y + 0.5) * kFloorTile - 4;
                final b = s.fight!..now(sense);
                expect(b.tell, greaterThanOrEqualTo(21));
                expect(b.exposed(s.body.cx, s.body.cy, moving: true), isFalse, reason: 'a warning first');
                var n = 0;
                while (b.mode != HeistMode.wait && b.mode != HeistMode.beaten && n++ < 1200) {
                  _run(s, 1, thief.next(s));
                }
                expect(n, lessThan(1200));
                return s.hits;
              }

              final ways = [Thief(), Thief(patient: true), Thief(far: 30, wide: 160)];
              expect(ways.any((t) => (hitsOf(t) ?? 0) == 0), isTrue, reason: '$sense second=$second from $x,$y');
            }
          }
        }
      });
    }

    for (final (w, master) in [
      for (var w = 0; w < 6; w++) ...[(w, false), (w, true)],
    ]) {
      final name = '${master ? 'Master ' : ''}${kHeists[w].name}';
      test('$name can be robbed without being caught, in time', () {
        final s = _sim(w * 5 + 4, master)..toBoss();
        _run(s, 1);
        final thief = Thief();
        while (!s.won && s.time < 200) {
          _run(s, 1, thief.next(s));
        }
        expect((s.won, s.hits), (true, 0));
        expect(s.time, lessThan(s.stage.targetSeconds * 0.75));
      });
    }

    test('three times caught in the hall starts the hall again', () {
      final s = _sim(4)..toBoss();
      _run(s, 1);
      s.map.loot.removeLast();
      for (var i = 0; i < 3; i++) {
        s
          ..safeSteps = 0
          ..caught();
      }
      expect((s.fight, s.map.loot.length, s.falls), (null, 4, 1));
    });
  });

  group('after the ending', () {
    test('ghost runs give stars for not being seen', () {
      final s = ShadowSim(runOf(_game, 30));
      expect((s.ghost, s.pebbles), (true, 0));
      final t = ShadowSim(runOf(_game, 36));
      expect((t.ghost, t.pebbles), (false, 3));
      expect(t.map.height, greaterThan(s.map.height));
    });
  });
}
