import 'dart:math' as math;

/// An axis-aligned box that moves through a tile world.
class Body {
  Body(this.x, this.y, this.w, this.h);

  /// Top left.
  double x;
  double y;
  final double w;
  final double h;
  double vx = 0;
  double vy = 0;

  double get right => x + w;
  double get bottom => y + h;
  double get cx => x + w / 2;
  double get cy => y + h / 2;

  bool overlaps(Body o) => x < o.right && right > o.x && y < o.bottom && bottom > o.y;
  bool touches(double ox, double oy, double ow, double oh) => x < ox + ow && right > ox && y < oy + oh && bottom > oy;
}

typedef TileTest = bool Function(int tx, int ty);

/// Moves bodies against a grid of [tile]-sized cells, one axis at a time.
class TileCollider {
  const TileCollider(this.tile, {required this.solid, this.oneWay});

  final double tile;
  final TileTest solid;

  /// Floors that only stop a body coming from above.
  final TileTest? oneWay;

  static const _eps = 0.001;

  /// Moves sideways; true when a wall stopped it.
  bool moveX(Body b, double dx) {
    if (dx == 0) return false;
    b.x += dx;
    final y0 = (b.y / tile).floor();
    final y1 = ((b.bottom - _eps) / tile).floor();
    final tx = dx > 0 ? ((b.right - _eps) / tile).floor() : (b.x / tile).floor();
    for (var ty = y0; ty <= y1; ty++) {
      if (!solid(tx, ty)) continue;
      b.x = dx > 0 ? tx * tile - b.w : (tx + 1) * tile;
      return true;
    }
    return false;
  }

  /// Moves up or down; -1 when the head hit, 1 when it landed, else 0.
  int moveY(Body b, double dy, {bool dropThrough = false}) {
    if (dy == 0) return 0;
    final before = b.bottom;
    b.y += dy;
    final x0 = (b.x / tile).floor();
    final x1 = ((b.right - _eps) / tile).floor();
    if (dy < 0) {
      final ty = (b.y / tile).floor();
      for (var tx = x0; tx <= x1; tx++) {
        if (!solid(tx, ty)) continue;
        b.y = (ty + 1) * tile;
        return -1;
      }
      return 0;
    }
    final ty = ((b.bottom - _eps) / tile).floor();
    final top = ty * tile;
    for (var tx = x0; tx <= x1; tx++) {
      final stop = solid(tx, ty) || (!dropThrough && before <= top + _eps && (oneWay?.call(tx, ty) ?? false));
      if (!stop) continue;
      b.y = top - b.h;
      return 1;
    }
    return 0;
  }

  /// Whether the body stands on something.
  bool grounded(Body b) {
    final ty = ((b.bottom + 0.5) / tile).floor();
    final top = ty * tile;
    if (b.bottom > top + 0.5) return false;
    for (var tx = (b.x / tile).floor(); tx <= ((b.right - _eps) / tile).floor(); tx++) {
      if (solid(tx, ty) || (oneWay?.call(tx, ty) ?? false)) return true;
    }
    return false;
  }
}

/// Follows a target softly and looks a little ahead.
class StageCamera {
  StageCamera(this.viewW, this.viewH);

  final double viewW;
  final double viewH;
  double x = 0;
  double y = 0;
  double _ahead = 0;

  void snap(double tx, double ty, double worldW, double worldH) {
    _ahead = 0;
    x = _clamp(tx - viewW / 2, worldW - viewW);
    y = _clamp(ty - viewH / 2, worldH - viewH);
  }

  void follow(double tx, double ty, double worldW, double worldH, {double lookX = 0, double ease = 0.12}) {
    _ahead += (lookX - _ahead) * 0.05;
    x += (_clamp(tx + _ahead - viewW / 2, worldW - viewW) - x) * ease;
    y += (_clamp(ty - viewH / 2, worldH - viewH) - y) * ease;
  }

  static double _clamp(double v, double max) => math.max(0, math.min(v, math.max(0, max)));
}
