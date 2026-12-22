import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_car.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_champion.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_driver.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_extras.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sim.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_track.dart';
import 'package:pocket_pixels/games/adventure/shared/ghost.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import 'pixel_rally_pilot.dart';

RallySim _master(int stage) => RallySim(runOf(rallyGame, stage, master: true));

RallySim _room({int stage = 0, int from = 0, Map<String, num> options = const {}}) =>
    RallySim(StageRun(rallyGame.spec.stages[stage], kind: PlayKind.room, from: from, options: options));

/// Different ways to drive; one of them has to get through.
const List<Temper> _styles = [
  Temper('Slides', pace: 1, cuts: 15, drifts: true),
  Temper('Middle', pace: 1, cuts: 0),
  Temper('Wide', pace: 1, cuts: 8),
  Temper('Left', pace: 1, cuts: 0, lane: -14),
  Temper('Right', pace: 1, cuts: 0, lane: 14),
];

/// Lets a Master champion do one trick on the first straight and returns what
/// hit the player.
List<String> _meet(int w, Trick trick, int lead, Temper style, {required bool second}) {
  final s = _master(w * 5 + 4)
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
  void run(int steps) {
    for (var i = 0; i < steps; i++) {
      s
        ..advance(StagePad.none)
        ..cues.clear();
    }
  }

  expect(s.champion!.warning, inInclusiveRange(21, 40));
  s.champion!.now(trick);
  run(s.champion!.warning - 1);
  expect((s.hazards.length, s.shells.length), (0, 0), reason: 'a warning first');
  s.champion!.only = trick;
  run(330);
  return s.log;
}

void main() {
  group('Master Quest', () {
    test('more on the road: always the same, on straights, with room beside it', () {
      for (var i = 0; i < 30; i++) {
        final label = rallyGame.spec.stages[i].label;
        final plain = RallySim(runOf(rallyGame, i)).track;
        final hard = _master(i).track;
        final again = _master(i).track;
        final added = hard.items.sublist(plain.items.length);
        expect(added.length, greaterThan(1), reason: label);
        expect(
          [for (final a in added) (a.at, a.side)],
          [for (final a in again.items.sublist(plain.items.length)) (a.at, a.side)],
        );
        expect(plain.items.any((a) => a.thing == RoadThing.cone), isFalse);
        for (final a in added) {
          for (var k = -8; k <= 7; k++) {
            expect(hard.point(a.at + k).bend, 0, reason: '$label at ${a.at}');
          }
          expect(hard.items.where((o) => o != a && (o.at - a.at).abs() < 10), isEmpty, reason: label);
          expect(a.at, inInclusiveRange(30, hard.length - 30), reason: '$label: the grid stays free');
        }
      }
    });

    test('rivals are faster, and the track itself is not mirrored', () {
      for (var d = 1; d <= 6; d++) {
        expect(kMasterTempers[d].pace, greaterThan(kTempers[d].pace), reason: kTempers[d].name);
      }
      final plain = RallySim(runOf(rallyGame, 4));
      final hard = _master(4);
      expect(hard.paceOf(hard.cars[1]), greaterThan(plain.paceOf(plain.cars[1])));
      expect((hard.mirror, hard.run.mirrored), (false, true), reason: 'the view does the mirroring');
      expect(hard.track.points[90].y, plain.track.points[90].y);
    });

    test('every champion has one new trick in both parts of the race', () {
      expect(kMasterTricks.toSet(), hasLength(6));
      for (var w = 0; w < 6; w++) {
        final c = _master(w * 5 + 4).champion!;
        final plain = RallySim(runOf(rallyGame, w * 5 + 4)).champion!;
        expect(plain.warning, Champion.tellSteps);
        for (final (lap, usual) in [(0, c.plan.first), (2, c.plan.second)]) {
          c.car.travel = plain.car.travel = lap * c.sim.track.length + 5;
          expect(usual, isNot(contains(kMasterTricks[w])));
          expect(plain.tricks, usual);
          expect(c.tricks, [...usual, kMasterTricks[w]]);
        }
      }
    });

    for (var w = 0; w < 6; w++) {
      test('${kChampions[w].name}: every trick is announced and leaves a way through', () {
        for (final second in [false, true]) {
          final plan = kChampions[w];
          for (final trick in {...second ? plan.second : plan.first, kMasterTricks[w]}) {
            for (final lead in [70, -30]) {
              final logs = [for (final t in _styles) _meet(w, trick, lead, t, second: second)];
              expect(logs, contains(isEmpty), reason: '$trick second=$second lead=$lead');
            }
          }
        }
      });
    }

    test('what the new things do', () {
      RallySim meet(HazardKind kind, {double roll = 0}) {
        final s = _room(options: {'rivals': 0, 'item': 2, 'meter': 0.2})..countdown = 0;
        s.player
          ..line(s.track.length - 5, 0)
          ..speed = 100;
        s.hazards.add(Hazard(kind, s.track, 7, 0, owner: Car(s.track, 6), roll: roll)..age = 30);
        for (var i = 0; i < 20; i++) {
          s
            ..advance(StagePad.none)
            ..cues.clear();
        }
        return s;
      }

      expect(meet(HazardKind.turnip).log, ['turnip']);
      expect(meet(HazardKind.flame).log, ['flame']);
      expect(meet(HazardKind.snowball).player.spin, greaterThan(0));
      expect(meet(HazardKind.lamp).player.spin, greaterThan(0));
      final p = meet(HazardKind.pickle);
      expect((p.player.item, p.player.meter), (null, 0));
      final wet = meet(HazardKind.water, roll: 1);
      expect(wet.log, isEmpty);
      expect(wet.player.side, greaterThan(4));
      expect(meet(HazardKind.water, roll: -1).player.side, lessThan(-4));
    });
  });

  group('rooms', () {
    test('start in the lap they say, with what they say', () {
      for (final from in [0, 1, 2]) {
        final s = _room(from: from);
        expect(s.player.travel, inInclusiveRange(from * s.track.length - 30, from * s.track.length));
        expect(s.placeOf(s.player), 6);
      }
      expect(_room(from: 7).player.travel, lessThan(0), reason: 'there is no such lap');
      final o = _room(stage: 4, options: {'rivals': 1, 'item': 2, 'meter': 1, 'grip': 0.5});
      expect((o.cars.length, o.cars.last.driver, o.champion!.car == o.cars.last), (2, 6, true));
      expect((o.player.item, o.player.meter, o.player.grip), (RallyItem.fizz, 1, 0.5));
    });

    for (final (i, r) in rallyGame.spec.rooms.indexed) {
      test('${r.name} can be won in time for three stars', () {
        final times = <double>[];
        for (final style in rallyStyles) {
          final s = RallySim(roomOf(rallyGame, i));
          drive(s, RallyPilot(s, style, postcards: r.rule.allSecrets));
          if (s.won) times.add(s.time);
        }
        expect(times, isNotEmpty);
        times.sort();
        expect(times.first, inInclusiveRange(r.fast * 0.88, r.fast));
      });
    }

    test('doing nothing loses every room', () {
      for (final (i, r) in rallyGame.spec.rooms.indexed) {
        final s = RallySim(roomOf(rallyGame, i));
        while (!s.won && !s.failed && s.time < 60) {
          s
            ..advance(StagePad.none)
            ..cues.clear();
        }
        expect(s.won, isFalse, reason: r.name);
      }
    });
  });

  group('ghost', () {
    test('a recorded race replays to the same finish', () {
      StageRun run() => StageRun(rallyGame.spec.stages[2], kind: PlayKind.trial);
      final live = RallySim(run());
      final pilot = RallyPilot(live, rallyStyles.first);
      final tape = GhostTape();
      while (!live.won && !live.failed) {
        final pad = GhostTape.rounded(pilot.next());
        live
          ..advance(pad)
          ..cues.clear();
        tape.add(pad, live.ghostPose!);
      }
      expect(live.won, isTrue);
      final copy = GhostTape.tryDecode(tape.encode())!;
      final again = RallySim(run());
      for (final pad in copy.replay) {
        again
          ..advance(pad)
          ..cues.clear();
      }
      expect((again.won, again.frame), (true, live.frame));
      expect((again.player.x, again.player.y), (live.player.x, live.player.y));
      // The ghost is where the car was, and looks the same way.
      final mid = copy.at(live.frame ~/ 2)!;
      expect(mid.pose, inInclusiveRange(0, 359));
      expect(live.track.nearest(mid.x, mid.y, 0, reach: live.track.length ~/ 2), isNonNegative);
      expect(copy.at(0)!.pose, 0, reason: 'the grid looks to the right');
    });

    test('the post-game keeps its own', () {
      expect(RallySim(runOf(rallyGame, 30)).ghostPose, isNull);
    });
  });
}
