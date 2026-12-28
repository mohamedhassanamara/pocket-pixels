import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_state.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/tile_world.dart';
import 'package:pocket_pixels/progress/models.dart';

class _Sim extends StageSim {
  _Sim(super.run);

  @override
  int get hearts => 3;
  @override
  int get maxHearts => 3;
  @override
  double get progress => 0;
  @override
  void step(StagePad pad) {}
}

const _mode = PostMode(id: 'dash', name: 'Dash', short: 'DASH', text: '', record: RecordKind.time);

void main() {
  group('tile collider', () {
    const map = [
      '........', //
      '........',
      '...==...',
      '#......#',
      '########',
    ];
    final c = TileCollider(
      10,
      solid: (x, y) => y >= map.length || x < 0 || x >= 8 || (y >= 0 && map[y][x] == '#'),
      oneWay: (x, y) => y >= 0 && y < map.length && x >= 0 && x < 8 && map[y][x] == '=',
    );

    test('lands on ground, stops at walls and rests there', () {
      final b = Body(20, 5, 8, 12);
      var landed = 0;
      for (var i = 0; i < 40 && landed == 0; i++) {
        landed = c.moveY(b, 4);
      }
      expect((landed, b.bottom), (1, 40));
      expect(c.grounded(b), isTrue);
      var hit = false;
      for (var i = 0; i < 20 && !hit; i++) {
        hit = c.moveX(b, -3);
      }
      expect((hit, b.x), (true, 10));
      expect(c.moveY(b, 1), 1, reason: 'still on the floor');
    });

    test('one-way floors hold from above only', () {
      final b = Body(33, 30, 8, 9);
      for (var i = 0; i < 12; i++) {
        expect(c.moveY(b, -3), 0);
      }
      var landed = 0;
      for (var i = 0; i < 20 && landed == 0; i++) {
        landed = c.moveY(b, 3);
      }
      expect(b.bottom, 20);
      expect(c.moveY(b, 3, dropThrough: true), 0);
    });
  });

  test('camera stays inside the world', () {
    final cam = StageCamera(180, 200)..snap(20, 20, 400, 200);
    expect((cam.x, cam.y), (0, 0));
    for (var i = 0; i < 300; i++) {
      cam.follow(390, 100, 400, 200, lookX: 40);
    }
    expect(cam.x, closeTo(220, 0.5));
  });

  group('pad', () {
    PadGeometry geometry(PadKind kind, {int size = 1, bool swap = false, int lift = 0}) =>
        PadGeometry(PadLayout(kind, const ['A', 'B', 'C', 'D']), Settings(padSize: size, padSwap: swap, padLift: lift));

    test('controls stay on screen, apart and big enough in every setting', () {
      for (final size in [0, 1, 2]) {
        for (final swap in [false, true]) {
          for (final lift in [0, 1, 2]) {
            final g = geometry(PadKind.cross, size: size, swap: swap, lift: lift);
            const screen = Rect.fromLTWH(0, 0, 180, 320);
            final pad = Rect.fromCircle(center: g.padCenter, radius: g.radius);
            expect(screen.intersect(pad), pad);
            expect(g.buttonSize, greaterThan(22));
            for (var i = 0; i < 4; i++) {
              final b = g.area(i);
              expect(screen.intersect(b), b, reason: 'button $i size $size');
              expect(g.buttonAt(g.button(i)), i);
              expect(b.overlaps(pad), isFalse, reason: 'button $i on the pad, size $size');
              for (var j = 0; j < i; j++) {
                final o = g.area(j);
                expect(b.deflate(0.5).overlaps(o.deflate(0.5)), isFalse, reason: '$i over $j, size $size');
              }
            }
          }
        }
      }
    });

    test('on real phones every control is thumb sized, on screen and mostly below the picture', () {
      // Screen in dp without the safe areas and the bar on top, and pixel ratio.
      for (final (name, w, h, dpr) in const [
        ('small iPhone', 375.0, 587.0, 2.0),
        ('iPhone', 402.0, 718.0, 3.0),
        ('big iPhone', 440.0, 800.0, 3.0),
        ('narrow Android', 360.0, 692.0, 3.0),
        ('tall Android', 412.0, 807.0, 2.625),
      ]) {
        final unit = PixelViewport.scaleFor(Size(w, h), kGameSize, dpr);
        final side = (w / unit - 180) / 2;
        final room = Rect.fromLTRB(-side, 0, 180 + side, h / unit);
        for (final kind in [PadKind.sides, PadKind.cross, PadKind.wheel]) {
          for (final swap in [false, true]) {
            final g = PadGeometry(
              PadLayout(kind, const ['A', 'B', 'C', 'D']),
              Settings(padSwap: swap),
              room: room,
              unit: unit,
            );
            expect(g.radius * 2 / 3 * unit, greaterThanOrEqualTo(43.9), reason: '$name arrows');
            expect(g.buttonSize * unit, greaterThanOrEqualTo(48), reason: '$name buttons');
            final pad = Rect.fromCircle(center: g.padCenter, radius: g.radius);
            expect(room.intersect(pad), pad, reason: name);
            for (var i = 0; i < 4; i++) {
              expect(room.intersect(g.area(i)), g.area(i), reason: '$name $i');
              expect(g.area(i).overlaps(pad), isFalse, reason: '$name $i');
              expect(g.area(i).top, greaterThan(250), reason: '$name $i leaves the picture free');
            }
          }
        }
      }
    });

    test('no gaps between or around the buttons', () {
      final g = geometry(PadKind.cross);
      final all = g.area(0).expandToInclude(g.area(3));
      for (var x = all.left + 1; x < 180; x += 3) {
        for (var y = all.top + 1; y < 320; y += 3) {
          expect(g.buttonAt(Offset(x, y)), isNotNull, reason: '$x $y');
        }
      }
    });

    test('holding the main button repeats it, where a game wants that', () {
      int presses({required bool repeat}) {
        final g = PadGeometry(PadLayout(PadKind.cross, const ['A'], repeat: repeat), Settings());
        final input = PadInput(g)..down(1, g.button(0));
        return [for (var i = 0; i < 60; i++) input.take()].where((p) => p.aDown).length;
      }

      expect(presses(repeat: false), 1);
      expect(presses(repeat: true), greaterThan(4));
    });

    test('directions, presses, taps and drags', () {
      final g = geometry(PadKind.cross);
      final input = PadInput(g)
        ..down(1, g.padCenter + const Offset(20, 0))
        ..down(2, g.button(0));
      var p = input.take();
      expect((p.x, p.y, p.a, p.aDown), (1, 0, true, true));
      p = input.take();
      expect((p.a, p.aDown), (true, false), reason: 'a press counts once');
      input
        ..move(1, g.padCenter + const Offset(-14, 14), Offset.zero)
        ..up(2, g.button(0));
      p = input.take();
      expect((p.x, p.y, p.a), (-1, 1, false));
      input
        ..up(1, g.padCenter)
        ..down(3, const Offset(90, 100))
        ..move(3, const Offset(92, 101), const Offset(2, 1));
      expect(input.take().drag, const Offset(2, 1));
      input.up(3, const Offset(92, 101));
      expect(input.take().taps, [const Offset(92, 101)]);
      expect(input.take().taps, isEmpty);
    });

    test('a quick tap between two steps is not lost', () {
      final g = geometry(PadKind.sides);
      final input = PadInput(g)
        ..down(1, g.button(1))
        ..up(1, g.button(1));
      expect(input.take().bDown, isTrue);
    });

    test('the wheel steers by degrees', () {
      final g = geometry(PadKind.wheel);
      final input = PadInput(g)..down(1, g.padCenter + Offset(g.radius / 2, 0));
      expect(input.take().x, inExclusiveRange(0.3, 0.8));
    });

    test('the pad comes to a thumb that lands beside it', () {
      final g = geometry(PadKind.cross);
      final from = g.padCenter - Offset(0, g.radius * 1.8);
      final input = PadInput(g)..down(1, from);
      var p = input.take();
      expect((p.x, p.y), (0, 0));
      input.move(1, from + const Offset(12, 0), const Offset(12, 0));
      p = input.take();
      expect((p.x, p.y), (1, 0));
      input.up(1, from + const Offset(12, 0));
      expect(input.center, g.padCenter);
    });

    test('turning back is quick after sliding far', () {
      final g = geometry(PadKind.sides);
      final input = PadInput(g)
        ..down(1, g.padCenter + const Offset(20, 0))
        ..move(1, g.padCenter + const Offset(70, 0), const Offset(50, 0));
      expect(input.take().x, 1);
      input.move(1, g.padCenter + const Offset(35, 0), const Offset(-35, 0));
      expect(input.take().x, -1);
    });

    test('a flick of the pad between two steps is not lost', () {
      final g = geometry(PadKind.sides);
      final input = PadInput(g)
        ..down(1, g.padCenter + const Offset(-20, 0))
        ..up(1, g.padCenter + const Offset(-20, 0));
      expect(input.take().x, -1);
      expect(input.take().x, 0);
    });

    test('a slanted thumb does not change lanes', () {
      const layout = PadLayout(PadKind.cross, ['A'], lanes: true);
      final g = PadGeometry(layout, Settings());
      final input = PadInput(g)..down(1, g.padCenter + const Offset(18, 14));
      var p = input.take();
      expect((p.x, p.y), (1, 0));
      input.move(1, g.padCenter + const Offset(4, 20), Offset.zero);
      p = input.take();
      expect((p.x, p.y), (0, 1));
    });

    test('a thumb rolling a little stays on its button', () {
      final g = geometry(PadKind.cross);
      final a = g.button(0);
      final b = g.button(1);
      final input = PadInput(g)..down(1, a);
      input
        ..take()
        ..move(1, Offset.lerp(a, b, 0.55)!, Offset.zero);
      expect(input.take().pressed, 0);
      input.move(1, b, Offset.zero);
      expect(input.take().bDown, isTrue);
    });

    test('touches below the picture reach the controls', () {
      final g = geometry(PadKind.sides);
      final input = PadInput(g)
        ..down(1, Offset(g.padCenter.dx - 15, 345))
        ..down(2, Offset(g.button(0).dx, 335));
      final p = input.take();
      expect((p.x, p.aDown), (-1, true));
    });

    test('dragging beside an exact button does not press it', () {
      const layout = PadLayout(PadKind.none, ['B'], exact: true);
      final g = PadGeometry(layout, Settings());
      expect(g.buttonAt(g.button(0)), 0);
      expect(g.buttonAt(g.button(0) - const Offset(20, 0)), isNull);
    });
  });

  group('campaign rules', () {
    const stage = StageSpec(index: 3, name: 'x', secrets: 3, targetSeconds: 60);
    _Sim run({int secrets = 0, int hits = 1, int seconds = 90, int found = 0, StageSpec s = stage}) =>
        _Sim(StageRun(s, found: found))
          ..secrets = secrets
          ..hits = hits
          ..frame = seconds * kStepsPerSecond
          ..won = true;

    test('star bits', () {
      expect(CampaignRules.goalsOf(run(), found: 0), Goal.clear);
      expect(CampaignRules.goalsOf(run(hits: 0), found: 0), Goal.clear | Goal.swift);
      expect(CampaignRules.goalsOf(run(seconds: 60), found: 0), Goal.clear | Goal.swift);
      expect(CampaignRules.goalsOf(run(secrets: 1), found: 6), Goal.clear | Goal.secrets);
      expect(CampaignRules.goalsOf(run()..won = false, found: 7), 0);
    });

    test('stars and secrets add up over runs', () {
      final c = CampaignState();
      expect(CampaignRules.record(c, run(secrets: 3)), Goal.clear);
      expect(CampaignRules.record(c, run(secrets: 4)), Goal.clear | Goal.secrets);
      expect(CampaignRules.record(c, run(hits: 0)), Goal.all);
      expect(CampaignRules.record(c, run()), Goal.all);
      expect(CampaignRules.secretsFound(c), 3);
      expect(CampaignRules.completion(c), closeTo(1 / 30, 1e-9));
    });

    test('unlocking and post-game records', () {
      final c = CampaignState()..goals[0] = 1;
      const second = StageSpec(index: 1, name: 'x', secrets: 0, targetSeconds: 1);
      const post = StageSpec(index: 30, name: 'x', secrets: 0, targetSeconds: 0, mode: _mode);
      expect(CampaignRules.isUnlocked(c, second), isTrue);
      expect(CampaignRules.isUnlocked(c, stage), isFalse);
      expect(CampaignRules.isUnlocked(c, post), isFalse);
      c.endingSeen = true;
      expect(CampaignRules.isUnlocked(c, post), isTrue);
      CampaignRules.record(c, run(s: post, seconds: 50));
      CampaignRules.record(c, run(s: post, seconds: 70));
      expect(c.records['dash'], 50000);
      expect(c.goals.length, 1, reason: 'the post-game earns no stage stars');
    });

    test('data is saved only when the stage is won', () {
      final c = CampaignState(data: {'xp': 1});
      final lost = run()..won = false;
      lost.run.data['xp'] = 9;
      CampaignRules.record(c, lost);
      expect(c.data['xp'], 1);
      final won = run();
      won.run.data['xp'] = 5;
      CampaignRules.record(c, won);
      expect(c.data['xp'], 5);
    });
  });

  test('tunes are repeatable, eight bars long and in range', () {
    for (final mood in Mood.values) {
      final a = tune('t', seed: 5, mood: mood, bpm: 130).notes();
      final b = tune('t', seed: 5, mood: mood, bpm: 130).notes();
      expect([for (final n in a) (n.freq, n.at)], [for (final n in b) (n.freq, n.at)]);
      expect(a.length, greaterThan(120));
      final end = a.map((n) => n.at + n.ms).reduce((x, y) => x > y ? x : y);
      expect(end, (64 * 30000 / 130).round());
      for (final n in a) {
        expect(n.freq, inInclusiveRange(30, 10000));
      }
    }
  });
}
