import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/pixel_rally_game.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_car.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_champion.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_driver.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sim.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_track.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_tracks.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';

const _game = PixelRallyGame();

RallySim _sim([int stage = 0]) => RallySim(runOf(_game, stage));

void _run(RallySim s, int steps, [StagePad pad = StagePad.none]) {
  for (var i = 0; i < steps; i++) {
    s
      ..advance(pad)
      ..cues.clear();
  }
}

/// Only one car on the track, driven by [temper].
RallySim _alone(int stage, Temper temper) {
  final s = _sim(stage)
    ..autopilot = true
    ..champion = null
    ..countdown = 1;
  s.cars.removeRange(1, s.cars.length);
  s.drivers
    ..clear()
    ..add(Driver(s, s.player, temper));
  return s;
}

/// Steps of the fastest lap of three.
int _bestLap(RallySim s) {
  final at = <int>[s.frame];
  while (s.player.finished == null && s.frame < 12000) {
    _run(s, 1);
    if (s.player.lap >= at.length) at.add(s.frame);
  }
  return [for (var i = 1; i < at.length; i++) at[i] - at[i - 1]].reduce((a, b) => a < b ? a : b);
}

/// Different ways to drive; one of them has to get through.
const List<Temper> _styles = [
  Temper('Slides', pace: 1, cuts: 15, drifts: true),
  Temper('Middle', pace: 1, cuts: 0),
  Temper('Wide', pace: 1, cuts: 8),
];

/// Lets a champion do one trick on the first straight and returns what hit
/// the player.
List<String> _meet(int w, Trick trick, int lead, Temper style, {required bool second}) {
  final s = _sim(w * 5 + 4)
    ..autopilot = true
    ..countdown = 0;
  s.cars.removeWhere((c) => c.driver > 0 && c.driver < 6);
  final his = s.drivers.last;
  s.drivers
    ..clear()
    ..add(Driver(s, s.player, style))
    ..add(his);
  final c = s.champion!.car;
  s.player
    ..line(s.track.length - 2, 0)
    ..travel = (second ? 2 : 0) * s.track.length + 2
    ..speed = 105;
  c
    ..line(s.track.length - 2 - lead, 12)
    ..travel = s.player.travel + lead
    ..speed = 105;
  s.champion!.now(trick);
  _run(s, Champion.tellSteps - 1);
  expect((s.hazards.length, s.shells.length), (0, 0), reason: 'a warning first');
  s.champion!.only = trick;
  _run(s, 330);
  return s.log;
}

void main() {
  checkCampaignData(_game);
  checkCampaignOnScreen(_game);
  checkCampaignDrawing(_game, steps: 700);
  checkCampaignExtras(_game);

  test('a person stays on the road without steering, but steering changes the side', () {
    final s = RallySim(runOf(_game, 0));
    var grass = 0;
    while (s.frame < 60 * 40) {
      s
        ..advance(const StagePad(thumbs: true))
        ..cues.clear();
      if (s.player.onGrass) grass++;
    }
    expect(grass, lessThan(60));
    final (l, r) = (RallySim(runOf(_game, 0)), RallySim(runOf(_game, 0)));
    for (var i = 0; i < 60 * 6; i++) {
      l
        ..advance(const StagePad(x: -0.6, thumbs: true))
        ..cues.clear();
      r
        ..advance(const StagePad(x: 0.6, thumbs: true))
        ..cues.clear();
    }
    expect(r.player.side, greaterThan(l.player.side + 10));
  });

  group('tracks', () {
    test('thirty different closed loops that never cross themselves', () {
      expect(kRallyTracks.length, 30);
      expect({for (final (p, _) in kRallyTracks) p}.length, 30);
      for (final (i, (plan, things)) in kRallyTracks.indexed) {
        final reason = _game.spec.stageAt(i).label;
        expect(things.length, plan.length, reason: reason);
        for (final mirror in [false, true]) {
          final t = RallyTrack(plan, things, mirror: mirror);
          expect(t.closes, isTrue, reason: reason);
          expect(t.cells.values.every((c) => c.length == 1), isTrue, reason: reason);
        }
        final t = RallyTrack(plan, things);
        // Room for the grid behind the line and a straight ahead of it.
        expect((plan[0], plan[1], plan[plan.length - 1]), ('S', 'S', 'S'), reason: reason);
        int count(RoadThing x) => t.items.where((i) => i.thing == x).length;
        expect(count(RoadThing.postcard), _game.spec.stageAt(i).secrets, reason: reason);
        expect(count(RoadThing.box), 9, reason: reason);
        expect(count(RoadThing.boost), greaterThan(1), reason: reason);
      }
    });

    test('postcards lie on the grass inside the fence', () {
      for (final (plan, things) in kRallyTracks) {
        final t = RallyTrack(plan, things);
        for (final i in t.items.where((i) => i.thing == RoadThing.postcard)) {
          expect(i.side.abs(), inExclusiveRange(kRoad + 5, kRoad + kVerge - 5));
        }
      }
    });
  });

  group('driving', () {
    test('starts slowly, reaches top speed, is slow on grass and stays inside', () {
      final s = _alone(0, kTempers.first)..autopilot = false;
      _run(s, 20);
      expect(s.player.speed, lessThan(70));
      final fast = _alone(0, kTempers.first);
      _run(fast, 200);
      expect(fast.player.speed, greaterThan(100));
      _run(s, 900, const StagePad(x: 1));
      expect(s.player.side.abs(), lessThan(kRoad + kVerge));
    });

    test('drifting turns tighter, fills the meter, and B turns it into speed', () {
      final car = Car(RallyTrack(kRallyTracks[0].$1, kRallyTracks[0].$2), 0)
        ..line(0, 0)
        ..speed = 110;
      final before = car.heading;
      for (var i = 0; i < 30; i++) {
        car.step(const Drive(steer: 1, drift: true));
      }
      expect(car.heading - before, greaterThan(1.2));
      expect(car.meter, greaterThan(0.1));
      car
        ..meter = 0.5
        ..step(const Drive(turbo: true));
      expect((car.meter, car.boost > 40), (0, true));
    });

    test('a slide around the bends beats driving without', () {
      var with_ = 0;
      var without = 0;
      for (final i in const [1, 7, 13, 18, 25]) {
        with_ += _bestLap(_alone(i, kTempers.first));
        without += _bestLap(_alone(i, const Temper('Plain', pace: 1, cuts: 15)));
      }
      expect(with_, lessThan(without));
    });
  });

  group('races', () {
    for (var w = 0; w < 6; w++) {
      test('cup ${w + 1}: all rivals finish, a good drive wins in time', () {
        for (var i = 0; i < 5; i++) {
          final s = _sim(w * 5 + i)..autopilot = true;
          final label = s.stage.label;
          while (!s.won && !s.failed && s.time < 300) {
            _run(s, 1);
          }
          expect(s.won, isTrue, reason: '$label place ${s.placeOf(s.player)}');
          expect(s.time, inInclusiveRange(85, s.stage.targetSeconds), reason: label);
          // The others keep going after the finish.
          for (var n = 0; n < 3600 && s.cars.any((c) => c.finished == null); n++) {
            s
              ..frame += 1
              ..step(StagePad.none)
              ..cues.clear();
          }
          expect(s.cars.every((c) => c.finished != null), isTrue, reason: '$label: somebody never finishes');
        }
      });
    }

    test("the player's best lap beats the champion's on every final", () {
      for (var w = 0; w < 6; w++) {
        final champion = kTempers.last;
        final his = Temper(
          champion.name,
          pace: champion.pace * kCupPace[w],
          cuts: champion.cuts,
          drifts: champion.drifts,
        );
        final a = _alone(w * 5 + 4, his);
        // Drives at its own pace, not at the player's.
        final car = Car(a.track, 6)..line(4, 0);
        a.cars
          ..clear()
          ..add(car);
        final driver = Driver(a, car, his);
        var steps = 0;
        var lapAt = 0;
        var best = 99999;
        while (car.travel < a.track.length * 3 && steps < 12000) {
          steps++;
          final lap = car.lap;
          car.step(driver.next(), pace: his.pace);
          if (car.lap > lap) {
            if (steps - lapAt < best) best = steps - lapAt;
            lapAt = steps;
          }
        }
        expect(_bestLap(_alone(w * 5 + 4, kTempers.first)), lessThan(best), reason: 'cup ${w + 1}');
      }
    });

    test('doing nothing loses a race, but nothing else', () {
      final s = _sim(4);
      while (!s.won && !s.failed && s.time < 400) {
        _run(s, 1, StagePad(x: s.player.side > 0 ? -0.4 : 0.4));
        if (s.time > 60) break;
      }
      expect(s.won, isFalse);
      final c = _sim(4)..countdown = 0;
      c.player.travel = c.track.length * kLaps - 1;
      c.champion!.car.finished = 1;
      while (!c.failed && !c.won) {
        _run(c, 1);
      }
      expect((c.failed, c.won), (true, false));
    });

    test('rivals are held together, but only a little', () {
      final s = _sim();
      final rival = s.cars[1];
      s.player.travel = 0;
      rival.travel = 400;
      final ahead = s.paceOf(rival);
      rival.travel = -400;
      final behind = s.paceOf(rival);
      expect(behind / ahead, inExclusiveRange(1.03, 1.1));
      expect(behind, lessThan(1));
    });

    test('things from boxes: slick, shell and fizz', () {
      final s = _sim()..countdown = 0;
      _run(s, 100);
      s.player.item = RallyItem.oil;
      _run(s, 1, const StagePad(pressed: 4));
      expect((s.hazards.length, s.player.item), (1, null));
      s.player.item = RallyItem.fizz;
      _run(s, 1, const StagePad(pressed: 4));
      expect(s.player.boost, greaterThan(50));
      s.player.item = RallyItem.shell;
      _run(s, 1, const StagePad(pressed: 4));
      expect(s.shells, hasLength(1));
      final victim = s.cars[1];
      expect(victim.startSpin(), isTrue);
      expect(victim.startSpin(), isFalse, reason: 'not twice in a row');
    });
  });

  group('champions', () {
    test('six with their own mix of tricks', () {
      expect({for (final c in kChampions) '${c.first}${c.second}'}.length, 6);
      for (final c in kChampions) {
        expect({...c.first, ...c.second}.length, greaterThanOrEqualTo(3), reason: c.name);
        expect(c.first, isNot(c.second), reason: c.name);
      }
    });

    for (var w = 0; w < 6; w++) {
      test('${kChampions[w].name}: every trick is announced and leaves a way through', () {
        final plan = kChampions[w];
        for (final second in [false, true]) {
          for (final trick in {...second ? plan.second : plan.first}) {
            for (final lead in [70, -30]) {
              final logs = [for (final t in _styles) _meet(w, trick, lead, t, second: second)];
              expect(logs, contains(isEmpty), reason: '$trick second=$second lead=$lead');
            }
          }
        }
      });
    }
  });

  group('after the ending', () {
    test('time trial: alone, saves the best lap and its ghost', () {
      final data = <String, dynamic>{};
      final s = RallySim(runOf(_game, 30, data: data))..autopilot = true;
      expect((s.trial, s.cars.length, s.ghost), (true, 1, null));
      while (!s.won) {
        _run(s, 1);
      }
      final lap = data['lap0'] as int;
      expect(s.time, closeTo(lap / 60, 0.001));
      expect((data['ghost0'] as List).length, closeTo(lap / kGhostStep * 2, 4));
      final again = RallySim(runOf(_game, 30, data: data));
      _run(again, 260);
      expect(again.ghostAt, isNotNull);
      // A slow lap does not replace it.
      again
        ..lapStart = -5000
        ..player.travel = again.track.length - 1;
      _run(again, 60);
      expect(data['lap0'], lap);
    });

    test('mirror cup: the finals the other way round, with their champions', () {
      final s = RallySim(runOf(_game, 36 + 2));
      final plain = _sim(14);
      expect((s.mirror, s.champion!.plan.name), (true, plain.champion!.plan.name));
      final p = plain.track.points[90];
      final q = s.track.points[90];
      expect(q.x, closeTo(p.x, 0.01));
      expect(q.y, closeTo(-p.y, 0.01));
    });
  });
}
