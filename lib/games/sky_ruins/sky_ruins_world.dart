import 'dart:math' as math;

import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_body.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_level.dart';

/// A grumblestone walking back and forth.
class Grumble {
  Grumble(this.spot, double speed)
    : x = spot.col * Tile.size + (Tile.size - w) / 2,
      y = (spot.row + 1) * Tile.size - h,
      vx = speed;

  static const w = 10.0;
  static const h = 9.0;

  final FoeSpot spot;
  double x;
  double y;
  double vx;
  bool alive = true;

  /// Seconds left of the poof.
  double poof = 0;

  void step(double dt) {
    if (!alive) {
      if (poof > 0) poof -= dt;
      return;
    }
    x += vx * dt;
    final lo = spot.minCol * Tile.size + 1;
    final hi = (spot.maxCol + 1) * Tile.size - w - 1;
    if (x <= lo) {
      x = lo;
      vx = vx.abs();
    } else if (x >= hi) {
      x = hi;
      vx = -vx.abs();
    }
  }
}

enum SkyMode { playing, won, lost }

/// One run through the ruins. Pure Dart; allocation-free in [step].
class SkyWorld {
  SkyWorld(this.level, this.stats)
    : maxHearts = heartsFor(stats),
      hearts = heartsFor(stats),
      gemTaken = List.filled(level.gems.length, false),
      foes = [for (final f in level.foes) Grumble(f, level.foeSpeed)] {
    body
      ..runSpeed = SkyPhysics.run + math.min(8, math.max(0, stats.spd - 3)) * 0.5
      ..place(SkyLevel.startCol, SkyGrid.groundRow - 1);
  }

  static const timeLimit = 270.0;

  final SkyLevel level;
  final HeroStats stats;
  final SkyBody body = SkyBody();
  final List<bool> gemTaken;
  final List<Grumble> foes;
  final int maxHearts;
  int hearts;

  SkyMode mode = SkyMode.playing;
  double elapsed = 0;
  double _left = 0;
  double safe = 0;
  int gems = 0;
  int stomps = 0;

  /// Column to come back to after a fall.
  int respawnCol = SkyLevel.startCol;

  /// Seconds left of the "door is locked" hint.
  double lockedHint = 0;

  // Input, set by the view.
  int dir = 0;
  bool jumpHeld = false;

  // Events since the last clearEvents().
  bool evJump = false;
  bool evDouble = false;
  bool evHurt = false;
  bool evStomp = false;
  int evGems = 0;

  static int heartsFor(HeroStats s) =>
      3 +
      (s.hp >= 32
          ? 2
          : s.hp >= 20
          ? 1
          : 0);

  /// Seconds of safety after a bump.
  double get safeTime => 1.3 + math.min(stats.def, 12) * 0.03;

  /// How deep the hero may be into a foe and still count as landing on it.
  double get stompDepth => 5 + math.min(stats.atk, 10) * 0.2;

  bool get exitOpen => gems >= level.gemsNeeded;
  double get gemRatio => level.gems.isEmpty ? 1 : gems / level.gems.length;
  double get progress => (body.centerX / (level.exitCol * Tile.size)).clamp(0.0, 1.0);

  void clearEvents() {
    evJump = evDouble = evHurt = evStomp = false;
    evGems = 0;
  }

  void pressJump() {
    if (mode == SkyMode.playing) body.pressJump();
  }

  /// Advances by whole fixed steps, so play is the same at any frame rate.
  void step(double dt) {
    _left += dt;
    while (_left >= SkyPhysics.dt - 1e-9) {
      _left -= SkyPhysics.dt;
      tick();
    }
  }

  void tick() {
    const dt = SkyPhysics.dt;
    for (var i = 0; i < foes.length; i++) {
      foes[i].step(dt);
    }
    if (mode != SkyMode.playing) return;
    elapsed += dt;
    if (safe > 0) safe -= dt;
    if (lockedHint > 0) lockedHint -= dt;
    body.step(level.grid, dt, dir, jumpHeld: jumpHeld);
    if (body.evJump) evJump = true;
    if (body.evDouble) evDouble = true;
    if (body.grounded) _rememberPlace();
    _takeGems();
    _touchFoes();
    if (safe <= 0 && _onSpikes()) {
      body.bounce(150);
      _hurt();
    }
    if (body.y > SkyGrid.rows * Tile.size + 8) {
      _hurt(always: true);
      body.place(respawnCol, SkyGrid.groundRow - 1);
    }
    _checkExit();
    if (elapsed >= timeLimit && mode == SkyMode.playing) mode = SkyMode.lost;
  }

  /// Comes back at the edge of the current piece on the side last stood on.
  void _rememberPlace() {
    final starts = level.segmentStarts;
    final c = body.col;
    var s = 0;
    while (s + 1 < starts.length && starts[s + 1] <= c) {
      s++;
    }
    final from = starts[s];
    final to = s + 1 < starts.length ? starts[s + 1] : level.grid.cols;
    respawnCol = c - from < (to - from) / 2 ? from + 1 : to - 2;
  }

  void _takeGems() {
    final list = level.gems;
    for (var i = 0; i < list.length; i++) {
      if (gemTaken[i]) continue;
      if (!touchesGem(body, list[i])) continue;
      gemTaken[i] = true;
      gems++;
      evGems++;
    }
  }

  static bool touchesGem(SkyBody b, GemSpot g) {
    final gx = g.col * Tile.size + 1;
    final gy = g.row * Tile.size + 1;
    return b.x < gx + 10 && b.x + SkyPhysics.heroW > gx && b.y < gy + 10 && b.bottom > gy;
  }

  void _touchFoes() {
    for (var i = 0; i < foes.length; i++) {
      final f = foes[i];
      if (!f.alive) continue;
      if (body.x >= f.x + Grumble.w || body.x + SkyPhysics.heroW <= f.x) continue;
      if (body.y >= f.y + Grumble.h || body.bottom <= f.y) continue;
      if (body.vy > 0 && body.bottom <= f.y + stompDepth) {
        f
          ..alive = false
          ..poof = 0.35;
        stomps++;
        evStomp = true;
        body.bounce(170);
      } else if (safe <= 0) {
        body.bounce(120, side: body.centerX < f.x + Grumble.w / 2 ? -60 : 60);
        _hurt();
      }
    }
  }

  bool _onSpikes() => touchesSpikes(level.grid, body);

  static bool touchesSpikes(SkyGrid g, SkyBody b) {
    // Only the lower part of a spike tile hurts, and edges are forgiving.
    final r = ((b.bottom - 0.01) / Tile.size).floor();
    if (b.bottom < r * Tile.size + 6) return false;
    return g.at(((b.x + 1.5) / Tile.size).floor(), r) == Tile.spike ||
        g.at(((b.x + SkyPhysics.heroW - 1.5) / Tile.size).floor(), r) == Tile.spike;
  }

  void _hurt({bool always = false}) {
    if (!always && safe > 0) return;
    hearts--;
    safe = safeTime;
    evHurt = true;
    if (hearts <= 0) mode = SkyMode.lost;
  }

  void _checkExit() {
    if (mode != SkyMode.playing || !body.grounded) return;
    final door = (level.exitCol + 0.5) * Tile.size;
    if ((body.centerX - door).abs() > 6 || body.row != SkyGrid.groundRow - 1) return;
    if (exitOpen) {
      mode = SkyMode.won;
    } else {
      lockedHint = 1.5;
    }
  }

  int get stars => mode == SkyMode.won ? starsHigherBetter(gemRatio, 0.9, 0.6) : 0;

  int get score =>
      gems * 20 + stomps * 15 + (mode == SkyMode.won ? 200 + hearts * 50 + math.max(0, 150 - elapsed.round()) * 2 : 0);
}
