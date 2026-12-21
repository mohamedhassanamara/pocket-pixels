import 'package:pocket_pixels/games/sky_ruins/sky_ruins_level.dart';

/// Movement numbers in art pixels and seconds. The reachability test derives
/// its jump model from these.
abstract final class SkyPhysics {
  static const heroW = 8.0;
  static const heroH = 11.0;
  static const run = 64.0;
  static const groundAccel = 900.0;
  static const airAccel = 700.0;
  static const gravity = 620.0;
  static const jump = 205.0;
  static const doubleJump = 190.0;
  static const wallJump = 190.0;
  static const wallKick = 78.0;
  static const slideSpeed = 34.0;
  static const maxFall = 260.0;

  /// Letting go of jump early cuts the rise to this speed.
  static const jumpCut = 90.0;
  static const coyote = 0.08;
  static const buffer = 0.1;

  /// Fixed simulation step.
  static const double dt = 1 / 120;
}

/// The hero as a moving box. Pure physics: no gems, spikes or foes.
class SkyBody {
  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;
  double runSpeed = SkyPhysics.run;
  bool grounded = false;

  /// -1 or 1 while sliding down a wall on that side.
  int wall = 0;

  double _coyote = 0;
  double _buffer = 0;
  double _kick = 0;
  bool _canDouble = true;
  bool _canCut = false;

  // Set by the last step.
  bool evJump = false;
  bool evDouble = false;
  bool evLand = false;

  double get centerX => x + SkyPhysics.heroW / 2;
  double get bottom => y + SkyPhysics.heroH;
  int get col => (centerX / Tile.size).floor();

  /// The row the hero's middle is in.
  int get row => ((y + SkyPhysics.heroH / 2) / Tile.size).floor();

  /// Stands still in the middle of the tile above the floor row [row] + 1.
  void place(int col, int row) {
    x = col * Tile.size + (Tile.size - SkyPhysics.heroW) / 2;
    y = (row + 1) * Tile.size - SkyPhysics.heroH;
    vx = 0;
    vy = 0;
    grounded = true;
    wall = 0;
    _coyote = 0;
    _buffer = 0;
    _kick = 0;
    _canDouble = true;
    _canCut = false;
  }

  void pressJump() => _buffer = SkyPhysics.buffer;

  /// Thrown upwards by a stomp or a bump.
  void bounce(double up, {double side = 0}) {
    vy = -up;
    grounded = false;
    _coyote = 0;
    _canDouble = true;
    _canCut = false;
    if (side != 0) {
      vx = side;
      _kick = 0.2;
    }
  }

  void step(SkyGrid g, double dt, int dir, {required bool jumpHeld}) {
    evJump = evDouble = evLand = false;
    if (_buffer > 0) _buffer -= dt;
    if (grounded) {
      _coyote = SkyPhysics.coyote;
      _canDouble = true;
    } else if (_coyote > 0) {
      _coyote -= dt;
    }
    if (_kick > 0) {
      _kick -= dt;
    } else {
      final target = dir * runSpeed;
      final change = (grounded ? SkyPhysics.groundAccel : SkyPhysics.airAccel) * dt;
      vx = vx < target ? (vx + change > target ? target : vx + change) : (vx - change < target ? target : vx - change);
    }
    if (_buffer > 0) _tryJump();
    if (_canCut && !jumpHeld && vy < -SkyPhysics.jumpCut) vy = -SkyPhysics.jumpCut;
    vy += SkyPhysics.gravity * dt;
    if (vy > SkyPhysics.maxFall) vy = SkyPhysics.maxFall;
    if (wall != 0 && vy > SkyPhysics.slideSpeed) vy = SkyPhysics.slideSpeed;
    _moveX(g, vx * dt);
    _moveY(g, vy * dt);
    wall = !grounded && vy > 0 && dir != 0 && _touching(g, dir) ? dir : 0;
  }

  void _tryJump() {
    if (grounded || _coyote > 0) {
      vy = -SkyPhysics.jump;
      evJump = true;
    } else if (wall != 0) {
      vy = -SkyPhysics.wallJump;
      vx = -wall * SkyPhysics.wallKick;
      _kick = 0.16;
      _canDouble = true;
      evJump = true;
    } else if (_canDouble) {
      vy = -SkyPhysics.doubleJump;
      _canDouble = false;
      evDouble = true;
    } else {
      return;
    }
    grounded = false;
    wall = 0;
    _coyote = 0;
    _buffer = 0;
    _canCut = true;
  }

  bool _touching(SkyGrid g, int dir) {
    final c = ((dir > 0 ? x + SkyPhysics.heroW + 0.5 : x - 0.5) / Tile.size).floor();
    return g.solid(c, (y / Tile.size).floor()) && g.solid(c, ((y + SkyPhysics.heroH - 0.01) / Tile.size).floor());
  }

  void _moveX(SkyGrid g, double dx) {
    if (dx == 0) return;
    x += dx;
    final top = (y / Tile.size).floor();
    final low = ((y + SkyPhysics.heroH - 0.01) / Tile.size).floor();
    if (dx > 0) {
      final c = ((x + SkyPhysics.heroW - 0.001) / Tile.size).floor();
      if (g.solid(c, top) || g.solid(c, low)) {
        x = c * Tile.size - SkyPhysics.heroW;
        vx = 0;
      }
    } else {
      final c = (x / Tile.size).floor();
      if (g.solid(c, top) || g.solid(c, low)) {
        x = (c + 1) * Tile.size;
        vx = 0;
      }
    }
  }

  void _moveY(SkyGrid g, double dy) {
    final before = bottom;
    final wasGrounded = grounded;
    y += dy;
    grounded = false;
    final left = (x / Tile.size).floor();
    final right = ((x + SkyPhysics.heroW - 0.001) / Tile.size).floor();
    if (dy < 0) {
      final r = (y / Tile.size).floor();
      if (g.solid(left, r) || g.solid(right, r)) {
        y = (r + 1) * Tile.size;
        vy = 0;
      }
      return;
    }
    final r = (bottom / Tile.size).floor();
    final top = r * Tile.size;
    final lands =
        g.solid(left, r) ||
        g.solid(right, r) ||
        // Ledges only catch a hero who comes from above.
        (before <= top + 0.001 && (g.floor(left, r) || g.floor(right, r)));
    if (!lands) return;
    y = top - SkyPhysics.heroH;
    vy = 0;
    grounded = true;
    evLand = !wasGrounded;
  }
}
