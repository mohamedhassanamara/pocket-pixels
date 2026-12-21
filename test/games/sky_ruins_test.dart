import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_body.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_controls.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_game.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_level.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_sprites.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_templates.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_view.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_world.dart';

import '../helpers/game_harness.dart';

LevelConfig _config(int i) => LevelConfig.forLevel('sky_ruins', i);
SkyLevel _level(int i) => SkyRuinsGenerator.generate(_config(i));

RuinTemplate _piece(String id) => ruinTemplates.firstWhere((t) => t.id == id);
SkyWorld _worldOf(String id) => SkyWorld(SkyRuinsGenerator.build([(_piece(id), false)]), HeroContext.starter().stats);

LevelConfig _story(int pct) => LevelConfig(
  levelIndex: 0,
  seed: 9,
  difficulty: 0.2,
  mission: StoryMission(objective: 'Find the gems.', params: {'gemsPct': pct}),
);

void main() {
  test('templates are rectangular, end in plain ground and use known chars', () {
    expect(ruinTemplates.map((t) => t.id).toSet().length, ruinTemplates.length);
    for (final t in ruinTemplates) {
      expect(t.rows.every((r) => r.length == t.width && RegExp(r'^[#\-^*e.]+$').hasMatch(r)), isTrue, reason: t.id);
      expect(t.rows.length, lessThanOrEqualTo(17), reason: t.id);
      final surface = t.rows[t.rows.length - 2];
      final walk = t.rows[t.rows.length - 3];
      for (final c in [0, 1, t.width - 2, t.width - 1]) {
        expect(surface[c], '#', reason: '${t.id} column $c');
        expect(walk[c], '.', reason: '${t.id} column $c');
      }
      expect(t.rows.any((r) => r.contains('*')), isTrue, reason: '${t.id} has no gem');
    }
  });

  test('30 levels: deterministic, gems in the air, patrols on floors, growing', () {
    for (var i = 0; i < 30; i++) {
      final a = _level(i);
      final b = _level(i);
      expect(a.templateIds, b.templateIds);
      expect([for (final g in a.gems) (g.col, g.row)], [for (final g in b.gems) (g.col, g.row)]);
      expect(a.gems.length, greaterThan(15));
      expect(a.gemsNeeded, 0);
      for (final g in a.gems) {
        expect(a.grid.at(g.col, g.row), Tile.air);
      }
      for (final f in a.foes) {
        expect(f.maxCol - f.minCol, greaterThanOrEqualTo(2), reason: 'level ${i + 1}');
        for (var c = f.minCol; c <= f.maxCol; c++) {
          expect(a.grid.floor(c, f.row + 1), isTrue);
        }
      }
      for (var k = 1; k < a.templateIds.length; k++) {
        expect(a.templateIds[k], isNot(a.templateIds[k - 1]));
      }
    }
    expect(_level(0).foes, isEmpty);
    expect(_level(29).grid.cols, greaterThan(_level(0).grid.cols * 1.4));
    expect(_level(29).foeSpeed, greaterThan(_level(0).foeSpeed));
  });

  test('sprites are well formed', () {
    for (final s in [...SkySprites.all, const SkyRuinsGame().iconSprite]) {
      expect(s.every((r) => r.length == s.first.length && RegExp(r'^[0-9a-f.]+$').hasMatch(r)), isTrue, reason: '$s');
    }
    expect(const SkyRuinsGame().iconSprite.length, 16);
    expect(const SkyRuinsGame().iconSprite.first.length, 16);
  });

  group('body', () {
    test('short presses jump lower than long ones', () {
      double height({required bool hold}) {
        final g = SkyGrid(8);
        for (var c = 0; c < 8; c++) {
          g.set(c, 15, Tile.stone);
        }
        final b = SkyBody()..place(3, 14);
        final from = b.y;
        var best = b.y;
        b.pressJump();
        for (var i = 0; i < 100; i++) {
          b.step(g, SkyPhysics.dt, 0, jumpHeld: hold || i < 4);
          if (b.y < best) best = b.y;
        }
        return from - best;
      }

      expect(height(hold: true), inInclusiveRange(30, 36));
      expect(height(hold: false), lessThan(20));
    });

    test('sliding down a wall is slow and the kick goes away from it', () {
      final g = SkyGrid(10);
      for (var r = 0; r < 20; r++) {
        g.set(5, r, Tile.stone);
      }
      final b = SkyBody()
        ..place(4, 3)
        ..grounded = false;
      for (var i = 0; i < 60; i++) {
        b.step(g, SkyPhysics.dt, 1, jumpHeld: false);
      }
      expect(b.wall, 1);
      expect(b.vy, SkyPhysics.slideSpeed);
      b
        ..pressJump()
        ..step(g, SkyPhysics.dt, 1, jumpHeld: true);
      expect(b.vx, lessThan(0));
      expect(b.vy, lessThan(-150));
      // The double jump is back after a kick.
      for (var i = 0; i < 30; i++) {
        b.step(g, SkyPhysics.dt, 0, jumpHeld: true);
      }
      b
        ..pressJump()
        ..step(g, SkyPhysics.dt, 0, jumpHeld: true);
      expect(b.evDouble, isTrue);
    });

    test('ledges let the hero up but not down', () {
      final g = SkyGrid(8)
        ..set(3, 15, Tile.stone)
        ..set(3, 13, Tile.ledge);
      final b = SkyBody()
        ..place(3, 14)
        ..pressJump();
      for (var i = 0; i < 120; i++) {
        b.step(g, SkyPhysics.dt, 0, jumpHeld: true);
      }
      expect(b.grounded, isTrue);
      expect(b.row, 12);
    });
  });

  group('world', () {
    test('spikes cost a heart, then leave the hero alone for a moment', () {
      final w = _worldOf('thorns');
      final spike = [
        for (var c = 0; c < w.level.grid.cols; c++)
          if (w.level.grid.at(c, 14) == Tile.spike) c,
      ].first;
      w.body.place(spike, 14);
      w.tick();
      expect(w.hearts, w.maxHearts - 1);
      w.tick();
      expect(w.hearts, w.maxHearts - 1);
      expect(w.safe, greaterThan(1));
    });

    test('a fall costs a heart and comes back to the side it left', () {
      final w = _worldOf('steps');
      final edge = w.level.segmentStarts[1];
      w.body.place(edge + 3, 14);
      w.tick();
      w.body
        ..x = (edge + 7) * Tile.size
        ..y = 250
        ..grounded = false;
      while (!w.evHurt) {
        w.tick();
      }
      expect(w.hearts, w.maxHearts - 1);
      expect(w.body.col, edge + 1);
      w.hearts = 1;
      w.body.y = 260;
      w
        ..tick()
        ..tick();
      expect(w.mode, SkyMode.lost);
      expect(w.stars, 0);
    });

    test('landing on a grumblestone poofs it, walking into it hurts', () {
      final w = _worldOf('porch');
      final f = w.foes.single;
      w.body
        ..x = f.x
        ..y = f.y - 30
        ..grounded = false;
      while (!w.evStomp && w.elapsed < 2) {
        w.body.x = f.x;
        w.tick();
      }
      expect(f.alive, isFalse);
      expect(w.hearts, w.maxHearts);
      expect(w.body.vy, lessThan(0));

      final w2 = _worldOf('porch');
      w2.body
        ..place(w2.foes.single.spot.col, 14)
        ..x = w2.foes.single.x + 4;
      w2.tick();
      expect(w2.hearts, w2.maxHearts - 1);
    });

    test('the door stays shut until enough gems are found', () {
      final l = SkyRuinsGenerator.build([(_piece('stroll'), false)], gemsPct: 50);
      expect(l.gemsNeeded, 2);
      final w = SkyWorld(l, HeroContext.starter().stats);
      w.body.place(l.exitCol, 14);
      w.tick();
      expect(w.mode, SkyMode.playing);
      expect(w.lockedHint, greaterThan(0));
      w.body.place(l.gems.first.col, l.gems.first.row);
      w.tick();
      w.gems = 2;
      w.body.place(l.exitCol, 14);
      w.tick();
      expect(w.mode, SkyMode.won);
    });

    test('time runs out as a normal loss', () {
      final w = _worldOf('stroll');
      while (w.mode == SkyMode.playing) {
        w.tick();
      }
      expect(w.mode, SkyMode.lost);
      expect(w.elapsed, closeTo(SkyWorld.timeLimit, 0.1));
    });

    test('stars by gems, hearts by stats', () {
      final w = _worldOf('chimney')..mode = SkyMode.won;
      expect(w.level.gems.length, 4);
      for (final (gems, stars) in [(0, 1), (2, 1), (3, 2), (4, 3)]) {
        w.gems = gems;
        expect(w.stars, stars);
      }
      expect(SkyWorld.heartsFor(HeroContext.starter().stats), 3);
      expect(SkyWorld.heartsFor(const HeroStats(hp: 40)), 5);
    });
  });

  test('buttons are big enough and track several fingers', () {
    for (final r in [SkyControls.left, SkyControls.right, SkyControls.jump]) {
      expect(r.width, greaterThanOrEqualTo(22));
      expect(r.height, greaterThanOrEqualTo(22));
    }
    final c = SkyControls();
    expect(c.down(1, SkyControls.right.center), isFalse);
    expect(c.down(2, SkyControls.jump.center), isTrue);
    expect((c.dir, c.holds(SkyControls.jumpButton)), (1, true));
    c.move(1, SkyControls.left.center);
    expect(c.dir, -1);
    c.up(2);
    expect((c.dir, c.holds(SkyControls.jumpButton)), (-1, false));
    c.up(1);
    expect(c.dir, 0);
  });

  testWidgets('two thumbs run and jump at the same time', (tester) async {
    await pumpGame(tester, const SkyRuinsGame());
    await tester.pump(const Duration(milliseconds: 16));
    final view = tester.state<SkyRuinsViewState>(find.byType(SkyRuinsView));
    final box = tester.renderObject<RenderBox>(find.byType(SkyRuinsView));
    final startX = view.world.body.x;
    final run = await tester.startGesture(box.localToGlobal(SkyControls.right.center), pointer: 1);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final jump = await tester.startGesture(box.localToGlobal(SkyControls.jump.center), pointer: 2);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(view.world.body.x, greaterThan(startX + 15));
    expect(view.world.body.vx, greaterThan(50));
    expect(view.world.body.vy, lessThan(0));
    await jump.up();
    await run.up();
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(view.world.body.vx, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('story mission locks the exit until gemsPct is met, then wins', (tester) async {
    await pumpGame(tester, const SkyRuinsGame(), storyConfig: _story(50));
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final view = tester.state<SkyRuinsViewState>(find.byType(SkyRuinsView));
    final w = view.world;
    final total = w.level.gems.length;
    expect(w.level.gemsNeeded, (total / 2).ceil());
    w.body.place(w.level.exitCol, 14);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(w.mode, SkyMode.playing);
    expect(find.textContaining('MORE GEMS'), findsOneWidget);
    for (final g in w.level.gems.take(w.level.gemsNeeded)) {
      w.body.place(g.col, g.row);
      await tester.pump(const Duration(milliseconds: 16));
    }
    w.body.place(w.level.exitCol, 14);
    for (var i = 0; i < 90 && view.lastResult == null; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final r = view.lastResult!;
    expect(r.completed, isTrue);
    expect(r.stats['gems'], greaterThanOrEqualTo(w.level.gemsNeeded));
    expect(tester.takeException(), isNull);
  });

  testWidgets('running out of hearts gives a normal failed result', (tester) async {
    await pumpGame(tester, const SkyRuinsGame(), storyConfig: _story(100), reduceMotion: true);
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final view = tester.state<SkyRuinsViewState>(find.byType(SkyRuinsView));
    view.world
      ..hearts = 1
      ..body.y = 300;
    for (var i = 0; i < 90 && view.lastResult == null; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(view.lastResult!.completed, isFalse);
    expect(view.lastResult!.stars, 0);
    expect(tester.takeException(), isNull);
  });
}
