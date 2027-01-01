import 'package:pocket_pixels/games/adventure/pixel_quest/quest_map.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/tile_world.dart';

/// What the hero's feet and head ran into during one step.
class QuestTouch {
  bool jumped = false;
  bool landed = false;

  /// Block hit from below.
  (int, int)? block;
  bool sprung = false;
  bool spikes = false;
  bool fell = false;
}

/// Running and jumping. Shared by the game and the reachability check, so
/// what the check proves is what the player can do.
class QuestHero {
  QuestHero(this.map, {this.trackFloors = false})
    : collider = TileCollider(kTile, solid: map.solid, oneWay: (_, _) => false);

  static const double speed = 92;
  static const double jumpSpeed = 304;
  static const double springSpeed = 440;
  static const int coyoteSteps = 6;
  static const int bufferSteps = 7;

  /// Both are this much longer for a person.
  static const int graceSteps = 4;

  final QuestMap map;

  /// For the check: moving platforms count as floors along their whole way.
  final bool trackFloors;
  TileCollider collider;
  final Body body = Body(0, 0, 8, 14);
  bool left = false;
  bool grounded = false;
  int coyote = 0;
  int buffer = 0;
  bool rising = false;

  void copyFrom(QuestHero o) {
    body
      ..x = o.body.x
      ..y = o.body.y
      ..vx = o.body.vx
      ..vy = o.body.vy;
    left = o.left;
    grounded = o.grounded;
    coyote = o.coyote;
    buffer = o.buffer;
    rising = o.rising;
  }

  /// Closed tiles of the blinking groups, and crumbled ones.
  bool Function(int x, int y)? gone;

  bool _oneWay(int x, int y) {
    final g = map.at(x, y);
    if (g == '=' || g == 'c' || g == 'b' || g == 'd') return !(gone?.call(x, y) ?? false);
    if (!trackFloors) return false;
    return g == 'H' || g == '-' || g == 'V' || g == '/' || _besideLift(x, y);
  }

  bool _besideLift(int x, int y) {
    for (var i = 1; i < 3; i++) {
      final g = map.at(x - i, y);
      if ((g == 'V' || g == '/') && x - i >= 0) return true;
    }
    return false;
  }

  void place(double x, double feet) {
    body
      ..x = x
      ..y = feet - body.h
      ..vx = 0
      ..vy = 0;
    coyote = 0;
    buffer = 0;
  }

  String _under(double dy) => map.at((body.cx / kTile).floor(), ((body.bottom + dy) / kTile).floor());

  /// One step. [onPlatform] says that a moving platform carries
  /// the hero; [push] is outside wind in pixels per second.
  QuestTouch step(StagePad pad, {bool onPlatform = false, double push = 0}) {
    collider = TileCollider(kTile, solid: map.solid, oneWay: _oneWay);
    final t = QuestTouch();
    final b = body;
    final ground = grounded || onPlatform;
    final ice = ground && _under(1) == 'i';
    final inside = map.at((b.cx / kTile).floor(), (b.cy / kTile).floor());
    final sinking = inside == 'q' || _under(-1) == 'q';

    // Sideways: quick to start, a little slide, softer in the air.
    final want = pad.x * speed * (sinking ? 0.5 : 1);
    final rate = ice ? 190.0 : (ground ? (pad.x == 0 ? 760.0 : 640.0) : (pad.x == 0 ? 260.0 : 520.0));
    final change = (want - b.vx).clamp(-rate * kStep, rate * kStep);
    b.vx += change;
    if (pad.x != 0) left = pad.x < 0;
    if (collider.moveX(b, (b.vx + push) * kStep)) b.vx = 0;

    // Jump: a few steps of grace after a ledge and before landing.
    coyote = ground || sinking ? coyoteSteps + (pad.thumbs ? graceSteps : 0) : (coyote > 0 ? coyote - 1 : 0);
    if (pad.aDown) {
      buffer = bufferSteps + (pad.thumbs ? graceSteps : 0);
    } else if (buffer > 0) {
      buffer--;
    }
    if (buffer > 0 && coyote > 0) {
      b.vy = sinking ? -jumpSpeed * 0.62 : -jumpSpeed;
      buffer = 0;
      coyote = 0;
      rising = true;
      t.jumped = true;
    } else if (rising && !pad.a && b.vy < 0) {
      // Letting go early makes a short hop.
      b.vy *= 0.48;
      rising = false;
    }
    if (b.vy >= 0) rising = false;
    b.vy += (b.vy < 0 ? 900 : 1040) * kStep;
    if (inside == 'u' || _under(-1) == 'u') b.vy = (b.vy - 2400 * kStep).clamp(-250, 330);
    if (sinking && b.vy > 0) b.vy = 26;
    if (b.vy > 330) b.vy = 330;

    final before = grounded;
    final hit = collider.moveY(b, b.vy * kStep);
    grounded = hit == 1;
    if (hit == 1) {
      t.landed = !before && b.vy > 120;
      b.vy = 0;
    } else if (hit == -1) {
      final ty = (b.y / kTile).floor() - 1;
      final mid = (b.cx / kTile).floor();
      if (map.solid(mid, ty)) {
        t.block = (mid, ty);
        b.vy = 30;
      } else {
        // Clipped a corner: slide around it.
        final dx = b.cx - mid * kTile < kTile / 2 ? (mid * kTile - b.x) : ((mid + 1) * kTile - b.right);
        if (dx.abs() <= 4 && !map.solid(mid, ty)) {
          b.x += dx;
        } else {
          t.block = (b.cx - mid * kTile < kTile / 2 ? mid - 1 : mid + 1, ty);
          b.vy = 30;
        }
      }
    }
    if (map.at((b.cx / kTile).floor(), ((b.bottom - 2) / kTile).floor()) == 'S' && b.vy >= 0) {
      b.vy = -springSpeed;
      grounded = false;
      rising = false;
      t.sprung = true;
    }
    for (final x in [b.x + 2, b.right - 2]) {
      final ty = ((b.bottom - 1) / kTile).floor();
      final g = map.at((x / kTile).floor(), ty);
      if ((g == '^' && b.bottom - ty * kTile > 5) || g == '~') t.spikes = true;
    }
    if (b.y > QuestMap.height * kTile + 8) t.fell = true;
    return t;
  }
}
