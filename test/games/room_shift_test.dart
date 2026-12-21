import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_game.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_logic.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_sprites.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_view.dart';
import 'package:pocket_pixels/games/shared/results_view.dart';

import '../helpers/game_harness.dart';

RoomShiftLevel _level(int i) => RoomShiftGenerator.generate(LevelConfig.forLevel('room_shift', i));

void _skipTo(RoomShiftLogic logic, RoomPhase phase) {
  for (var i = 0; i < 4000 && logic.phase != phase; i++) {
    logic.update(0.05);
  }
}

void main() {
  test('what counts as changed is exactly what differs, on all 30 levels', () {
    for (var l = 0; l < 30; l++) {
      final level = _level(l);
      expect(level.rounds.length, RoomShiftGenerator.roundsFor(l));
      for (final r in level.rounds) {
        final reason = 'level $l';
        expect(r.changes.length, RoomShiftGenerator.changesFor(l), reason: reason);
        final differs = {
          for (var p = 0; p < kPlaces; p++)
            if (r.before[p] != r.after[p]) p,
        };
        final listed = [for (final c in r.changes) ...c.places];
        expect(listed.toSet().length, listed.length, reason: '$reason: a place belongs to one change only');
        expect(listed.toSet(), differs, reason: reason);
        for (final room in [r.before, r.after]) {
          final things = room.where((o) => o >= 0).toList();
          expect(things.toSet().length, things.length, reason: '$reason: no thing appears twice');
          for (var p = 0; p < kPlaces; p++) {
            if (room[p] >= 0) expect(room[p] < kWallObjects, p < kWallPlaces, reason: reason);
          }
        }
        for (final c in r.changes) {
          final a = c.places.first;
          final b = c.places.last;
          switch (c.kind) {
            case ShiftKind.vanish:
              expect(c.places.length, 1);
              expect(r.before[a], greaterThanOrEqualTo(0));
              expect(r.after, isNot(contains(r.before[a])));
            case ShiftKind.move:
              expect(r.before[b], -1);
              expect(r.after[a], -1);
              expect(r.after[b], r.before[a]);
            case ShiftKind.swap:
              expect(l, greaterThanOrEqualTo(RoomShiftGenerator.swapsFrom));
              expect(r.after[a], r.before[b]);
              expect(r.after[b], r.before[a]);
              expect(r.before[a], isNot(-1));
              expect(r.before[b], isNot(-1));
          }
        }
      }
    }
  });

  test('all kinds of change turn up and difficulty rises', () {
    final kinds = {
      for (var l = 0; l < 30; l++)
        for (final r in _level(l).rounds)
          for (final c in r.changes) c.kind,
    };
    expect(kinds, ShiftKind.values.toSet());
    for (var l = 1; l < 30; l++) {
      expect(RoomShiftGenerator.changesFor(l), greaterThanOrEqualTo(RoomShiftGenerator.changesFor(l - 1)));
      expect(_level(l).lookSeconds, lessThan(_level(l - 1).lookSeconds));
      expect(
        _level(l).rounds.first.before.where((o) => o >= 0).length,
        greaterThanOrEqualTo(_level(l - 1).rounds.first.before.where((o) => o >= 0).length),
      );
      expect(RoomShiftLogic.longest(_level(l)), lessThan(240));
    }
  });

  test('generation is deterministic per seed', () {
    for (final (i, r) in _level(20).rounds.indexed) {
      expect(r.before, _level(20).rounds[i].before);
      expect(r.after, _level(20).rounds[i].after);
    }
  });

  test('either place finds a move or swap; empty place finds a vanished thing', () {
    for (var l = 0; l < 30; l++) {
      for (final useLast in [false, true]) {
        final logic = RoomShiftLogic(_level(l));
        while (logic.phase != RoomPhase.done) {
          expect(logic.tap(0), RoomTap.ignored); // no taps while looking
          _skipTo(logic, RoomPhase.answer);
          final changes = logic.round.changes;
          for (final (i, c) in changes.indexed) {
            final outcome = logic.tap(useLast ? c.places.last : c.places.first);
            expect(outcome, i == changes.length - 1 ? RoomTap.roundOver : RoomTap.found);
          }
          logic.update(RoomShiftLogic.revealSeconds);
        }
        expect(logic.mistakes, 0);
        expect(logic.foundTotal, logic.level.totalChanges);
        expect(logic.progress, 1);
      }
    }
  });

  test('misses count once per place and three of them reveal the round', () {
    final logic = RoomShiftLogic(_level(29));
    _skipTo(logic, RoomPhase.answer);
    final same = [
      for (var p = 0; p < kPlaces; p++)
        if (logic.changeAt(p) < 0) p,
    ];
    expect(logic.tap(same[0]), RoomTap.wrong);
    expect(logic.tap(same[0]), RoomTap.ignored);
    expect(logic.tap(same[1]), RoomTap.wrong);
    expect(logic.tap(logic.round.changes.first.places.first), RoomTap.found);
    expect(logic.tap(logic.round.changes.first.places.last), RoomTap.ignored);
    expect(logic.tap(same[2]), RoomTap.wrong);
    expect(logic.phase, RoomPhase.reveal);
    expect(logic.wrongTotal, 3);
    expect(logic.missedTotal, 3);
  });

  test('a round left alone ends by itself', () {
    final logic = RoomShiftLogic(_level(0));
    _skipTo(logic, RoomPhase.done);
    expect(logic.phase, RoomPhase.done);
    expect(logic.missedTotal, logic.level.totalChanges);
  });

  test('stars', () {
    int stars(int found, int mistakes) => RoomShiftLogic.stars(found: found, total: 8, mistakes: mistakes, rounds: 4);
    expect(stars(8, 0), 3);
    expect(stars(8, 1), 3);
    expect(stars(8, 4), 2);
    expect(stars(6, 5), 1);
    expect(stars(4, 9), 1);
    expect(stars(3, 9), 0);
  });

  test('sprites are 14x14 with distinct outlines, places are big enough', () {
    expect(RoomSprites.wall.length, kWallObjects);
    expect(RoomSprites.floor.length, kFloorObjects);
    for (final s in RoomSprites.all) {
      expect(s.length, 14);
      expect(s.every((r) => r.length == 14), isTrue);
    }
    expect({for (final s in RoomSprites.shadows) s.join()}.length, RoomSprites.all.length);
    for (var p = 0; p < kPlaces; p++) {
      expect(RoomLayout.place(p).shortestSide, greaterThanOrEqualTo(22));
      expect(RoomLayout.hit(RoomLayout.place(p).center), p);
    }
  });

  testWidgets('level 1 can be played on screen', (tester) async {
    await pumpGame(tester, const RoomShiftGame());
    await skipNote(tester);
    expect(find.text('REMEMBER THE ROOM'), findsOneWidget);
    final view = tester.getRect(find.byType(RoomShiftView));
    for (final round in _level(0).rounds) {
      for (var i = 0; i < 400 && find.text('TAP WHAT CHANGED').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      final p = RoomLayout.place(round.changes.first.places.first).center;
      await tester.tapAt(view.topLeft + p * (view.width / 180));
      await tester.pump(const Duration(milliseconds: 40));
      expect(find.text('ALL FOUND!'), findsOneWidget);
    }
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.byType(ResultsView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
