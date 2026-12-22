import 'dart:math' as math;

import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

/// What the runner does this step.
class RunnerInput {
  const RunnerInput({this.jump = false, this.hold = false, this.slide = false, this.low = false});

  static const none = RunnerInput();

  /// Jump button went down; on rails: one rail up.
  final bool jump;

  /// Jump button is held.
  final bool hold;

  /// Slide button went down; on rails: one rail down.
  final bool slide;

  /// Slide button is held.
  final bool low;
}

/// What happened to the runner in one step.
class RunnerTouch {
  bool jumped = false;
  bool landed = false;
  bool slid = false;
  bool hooked = false;
  bool stomped = false;

  /// Hit something, and where a stomped creature was.
  bool hurt = false;
  bool fell = false;
  (int, int)? creature;
}

/// Movement of the runner. The way along the tunnel only depends on time, so
/// everything here is about the height. Plain data, easy to copy: the test
/// searches all ways through a stage.
class RunnerHero {
  RunnerHero(this.map);

  final RunnerMap map;
  double x = 30;

  /// Height of the feet.
  double y = kFloorY;
  double vy = 0;
  bool grounded = true;
  bool rising = false;
  int slide = 0;
  int buffer = 0;
  int coyote = 0;

  /// Ring in use as column and row, and the length of the rope.
  (int, int)? ring;
  double rope = 0;
  int rail = 2;
  bool onRail = false;

  static const double wide = 5;
  static const double tall = 19;
  static const double lowTall = 9;
  static const double jumpSpeed = 238;
  static const int slideSteps = 30;

  double get height => slide > 0 ? lowTall : tall;

  void copyFrom(RunnerHero o) {
    x = o.x;
    y = o.y;
    vy = o.vy;
    grounded = o.grounded;
    rising = o.rising;
    slide = o.slide;
    buffer = o.buffer;
    coyote = o.coyote;
    ring = o.ring;
    rope = o.rope;
    rail = o.rail;
    onRail = o.onRail;
  }

  /// Two states with the same key behave (almost) the same.
  int get key {
    var k = (y * 2).round() + 200;
    k = k * 80 + (vy / 8).round() + 40;
    k = k * 16 + (slide > 0 ? 1 + slide ~/ 4 : 0);
    k = k * 8 + (grounded ? 1 : 0) + (rising ? 2 : 0) + (ring != null ? 4 : 0);
    return k * 12 + rail * 3 + (coyote > 0 ? 1 : 0) + (buffer > 0 ? 1 : 0);
  }

  RunnerTouch step(double speed, RunnerInput i) {
    final t = RunnerTouch();
    x += speed * kStep;
    final tx = (x / kMine).floor();
    if (map.isRail(tx)) {
      _ride(i, t, tx);
      return t;
    }
    if (onRail) {
      // Hops off at the end of the rails.
      onRail = false;
      grounded = false;
      vy = -90;
    }
    if (ring != null) {
      _swing(i, t);
    } else {
      _run(i, t);
    }
    _creatures(t, tx);
    return t;
  }

  void _ride(RunnerInput i, RunnerTouch t, int tx) {
    if (!onRail) {
      onRail = true;
      rail = 2;
      ring = null;
      slide = 0;
      buffer = 0;
    }
    if (i.jump && rail > 0) {
      rail--;
      t.jumped = true;
    }
    if (i.slide && rail < 2) {
      rail++;
      t.slid = true;
    }
    y += (kRailY[rail] - y).clamp(-4.6, 4.6);
    vy = 0;
    grounded = true;
    for (var r = 0; r < 3; r++) {
      if (map.at(tx, r) == 'x' && (y - kRailY[r]).abs() < 14) t.hurt = true;
    }
  }

  void _run(RunnerInput i, RunnerTouch t) {
    if (i.jump) buffer = 8;
    if (buffer > 0) buffer--;
    if (coyote > 0) coyote--;
    if (slide > 0 && grounded && (slide > 1 || !i.low)) slide--;
    if (i.slide) {
      if (grounded) {
        slide = slideSteps;
        t.slid = true;
      } else {
        // Straight down, then on into the slide.
        vy = 260;
        rising = false;
        slide = slideSteps;
      }
    }
    if (buffer > 0 && (grounded || coyote > 0)) {
      buffer = 0;
      coyote = 0;
      grounded = false;
      rising = true;
      slide = 0;
      vy = -jumpSpeed;
      t.jumped = true;
    }
    if (rising && (!i.hold || vy >= 0)) {
      if (vy < -90) vy = -90;
      rising = false;
    }
    if (!grounded) {
      _catchRing(i, t);
      if (ring != null) return;
      vy = math.min(300, vy + (vy < 0 ? 640 : 800) * kStep);
      y += vy * kStep;
    }
    // The ground under the feet, a little wider than the feet.
    final cols = [((x - wide + 1) / kMine).floor(), ((x + wide - 1) / kMine).floor()];
    var top = double.infinity;
    for (final c in cols) {
      for (var r = 0; r < kMineRows; r++) {
        final edge = r * kMine;
        if (!map.solid(c, r) || map.solid(c, r - 1)) continue;
        // Steps of one tile are climbed without a jump.
        if (edge >= y - (grounded ? kMine + 1 : 7)) top = math.min(top, edge);
      }
    }
    if (grounded) {
      if (top <= y + 5) {
        y = top;
      } else {
        grounded = false;
        coyote = 6;
        vy = 0;
      }
    } else if (vy >= 0 && top <= y) {
      y = top;
      vy = 0;
      grounded = true;
      t.landed = true;
    }
    // Walls, beams and spikes.
    final front = ((x + wide - 1) / kMine).floor();
    for (var r = ((y - height) / kMine).floor(); r <= ((y - 3) / kMine).floor(); r++) {
      for (final c in {...cols, front}) {
        final g = map.at(c, r);
        if (g == '#') {
          if (vy < 0 && (r + 1) * kMine - (y - height) < 8 && !map.solid(c, r + 1)) {
            // Bumps the head.
            vy = 0;
            rising = false;
          } else {
            t.hurt = true;
          }
        } else if (g == 'v') {
          t.hurt = true;
        } else if (g == '^' && y > (r + 1) * kMine - 8) {
          t.hurt = true;
        }
      }
    }
    if (y > (kMineRows + 1) * kMine) t.fell = true;
  }

  void _catchRing(RunnerInput i, RunnerTouch t) {
    if (!(buffer > 0 && vy > -170) && !(i.hold && vy > -40)) return;
    final tx = (x / kMine).floor();
    for (var c = tx; c <= tx + 4; c++) {
      for (var r = 0; r < kFloor; r++) {
        if (map.at(c, r) != 'g') continue;
        final dx = x - (c + 0.5) * kMine;
        final dy = y - tall - (r + 0.5) * kMine;
        if (dx > -3 || dx < -46 || dy < 4 || dy > 62) continue;
        ring = (c, r);
        rope = math.sqrt(dx * dx + dy * dy);
        buffer = 0;
        slide = 0;
        rising = false;
        t.hooked = true;
        return;
      }
    }
  }

  void _swing(RunnerInput i, RunnerTouch t) {
    final (c, r) = ring!;
    final dx = x - (c + 0.5) * kMine;
    if (dx > rope * 0.8 || (i.jump && dx > 0)) {
      ring = null;
      vy = -205;
      rising = false;
      grounded = false;
      return;
    }
    final to = (r + 0.5) * kMine + math.sqrt(math.max(0, rope * rope - dx * dx)) + tall;
    vy = (to - y) / kStep;
    y = to;
  }

  void _creatures(RunnerTouch t, int tx) {
    for (var c = tx - 1; c <= tx + 13; c++) {
      if (c < 0 || c >= map.length || !map.alive[c]) continue;
      for (var r = 0; r < kFloor; r++) {
        final g = map.columns[c][r];
        if (!kCreatures.containsKey(g)) continue;
        final (cx, feet) = RunnerMap.creature(g, c, r, x);
        if ((cx - x).abs() > wide + 4) continue;
        final high = g == 'b' || g == 'B' ? 8.0 : 10.0;
        if (y - height >= feet || y <= feet - high) continue;
        if (g != 'o' && g != 'O' && vy > 20 && y < feet - high + 8) {
          vy = -210;
          rising = true;
          t
            ..stomped = true
            ..creature = (c, r);
        } else {
          t.hurt = true;
        }
      }
    }
  }
}
