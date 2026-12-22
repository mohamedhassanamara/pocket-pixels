import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_levels.dart';
import 'package:pocket_pixels/games/game_contract.dart';

enum HitAxis { none, x, y }

enum PowerKind { wide, multi, slow }

/// A ball moving along a unit direction ([dx], [dy]).
class Ball {
  double x = 0;
  double y = 0;
  double dx = 0;
  double dy = -1;
  bool active = false;

  double get right => x + BB.ball;
  double get bottom => y + BB.ball;
}

class Brick {
  Brick(this.spec) : hp = spec.hp, left = BB.gridX + spec.col * BB.brickW, top = BB.gridY + spec.row * BB.brickH;

  final BrickSpec spec;
  final double left;
  final double top;
  int hp;

  /// Seconds left of the break animation.
  double breakAnim = 0;

  bool get alive => hp != 0;
  double get right => left + BB.brickW - 1;
  double get bottom => top + BB.brickH - 1;
}

class PowerUp {
  double x = 0;
  double y = 0;
  PowerKind kind = PowerKind.wide;
  bool active = false;

  static const double w = 10;
  static const double h = 7;
}

/// Pushes [b] out of the box [l,t,r,btm] along the shallowest axis and
/// reflects its direction on that axis.
HitAxis reflectOffBox(Ball b, double l, double t, double r, double btm) {
  if (b.right <= l || b.x >= r || b.bottom <= t || b.y >= btm) return HitAxis.none;
  final ox = math.min(b.right - l, r - b.x);
  final oy = math.min(b.bottom - t, btm - b.y);
  if (ox < oy) {
    if (b.x + BB.ball / 2 < (l + r) / 2) {
      b
        ..x -= ox
        ..dx = -b.dx.abs();
    } else {
      b
        ..x += ox
        ..dx = b.dx.abs();
    }
    return HitAxis.x;
  }
  if (b.y + BB.ball / 2 < (t + btm) / 2) {
    b
      ..y -= oy
      ..dy = -b.dy.abs();
  } else {
    b
      ..y += oy
      ..dy = b.dy.abs();
  }
  return HitAxis.y;
}

/// Direction after hitting the paddle: steeper in the middle, up to 60
/// degrees at the edges. [offset] is -1..1 across the paddle.
(double, double) paddleBounce(double offset) {
  final a = offset.clamp(-1.0, 1.0) * 1.05;
  return (math.sin(a), -math.cos(a));
}

/// The whole Brick Bounce simulation. Pure Dart; allocation-free in [step].
class BrickWorld {
  BrickWorld(BrickLayout layout, {required int seed, this.lives = 3, this.timeLimit = 270})
    : _rng = SeededRng(seed ^ 0x5bd1) {
    load(layout);
  }

  static const maxBalls = 8;
  static const maxPowers = 6;
  static const dropChance = 0.14;
  static const wideTime = 12.0;
  static const slowTime = 10.0;
  static const serveDelay = 1.6;

  /// Seconds without a brick hit before two more balls come to help.
  static const stallTime = 6.0;

  final SeededRng _rng;
  final List<Ball> balls = List.generate(maxBalls, (_) => Ball());
  final List<PowerUp> powers = List.generate(maxPowers, (_) => PowerUp());
  List<Brick> bricks = const [];
  late BrickLayout layout;

  int lives;
  final double timeLimit;
  int score = 0;
  int bricksBroken = 0;
  int breakableLeft = 0;
  int totalBreakable = 0;
  double paddleX = BB.width / 2;
  double wideTimer = 0;
  double slowTimer = 0;
  double elapsed = 0;
  double serveTimer = serveDelay;
  bool served = false;
  double _sinceHit = 0;
  bool gameOver = false;

  // Events of the last step, read by the renderer for sound and juice.
  int evHits = 0;
  int evBroken = 0;
  int evPaddle = 0;
  int evWall = 0;
  bool evLifeLost = false;
  PowerKind? evPower;

  bool get cleared => breakableLeft == 0;
  bool get timeUp => elapsed >= timeLimit;
  double get paddleW => wideTimer > 0 ? BB.wideW : BB.paddleW;
  int get activeBalls {
    var n = 0;
    for (var i = 0; i < balls.length; i++) {
      if (balls[i].active) n++;
    }
    return n;
  }

  /// Current ball speed in px/s, rising slowly over the level.
  double get speed => layout.ballSpeed * (1 + math.min(elapsed * 0.002, 0.3)) * (slowTimer > 0 ? 0.65 : 1);

  void load(BrickLayout l) {
    layout = l;
    bricks = [for (final s in l.bricks) Brick(s)];
    breakableLeft = l.breakableCount;
    totalBreakable = breakableLeft;
    elapsed = 0;
    _resetServe();
  }

  void _resetServe() {
    for (final b in balls) {
      b.active = false;
    }
    for (final p in powers) {
      p.active = false;
    }
    wideTimer = 0;
    slowTimer = 0;
    served = false;
    serveTimer = serveDelay;
    balls[0]
      ..active = true
      ..dx = 0.45
      ..dy = -0.89;
    _stickBall();
  }

  void _stickBall() {
    balls[0]
      ..x = (paddleX - BB.ball / 2).roundToDouble()
      ..y = BB.paddleY - BB.ball;
  }

  void movePaddle(double x) {
    final half = paddleW / 2;
    paddleX = x.clamp(BB.wallL + half, BB.wallR - half);
  }

  /// Launches the ball if it is still on the paddle.
  void serve() {
    if (served || gameOver) return;
    served = true;
  }

  void step(double dt) {
    evHits = 0;
    evBroken = 0;
    evPaddle = 0;
    evWall = 0;
    evLifeLost = false;
    evPower = null;
    if (gameOver || cleared) return;
    elapsed += dt;
    if (wideTimer > 0) {
      wideTimer -= dt;
      if (wideTimer <= 0) movePaddle(paddleX);
    }
    if (slowTimer > 0) slowTimer -= dt;
    for (var i = 0; i < bricks.length; i++) {
      final br = bricks[i];
      if (br.breakAnim > 0) br.breakAnim -= dt;
    }
    if (!served) {
      _sinceHit = 0;
      _stickBall();
      serveTimer -= dt;
      if (serveTimer <= 0) served = true;
    } else {
      final v = speed;
      for (var i = 0; i < balls.length; i++) {
        if (balls[i].active) _moveBall(balls[i], v * dt);
      }
      if (activeBalls == 0) {
        lives--;
        evLifeLost = true;
        if (lives <= 0) {
          gameOver = true;
        } else {
          _resetServe();
        }
      }
    }
    _sinceHit = evHits > 0 ? 0 : _sinceHit + dt;
    if (_sinceHit > stallTime && activeBalls > 0) {
      _sinceHit = 0;
      apply(PowerKind.multi);
    }
    _stepPowers(dt);
    if (timeUp && !cleared) gameOver = true;
  }

  void _moveBall(Ball b, double dist) {
    final n = math.max(1, (dist / 2).ceil());
    final s = dist / n;
    for (var i = 0; i < n && b.active; i++) {
      b
        ..x += b.dx * s
        ..y += b.dy * s;
      if (b.x < BB.wallL) {
        b
          ..x = BB.wallL
          ..dx = b.dx.abs();
        evWall++;
      } else if (b.right > BB.wallR) {
        b
          ..x = BB.wallR - BB.ball
          ..dx = -b.dx.abs();
        evWall++;
      }
      if (b.y < BB.top) {
        b
          ..y = BB.top
          ..dy = b.dy.abs();
        evWall++;
      }
      final pl = paddleX - paddleW / 2;
      if (b.dy > 0 && b.bottom >= BB.paddleY && b.y < BB.paddleY + BB.paddleH && b.right > pl && b.x < pl + paddleW) {
        // A little seeded jitter keeps the ball out of repeating loops.
        final jitter = (_rng.nextDouble() - 0.5) * 0.16;
        final (dx, dy) = paddleBounce((b.x + BB.ball / 2 - paddleX) / (paddleW / 2) + jitter);
        b
          ..dx = dx
          ..dy = dy
          ..y = BB.paddleY - BB.ball;
        evPaddle++;
      }
      for (var j = 0; j < bricks.length; j++) {
        final br = bricks[j];
        if (!br.alive) continue;
        if (reflectOffBox(b, br.left, br.top, br.right + 1, br.bottom + 1) != HitAxis.none) {
          _hit(br);
          break;
        }
      }
      if (b.y > BB.height) b.active = false;
    }
    // Avoid near-horizontal loops.
    if (b.dy.abs() < 0.3) {
      b
        ..dy = b.dy < 0 ? -0.3 : 0.3
        ..dx = (b.dx < 0 ? -1 : 1) * math.sqrt(1 - 0.09);
    }
  }

  void _hit(Brick br) {
    if (br.hp < 0) {
      evWall++;
      return;
    }
    evHits++;
    br.hp--;
    score += 10;
    if (br.hp == 0) {
      breakableLeft--;
      bricksBroken++;
      evBroken++;
      score += 10 * br.spec.hp;
      br.breakAnim = 0.16;
      if (_rng.chance(dropChance)) _spawnPower(br);
    }
  }

  void _spawnPower(Brick br) {
    for (final p in powers) {
      if (p.active) continue;
      p
        ..active = true
        ..x = br.left + 3
        ..y = br.top
        ..kind = PowerKind.values[_rng.nextInt(PowerKind.values.length)];
      return;
    }
  }

  void _stepPowers(double dt) {
    final pl = paddleX - paddleW / 2;
    for (var i = 0; i < powers.length; i++) {
      final p = powers[i];
      if (!p.active) continue;
      p.y += 48 * dt;
      if (p.y + PowerUp.h >= BB.paddleY &&
          p.y < BB.paddleY + BB.paddleH &&
          p.x + PowerUp.w > pl &&
          p.x < pl + paddleW) {
        p.active = false;
        apply(p.kind);
      } else if (p.y > BB.height) {
        p.active = false;
      }
    }
  }

  /// Applies a caught power-up.
  void apply(PowerKind kind) {
    evPower = kind;
    score += 25;
    switch (kind) {
      case PowerKind.wide:
        wideTimer = wideTime;
        movePaddle(paddleX);
      case PowerKind.slow:
        slowTimer = slowTime;
      case PowerKind.multi:
        Ball? src;
        for (final b in balls) {
          if (b.active) {
            src = b;
            break;
          }
        }
        if (src == null) return;
        var added = 0;
        for (final b in balls) {
          if (b.active || added == 2) continue;
          final a = math.atan2(src.dy, src.dx) + (added == 0 ? 0.5 : -0.5);
          b
            ..active = true
            ..x = src.x
            ..y = src.y
            ..dx = math.cos(a)
            ..dy = math.sin(a);
          added++;
        }
    }
  }

  /// Stars by lives left, minus one when slower than par (never below 1).
  static int stars(int livesLeft, double seconds, double par) {
    var s = livesLeft.clamp(1, 3);
    if (seconds > par && s > 1) s--;
    return s;
  }

  /// Par time in seconds for [layout].
  static double par(BrickLayout layout) => 30 + layout.totalHp * 1.3;

  static int endlessStars(int score) => starsHigherBetter(score, 4000, 2000);
}
