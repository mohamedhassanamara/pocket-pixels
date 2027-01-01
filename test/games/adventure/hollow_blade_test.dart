import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_boss.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_extras.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_map.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sim.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/hollow_blade_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/tile_world.dart';

import '../../helpers/campaign_harness.dart';

const _game = HollowBladeGame();
const _a = 1;
const _b = 2;
const _c = 4;
const _d = 8;

BladeSim _sim([int stage = 0, bool master = false]) => BladeSim(runOf(_game, stage, master: master));

StagePad _pad({num x = 0, num y = 0, int held = 0, int pressed = 0}) =>
    StagePad(x: x.toDouble(), y: y.toDouble(), held: held, pressed: pressed);

/// A box of ten around a point.
Body _box(double x, double y) => Body(x - 5, y - 5, 10, 10);

/// An empty room to try things in.
BladeSim _lab(Tool tool, {int stage = 29}) {
  final s = _sim(stage)
    ..visit('P', x: 42, y: 78)
    ..tools.addAll([0, 1, 2, 3, 4, 5])
    ..tool = tool
    ..dir = 1;
  s.beasts.clear();
  for (var y = 1; y < BladeRoom.h - 1; y++) {
    for (var x = 1; x < BladeRoom.w - 1; x++) {
      s.room.tiles[y][x] = '.';
    }
  }
  return s;
}

void _run(BladeSim s, int steps, [StagePad pad = StagePad.none]) {
  for (var i = 0; i < steps; i++) {
    s
      ..advance(pad)
      ..cues.clear();
  }
}

void _press(BladeSim s, int button) => _run(s, 1, StagePad(held: button, pressed: button));

int _tx(BladeSim s) => (s.body.cx / kBladeTile).floor();
int _ty(BladeSim s) => (s.body.cy / kBladeTile).floor();

/// Walks to a tile with the pad alone; false when it cannot.
bool _walk(BladeSim s, (int, int) goal, {bool Function()? until}) {
  final from = {goal: goal};
  final open = [goal];
  for (var i = 0; i < open.length; i++) {
    final (x, y) = open[i];
    for (final (dx, dy) in kDirs) {
      final n = (x + dx, y + dy);
      if (from.containsKey(n) || n.$1 < 0 || n.$2 < 0 || n.$1 >= BladeRoom.w || n.$2 >= BladeRoom.h) continue;
      if (s.blocked(n.$1, n.$2) || '~_^X'.contains(s.at(n.$1, n.$2))) continue;
      from[n] = (x, y);
      open.add(n);
    }
  }
  final room = s.room;
  for (var i = 0; i < 1500; i++) {
    if (until?.call() ?? false) return true;
    if (!identical(s.room, room)) return true;
    final here = (_tx(s), _ty(s));
    final next = from[here];
    if (next == null) return false;
    final gx = (next.$1 + 0.5) * kBladeTile - s.body.cx;
    final gy = (next.$2 + 0.5) * kBladeTile - s.body.cy;
    if (here == goal && gx.abs() < 1.5 && gy.abs() < 1.5) return until == null;
    // Lines up first, then goes.
    final alongX = next.$1 != here.$1;
    final x = alongX ? (gy.abs() > 1.2 ? 0 : gx.sign.toInt()) : (gx.abs() > 1.2 ? gx.sign.toInt() : 0);
    final y = alongX ? (gy.abs() > 1.2 ? gy.sign.toInt() : 0) : (gx.abs() > 1.2 ? 0 : gy.sign.toInt());
    _run(s, 1, _pad(x: x, y: y));
    s.safeSteps = 99;
  }
  return false;
}

/// Takes puzzles, gaps and creatures out of the way; the map test covers those.
void _ease(BladeSim s) {
  s.beasts.clear();
  for (var y = 0; y < BladeRoom.h; y++) {
    for (var x = 0; x < BladeRoom.w; x++) {
      if ('~_^cxoBTsmhg'.contains(s.room.tiles[y][x])) s.room.tiles[y][x] = '.';
    }
  }
  if (!s.room.solved) {
    s.room.solved = true;
    for (final d in s.room.doors) {
      if (d?.kind == DoorKind.shut || d?.kind == DoorKind.cracked) d!.isOpen = true;
    }
  }
  for (final d in s.room.doors) {
    if (d?.kind == DoorKind.cracked) d!.isOpen = true;
  }
}

void main() {
  checkCampaignData(_game);
  checkCampaignOnScreen(_game);
  checkCampaignDrawing(
    _game,
    prepare: (s) => (s as BladeSim)
      ..keys = 2
      ..tools.addAll([0, 1, 2, 3, 4, 5]),
  );

  test('every wing can be walked from the stairs to its end, with every key and shard', () {
    for (final (stage, kind) in [
      for (final s in _game.spec.stages) ...[(s, PlayKind.campaign), (s, PlayKind.master)],
    ]) {
      final s = BladeSim(StageRun(stage, kind: kind));
      final done = <BladeRoom>{};
      for (var hop = 0; hop < 200 && !s.won && s.fight == null; hop++) {
        _ease(s);
        if (done.add(s.room)) {
          for (final spot in s.room.find('K*P')) {
            expect(_walk(s, spot), isTrue, reason: '${stage.label} room ${s.room.letter} at $spot');
          }
          for (final (x, y) in s.room.find('kt')) {
            final glyph = s.at(x, y);
            for (final (dx, dy) in kDirs) {
              final n = (x + dx, y + dy);
              if (s.blocked(n.$1, n.$2)) continue;
              if (_walk(s, n) && s.at(x, y) == glyph) {
                _run(s, 20, _pad(x: -dx, y: -dy));
              }
              if (s.at(x, y) != glyph) break;
            }
            expect(s.at(x, y), '.', reason: '${stage.label} chest in ${s.room.letter}');
          }
        }
        // Next: the nearest room not seen that can be entered, else the exit.
        final queue = [s.room];
        final first = <BladeRoom, int>{};
        BladeRoom? target;
        for (var i = 0; i < queue.length && target == null; i++) {
          final r = queue[i];
          if (!done.contains(r) && r.letter != 'Z' && r.letter != 'X') target = r;
          for (var d = 0; d < 4; d++) {
            final door = r.doors[d];
            if (door == null || !(door.isOpen || (door.kind == DoorKind.locked && s.keys > 0))) continue;
            final o = door.other(r);
            if (queue.contains(o)) continue;
            first[o] = first[r] ?? d;
            queue.add(o);
          }
        }
        target ??= queue.where((r) => r.letter == 'Z' || r.letter == 'X').firstOrNull;
        expect(target, isNotNull, reason: '${stage.label}: stuck in ${s.room.letter}');
        if (identical(target, s.room)) {
          expect(_walk(s, s.room.find('X').first, until: () => s.won), isTrue, reason: stage.label);
          break;
        }
        final d = first[target]!;
        final (gx, gy) = BladeRoom.gate(d);
        final (dx, dy) = kDirs[d];
        final was = s.room;
        if (!s.room.doors[d]!.isOpen) {
          expect(_walk(s, (gx - dx, gy - dy)), isTrue, reason: '${stage.label} lock in ${s.room.letter}');
          _run(s, 20, _pad(x: dx, y: dy));
          if (!identical(was, s.room)) continue;
        }
        expect(s.room.doors[d]!.isOpen, isTrue, reason: '${stage.label} door $d of ${s.room.letter}');
        _walk(s, (gx, gy));
        _run(s, 30, _pad(x: dx, y: dy));
        expect(identical(was, s.room), isFalse, reason: '${stage.label} leaving ${was.letter} by $d');
      }
      expect(s.won || s.fight != null, isTrue, reason: stage.label);
      expect(s.keys, 0, reason: '${stage.label}: no key left over');
      if (!stage.isBoss) expect(s.secrets, 7, reason: stage.label);
    }
  });

  test('a person stops at the edge of water and can walk along it', () {
    for (final thumbs in [true, false]) {
      final s = _lab(Tool.bombs);
      final tx = _tx(s);
      for (var y = 1; y < BladeRoom.h - 1; y++) {
        s.room.tiles[y][tx + 2] = '~';
      }
      final hearts = s.hearts;
      final y = s.body.y;
      _run(s, 60, StagePad(x: 1, thumbs: thumbs));
      expect(s.hearts, thumbs ? hearts : lessThan(hearts));
      if (!thumbs) continue;
      _run(s, 20, const StagePad(x: 1, y: 1, thumbs: true));
      expect(s.body.y, greaterThan(y + 8));
      expect(s.hearts, hearts);
    }
  });

  test('a sword press just before the last swing ends still counts, an early one does not', () {
    for (final (early, swings) in [(5, 2), (12, 1)]) {
      final s = _lab(Tool.bombs);
      _press(s, _a);
      _run(s, BladeSim.swingSteps + 4 - early);
      _press(s, _a);
      _run(s, 30);
      expect(s.swings, swings, reason: '$early steps early');
    }
  });

  group('hands', () {
    test('sword beats a creature, the shield stops what comes from the front', () {
      final s = _lab(Tool.rod);
      s.bolts.add(Bolt(100, 78, -80, 0));
      _run(s, 60, const StagePad(held: _b));
      expect(s.hits, 0);
      s.bolts.add(Bolt(4 * kBladeTile, 130, 0, -80));
      _run(s, 60, const StagePad(held: _b));
      expect(s.hits, 1, reason: 'from below it gets past');
      s
        ..body.x = 38
        ..beasts.add(Beast(0, BeastKind.spit, _box(s.body.cx + 14, s.body.cy), 2));
      for (var i = 0; i < 3 && s.beasts.isNotEmpty; i++) {
        _press(s, _a);
        _run(s, 24, _pad(x: 1));
      }
      expect(s.beasts, isEmpty);
    });

    test('a dash is fast, passes through shots and does not cross water', () {
      final s = _lab(Tool.rod);
      final x = s.body.x;
      s.bolts.add(Bolt(s.body.cx + 14, s.body.cy, -60, 0));
      _press(s, _c);
      _run(s, 12);
      expect(s.hits, 0);
      expect(s.body.x - x, inInclusiveRange(30, 50));
      s.room.tiles[6][9] = '~';
      _run(s, 40);
      while (s.body.right < 9 * kBladeTile - 2) {
        _run(s, 1, _pad(x: 1));
      }
      _press(s, _c);
      _run(s, 20);
      expect(s.hits, 0);
      expect(_tx(s), 8);
    });

    test('blocks are pushed onto plates and open what waits', () {
      final s = _sim(1)..visit('B', x: 90, y: 100);
      expect(s.room.isPuzzle, isTrue);
      final (bx, by) = s.room.find('B').first;
      final (px, py) = s.room.find('T').first;
      expect(bx, px);
      s.beasts.clear();
      final way = (py - by).sign;
      s.body
        ..x = (bx + 0.5) * kBladeTile - 4
        ..y = (by - way + 0.5) * kBladeTile - 4;
      _run(s, 200, _pad(y: way));
      expect(s.room.solved, isTrue);
    });

    test('hearts run out: back to the shrine, keys and doors stay', () {
      final s = _sim(1);
      final p = s.map.rooms.firstWhere((r) => r.has('P'));
      s.visit(p.letter);
      final (x, y) = p.find('P').first;
      s.body
        ..x = (x + 0.5) * kBladeTile - 4
        ..y = (y + 0.5) * kBladeTile - 4;
      _run(s, 1);
      expect(identical(s.checkRoom, p), isTrue);
      s
        ..keys = 1
        ..visit('a');
      for (var i = 0; i < s.maxHearts; i++) {
        s
          ..safeSteps = 0
          ..hurt();
      }
      expect((s.falls, s.keys, s.hearts), (1, 1, s.maxHearts));
      expect(identical(s.room, p), isTrue);
      expect(s.blocked(_tx(s), _ty(s)), isFalse);
      expect('~_^'.contains(s.at(_tx(s), _ty(s))), isFalse);
    });

    test('losing to a boss leaves its door open', () {
      final s = _sim(4)..visit('Z', y: 120);
      _run(s, 30);
      expect(s.room.doors.whereType<Door>().every((d) => !d.isOpen), isTrue);
      final boss = s.room;
      for (var i = 0; i < s.maxHearts; i++) {
        s
          ..safeSteps = 0
          ..hurt();
      }
      expect(s.fight, isNull);
      expect(boss.doors.whereType<Door>().every((d) => d.isOpen), isTrue);
    });
  });

  group('tools', () {
    test('boomerang: hits switches, stuns, brings shards back', () {
      final s = _lab(Tool.boomerang);
      s.room.tiles[6][7] = 's';
      _press(s, _d);
      _run(s, 60);
      expect(s.room.lit, contains((7, 6)));
      expect(s.thrown, isNull, reason: 'comes back');
      s.room.tiles[6][7] = '.';
      s.beasts.add(Beast(0, BeastKind.spit, _box(s.body.cx + 40, s.body.cy), 3));
      _press(s, _d);
      _run(s, 20);
      expect(s.beasts.single.stun, greaterThan(0));
    });

    test('bombs break rocks and cracked walls', () {
      final s = _lab(Tool.bombs);
      s.room.tiles[6][5] = 'c';
      _press(s, _d);
      _run(s, 30, _pad(x: -1));
      _run(s, 60);
      expect(s.at(5, 6), '.');
      final wing = _game.spec.stages
          .map((st) => BladeSim(StageRun(st)))
          .firstWhere((w) => w.map.doors.any((d) => d.kind == DoorKind.cracked));
      final door = wing.map.doors.firstWhere((d) => d.kind == DoorKind.cracked);
      wing
        ..room = door.a
        ..tools.add(1)
        ..tool = Tool.bombs;
      final dir = door.a.doors.indexOf(door);
      final (gx, gy) = BladeRoom.gate(dir);
      final (dx, dy) = kDirs[dir];
      wing.bombs.add(Bomb((gx - dx + 0.5) * kBladeTile, (gy - dy + 0.5) * kBladeTile));
      _run(wing, 70);
      expect(door.isOpen, isTrue);
    });

    test('grapple crosses water and lands before the post', () {
      final s = _lab(Tool.grapple);
      for (var x = 5; x < 9; x++) {
        for (var y = 1; y < 12; y++) {
          s.room.tiles[y][x] = '~';
        }
      }
      s.room.tiles[6][10] = 'g';
      _press(s, _d);
      _run(s, 90);
      expect((_tx(s), _ty(s), s.hits), (9, 6, 0));
    });

    test('lantern lights torches, the rod reaches orbs through grates', () {
      final s = _lab(Tool.lantern);
      s.room.tiles[6][4] = 'h';
      _press(s, _d);
      expect(s.room.lit, contains((4, 6)));
      s
        ..tool = Tool.rod
        ..room.tiles[6][4] = 'x'
        ..room.tiles[6][8] = 'm';
      _press(s, _d);
      _run(s, 60);
      expect(s.room.lit, contains((8, 6)));
    });

    test('boots leap over two gaps from anywhere on the last tile', () {
      for (final x in [49.0, 52.0, 56.0]) {
        final s = _lab(Tool.boots);
        s.room.tiles[6][5] = '_';
        s.room.tiles[6][6] = '_';
        s.body.x = x - 4;
        _press(s, _d);
        _run(s, 40);
        expect(s.hits, 0, reason: 'from $x');
        expect(_tx(s), greaterThanOrEqualTo(7), reason: 'from $x');
      }
    });

    test('a found tool is saved with the win, a boss gives a heart', () {
      final s = _sim(4)..visit('Z');
      expect(s.maxHearts, 4);
      _run(s, 5);
      s
        ..fight!.hp = 1
        ..fight!.mode = BladeMode.open
        ..fight!.struck(_box(s.fight!.x, s.fight!.y), 1);
      _run(s, 130);
      expect(s.won, isTrue);
      expect(s.run.data['hearts'], [0]);
      expect(BladeSim(runOf(_game, 5, data: s.run.data)).maxHearts, 5);
    });
  });

  group('bosses', () {
    BladeSim arena(
      int world,
      BladeAttack attack, {
      double x = 90,
      double y = 118,
      bool second = false,
      bool master = false,
    }) {
      final s = _sim(world * 5 + 4, master)..visit('Z', x: x, y: y);
      _run(s, 1);
      s.fight!.only = attack;
      if (second) s.fight!.hp = s.fight!.plan.hp ~/ 2;
      return s;
    }

    test('six plans, at least three attacks, second phase at half health', () {
      expect(kBladePlans.length, 6);
      for (final (w, p) in kBladePlans.indexed) {
        expect({...p.first, ...p.second}.length, greaterThanOrEqualTo(3), reason: '$w');
        expect({...p.second}.difference({...p.first}), isNotEmpty, reason: '$w: something new in phase two');
        expect(p.weakTo.index, w, reason: 'the tool of its own keep');
        final b = BladeBoss(_sim(w * 5 + 4), w);
        expect(b.second, isFalse);
        b.hp = p.hp ~/ 2 + 1;
        expect(b.second, isFalse);
        b.hp = p.hp ~/ 2;
        expect(b.second, isTrue);
      }
    });

    test('every attack has a warning of at least half a second', () {
      for (var w = 0; w < 6; w++) {
        for (final second in [false, true]) {
          final b = BladeBoss(_sim(w * 5 + 4), w);
          if (second) b.hp = 1;
          expect(b.tellSteps, greaterThanOrEqualTo(30));
          final m = BladeBoss(_sim(w * 5 + 4, true), w);
          if (second) m.hp = 1;
          expect(m.tellSteps, inInclusiveRange(21, b.tellSteps - 5));
        }
      }
    });

    for (final (w, plan, master) in [
      for (var w = 0; w < 6; w++) ...[(w, kBladePlans[w], false), (w, masterPlan(w), true)],
    ]) {
      test('${master ? 'Master ' : ''}${BladeBoss.names[w]}: every attack can be dodged from three places', () {
        for (final (second, list) in [(false, plan.first), (true, plan.second)]) {
          for (final attack in list.toSet()) {
            for (final (x, y) in [(90.0, 118.0), (40.0, 80.0), (140.0, 100.0)]) {
              StageSim fresh() => arena(w, attack, x: x, y: y, second: second, master: master);
              final tactics = <Tactic>[
                (_) => StagePad.none,
                for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)])
                  for (var wait = 60; wait < 280; wait += 10)
                    for (final dash in [true, false])
                      (i) => i < wait
                          ? StagePad.none
                          : _pad(x: dx, y: dy, held: dash ? _c : 0, pressed: dash && i == wait ? _c : 0),
                // Two dashes, there and back or on, with the direction held.
                for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)])
                  for (final back in [1, -1])
                    for (var wait = 60; wait < 180; wait += 6)
                      for (final gap in [44, 54, 64])
                        (i) => i >= wait && i < wait + BladeSim.dashSteps
                            ? _pad(x: dx, y: dy, held: _c, pressed: i == wait ? _c : 0)
                            : i >= wait + gap && i < wait + gap + BladeSim.dashSteps
                            ? _pad(x: dx * back, y: dy * back, held: _c, pressed: i == wait + gap ? _c : 0)
                            : StagePad.none,
                // To and fro between two shelves.
                for (final first in [1, -1])
                  for (var wait = 150; wait < 210; wait += 6)
                    (i) {
                      final n = i - wait;
                      if (n < 0 || n % BladeBoss.shelfBeat > 20) return StagePad.none;
                      return _pad(y: (n ~/ BladeBoss.shelfBeat).isEven ? first : -first);
                    },
                // Circles around the room.
                for (final turn in [1, -1])
                  for (final pace in [20, 34])
                    for (var phase = 0; phase < 4; phase++)
                      (i) {
                        final (dx, dy) = kDirs[(turn * (i ~/ pace) + phase) % 4];
                        return _pad(x: dx, y: dy, held: i % 40 == 0 ? _c : 0, pressed: i % 40 == 0 ? _c : 0);
                      },
              ];
              final ok = canDodge(
                fresh,
                tactics,
                steps: 520,
                until: (s) => (s as BladeSim).fight!.weak && s.bolts.isEmpty,
              );
              expect(ok, isTrue, reason: '${attack.name} second=$second from $x,$y');
            }
          }
        }
      });
    }

    test('only an open boss can be hit, and its tool opens it early', () {
      for (final (w, plan) in kBladePlans.indexed) {
        final s = arena(w, plan.first.first);
        final b = s.fight!;
        final hp = b.hp;
        final on = _box(b.x, b.y);
        b
          ..mode = BladeMode.tell
          ..struck(on, 1);
        expect(b.hp, hp);
        final wrong = Tool.values.firstWhere((t) => t != plan.weakTo);
        b.tooled(wrong, on);
        expect(b.weak, isFalse);
        b.tooled(plan.weakTo, on);
        expect(b.weak, isTrue, reason: BladeBoss.names[w]);
        b
          ..flash = 0
          ..struck(on, 1);
        expect(b.hp, hp - 1);
      }
    });

    test('a fighter who only strikes open bosses beats all six in a row', () {
      final s = BladeSim(runOf(_game, 30))..visit('Z', y: 118);
      final seen = <String>{};
      var guard = 0;
      while (!s.won && guard++ < 60 * 60 * 8) {
        final b = s.fight;
        s.safeSteps = 99;
        if (b == null || !b.weak) {
          _run(s, 1);
          continue;
        }
        seen.add(b.bar.$1);
        final dx = b.x - s.body.cx;
        final dy = b.y - s.body.cy;
        final far = math.max(dx.abs(), dy.abs()) > 20;
        final swing = !far && s.swing == 0;
        _run(
          s,
          1,
          _pad(
            x: dx.abs() >= dy.abs() || (far && dx.abs() > 6) ? dx.sign.toInt() : 0,
            y: dy.abs() > dx.abs() || (far && dy.abs() > 6) ? dy.sign.toInt() : 0,
            pressed: swing ? _a : 0,
            held: swing ? _a : 0,
          ),
        );
      }
      expect(s.won, isTrue, reason: 'stopped at ${s.rush}');
      expect(seen.length, 6);
    });
  });
}
