import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_game.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_levels.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_logic.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_sprites.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import '../helpers/game_harness.dart';

BrickLayout _level(int i) => BrickLevels.generate(LevelConfig.forLevel('brick_bounce', i));

/// Every breakable brick can be reached from below without crossing walls.
bool _allReachable(BrickLayout l) {
  final walls = <int>{};
  final breakable = <int>{};
  for (final b in l.bricks) {
    (b.breakable ? breakable : walls).add(b.row * BB.cols + b.col);
  }
  final seen = <int>{};
  final queue = <int>[for (var c = 0; c < BB.cols; c++) l.rows * BB.cols + c];
  while (queue.isNotEmpty) {
    final cell = queue.removeLast();
    if (!seen.add(cell)) continue;
    final r = cell ~/ BB.cols;
    final c = cell % BB.cols;
    for (final (dr, dc) in [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final nr = r + dr;
      final nc = c + dc;
      if (nr < 0 || nr > l.rows || nc < 0 || nc >= BB.cols) continue;
      final n = nr * BB.cols + nc;
      if (!walls.contains(n)) queue.add(n);
    }
  }
  return breakable.every(seen.contains);
}

void main() {
  test('templates are rectangular and use known chars', () {
    for (final t in brickTemplates) {
      expect(t.length, lessThan(BB.maxRows));
      for (final row in t) {
        expect(row.length, BB.cols);
        for (final ch in row.split('')) {
          expect(ch == '.' || BrickChars.hp(ch) != 0, isTrue, reason: 'bad char $ch');
        }
      }
    }
  });

  test('all 30 layouts are valid, non-empty, reachable and fit the playfield', () {
    var lastSpeed = 0.0;
    for (var i = 0; i < 30; i++) {
      final l = _level(i);
      expect(l.breakableCount, greaterThan(5), reason: 'level $i');
      expect(l.rows, lessThanOrEqualTo(BB.maxRows));
      for (final b in l.bricks) {
        expect(b.col, inInclusiveRange(0, BB.cols - 1));
        final world = Brick(b);
        expect(world.left, greaterThanOrEqualTo(BB.wallL));
        expect(world.right, lessThanOrEqualTo(BB.wallR));
        expect(world.top, greaterThanOrEqualTo(BB.top));
        expect(world.bottom, lessThan(BB.paddleY - 120));
      }
      expect(_allReachable(l), isTrue, reason: 'level $i has sealed bricks');
      expect(l.ballSpeed, greaterThan(lastSpeed));
      lastSpeed = l.ballSpeed;
    }
    expect(_level(29).totalHp, greaterThan(_level(0).totalHp));
  });

  test('generation is deterministic and endless stages are valid', () {
    final a = _level(12);
    final b = _level(12);
    expect(a.bricks.map((e) => '${e.col},${e.row},${e.kind}'), b.bricks.map((e) => '${e.col},${e.row},${e.kind}'));
    for (var s = 0; s < 20; s++) {
      final l = BrickLevels.generate(BrickLevels.endlessStage(42, s));
      expect(l.breakableCount, greaterThan(5));
      expect(_allReachable(l), isTrue);
    }
  });

  test('sprites are well formed', () {
    for (final s in BrickSprites.all) {
      expect(s.every((r) => r.length == s.first.length), isTrue);
    }
    expect(const BrickBounceGame().iconSprite.length, 16);
  });

  group('reflectOffBox', () {
    test('misses return none and leave the ball alone', () {
      final b = Ball()
        ..x = 0
        ..y = 0
        ..dx = 0.6
        ..dy = 0.8;
      expect(reflectOffBox(b, 10, 10, 20, 20), HitAxis.none);
      expect(b.dx, 0.6);
    });

    test('hitting the bottom face reflects vertically', () {
      final b = Ball()
        ..x = 12
        ..y = 18
        ..dx = 0.6
        ..dy = -0.8;
      expect(reflectOffBox(b, 10, 10, 26, 19), HitAxis.y);
      expect(b.dy, 0.8);
      expect(b.dx, 0.6);
      expect(b.y, 19);
    });

    test('hitting the left face reflects horizontally', () {
      final b = Ball()
        ..x = 7
        ..y = 12
        ..dx = 0.8
        ..dy = 0.6;
      expect(reflectOffBox(b, 10, 10, 26, 30), HitAxis.x);
      expect(b.dx, -0.8);
      expect(b.x, 6);
    });

    test('paddle bounce angles by hit offset', () {
      final (cx, cy) = paddleBounce(0);
      expect(cx, closeTo(0, 1e-9));
      expect(cy, -1);
      final (rx, ry) = paddleBounce(1);
      expect(rx, greaterThan(0.8));
      expect(ry, lessThan(0));
      final (lx, _) = paddleBounce(-5);
      expect(lx, closeTo(-rx, 1e-9));
    });
  });

  group('world', () {
    BrickWorld world() => BrickWorld(_level(0), seed: 1);

    for (var level = 0; level < 30; level++) {
      test('auto-pilot clears level ${level + 1}', () {
        final w = BrickWorld(_level(level), seed: level)..serve();
        var guard = 0;
        // Aim: place the paddle so the bounce heads for a remaining brick.
        while (!w.cleared && !w.gameOver && guard++ < 60 * 300) {
          final ball = w.balls.firstWhere((b) => b.active, orElse: () => w.balls[0]);
          final target = w.bricks.where((b) => b.alive && b.spec.breakable).toList()[guard ~/ 400 % w.breakableLeft];
          final bx = ball.x + 2;
          final dx = target.left + 7 - bx;
          final dy = BB.paddleY - target.top;
          final offset = (math.atan2(dx, dy) / 1.05).clamp(-0.9, 0.9);
          w
            ..movePaddle(bx - offset * w.paddleW / 2)
            ..step(1 / 60);
        }
        expect(w.cleared, isTrue, reason: 'left ${w.breakableLeft} lives ${w.lives} t ${w.elapsed}');
        expect(w.bricksBroken, w.totalBreakable);
        expect(w.elapsed, lessThan(240));
      });
    }

    test('losing every ball costs a life and ends at zero', () {
      final w = world()..serve();
      var lost = 0;
      var guard = 0;
      while (!w.gameOver && guard++ < 60 * 300) {
        w
          ..movePaddle(BB.wallL) // keep the paddle out of the way
          ..step(1 / 60);
        if (w.evLifeLost) lost++;
        w.serve();
      }
      expect(w.gameOver, isTrue);
      expect(lost, 3);
      expect(w.lives, 0);
    });

    test('power-ups: wide, slow, multi', () {
      final w = world();
      final speed = w.speed;
      w.apply(PowerKind.wide);
      expect(w.paddleW, BB.wideW);
      w.apply(PowerKind.slow);
      expect(w.speed, lessThan(speed));
      w.apply(PowerKind.multi);
      expect(w.activeBalls, 3);
      w.serve();
      for (var i = 0; i < 60 * 13; i++) {
        w.step(1 / 60);
      }
      expect(w.paddleW, BB.paddleW);
    });

    test('unbreakable bricks do not count towards clearing', () {
      final w = BrickWorld(
        const BrickLayout(
          rows: 1,
          ballSpeed: 100,
          bricks: [
            BrickSpec(col: 0, row: 0, kind: '#', hp: -1),
            BrickSpec(col: 1, row: 0, kind: 'r', hp: 1),
          ],
        ),
        seed: 3,
      );
      expect(w.totalBreakable, 1);
    });

    test('stars by lives and par time', () {
      expect(BrickWorld.stars(3, 10, 60), 3);
      expect(BrickWorld.stars(3, 90, 60), 2);
      expect(BrickWorld.stars(2, 10, 60), 2);
      expect(BrickWorld.stars(1, 90, 60), 1);
      expect(BrickWorld.endlessStars(10), 1);
      expect(BrickWorld.endlessStars(5000), 3);
    });
  });

  for (final level in [0, LevelConfig.endlessIndex]) {
    testWidgets('level ${level + 1} runs and reacts to drags', (tester) async {
      await pumpGame(tester, const BrickBounceGame(), level: level);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final center = tester.getCenter(find.byType(PixelViewport));
      await tester.dragFrom(center, const Offset(40, 0));
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
