import 'dart:math' as math;

/// Side of a square cell of the track plan.
const double kCell = 112;

/// Half the width of the road, and how far the grass goes beyond it.
const double kRoad = 31;
const double kVerge = 26;

/// Distance between two points of the middle line.
const double kGap = 8;

double wrapAngle(double a) {
  var r = a % (2 * math.pi);
  if (r > math.pi) r -= 2 * math.pi;
  return r;
}

/// A point of the middle line.
class RoadPoint {
  const RoadPoint(this.x, this.y, this.angle, this.piece, {required this.bend});

  final double x;
  final double y;

  /// Driving direction; 0 is right, a quarter turn is down.
  final double angle;
  final int piece;

  /// -1 left, 0 straight, 1 right.
  final int bend;

  /// A place beside this point, [side] pixels to the right.
  (double, double) beside(double side) => (x - math.sin(angle) * side, y + math.cos(angle) * side);
}

/// What lies on the road.
enum RoadThing {
  boost,
  box,
  puddle,
  postcard,

  /// Stands on the road in the Master Quest only.
  cone,
}

class RoadItem {
  RoadItem(this.thing, this.x, this.y, this.angle, this.at, this.side);

  final RoadThing thing;
  final double x;
  final double y;
  final double angle;

  /// Point of the middle line, and pixels to its right.
  final int at;
  final double side;

  /// Steps until an opened box is back.
  int gone = 0;
}

/// A closed track, built from its pieces.
class RallyTrack {
  RallyTrack(this.plan, String things, {bool mirror = false}) {
    var x = 0.0;
    var y = 0.0;
    var a = 0.0;
    final turn = mirror ? -1 : 1;
    for (final (i, c) in plan.split('').indexed) {
      starts.add(points.length);
      final bend = switch (c) {
        'S' => 0,
        'L' || 'l' => -turn,
        'R' || 'r' => turn,
        _ => throw FormatException('unknown piece $c'),
      };
      if (bend == 0) {
        for (var d = 0.0; d < kCell - 0.1; d += kGap) {
          points.add(RoadPoint(x + math.cos(a) * d, y + math.sin(a) * d, a, i, bend: 0));
        }
        x += math.cos(a) * kCell;
        y += math.sin(a) * kCell;
        _cell(x - math.cos(a) * kCell / 2, y - math.sin(a) * kCell / 2, i);
      } else {
        final radius = c == 'L' || c == 'R' ? kCell / 2 : kCell * 1.5;
        final side = a + bend * math.pi / 2;
        final cx = x + math.cos(side) * radius;
        final cy = y + math.sin(side) * radius;
        final n = (radius * math.pi / 2 / kGap).round();
        for (var k = 0; k < n; k++) {
          final t = a + bend * math.pi / 2 * k / n;
          points.add(
            RoadPoint(
              cx + math.cos(t - bend * math.pi / 2) * radius,
              cy + math.sin(t - bend * math.pi / 2) * radius,
              t,
              i,
              bend: bend,
            ),
          );
        }
        if (radius < kCell) {
          _cell(x + math.cos(a) * kCell / 2, y + math.sin(a) * kCell / 2, i);
        } else {
          for (final f in const [0.5, 1.5]) {
            for (final s in const [0.0, 1.0]) {
              _cell(
                x + math.cos(a) * kCell * f + math.cos(side) * kCell * s,
                y + math.sin(a) * kCell * f + math.sin(side) * kCell * s,
                i,
              );
            }
          }
        }
        a += bend * math.pi / 2;
        x = cx + math.cos(a - bend * math.pi / 2) * radius;
        y = cy + math.sin(a - bend * math.pi / 2) * radius;
      }
    }
    closes = x.abs() < 0.01 && y.abs() < 0.01 && wrapAngle(a).abs() < 0.01;
    for (final (i, c) in things.split('').indexed) {
      _place(i, c, turn);
    }
    for (final p in points) {
      left = math.min(left, p.x);
      top = math.min(top, p.y);
      right = math.max(right, p.x);
      bottom = math.max(bottom, p.y);
    }
  }

  final String plan;
  final List<RoadPoint> points = [];

  /// First point of each piece.
  final List<int> starts = [];
  final List<RoadItem> items = [];

  /// Plan cells and the pieces on them; more than one piece means a crash.
  final Map<(int, int), Set<int>> cells = {};

  /// Whether the end meets the start.
  late final bool closes;
  double left = 0;
  double top = 0;
  double right = 0;
  double bottom = 0;

  int get length => points.length;

  void _cell(double x, double y, int piece) =>
      cells.putIfAbsent(((x / kCell).floor(), ((y + kCell / 2) / kCell).floor()), () => {}).add(piece);

  void _place(int piece, String c, int turn) {
    if (c == '.') return;
    final end = piece + 1 < starts.length ? starts[piece + 1] : points.length;
    final at = (starts[piece] + end) ~/ 2;
    void add(RoadThing t, double side) {
      final p = points[at];
      final (x, y) = p.beside(side * turn);
      items.add(RoadItem(t, x, y, p.angle, at, side * turn));
    }

    switch (c) {
      case 'b':
        add(RoadThing.boost, 0);
      case 'l':
        add(RoadThing.boost, -17);
      case 'r':
        add(RoadThing.boost, 17);
      case '?':
        for (final s in const [-19.0, 0.0, 19.0]) {
          add(RoadThing.box, s);
        }
      case 'o':
        add(RoadThing.puddle, 0);
      case 'p':
        add(RoadThing.puddle, -16);
      case 'q':
        add(RoadThing.puddle, 16);
      case '{':
        add(RoadThing.postcard, -kRoad - 13);
      case '}':
        add(RoadThing.postcard, kRoad + 13);
      case _:
        throw FormatException('unknown thing $c');
    }
  }

  RoadPoint point(int i) => points[i % points.length];

  /// The point nearest to a place, looking around [from].
  int nearest(double x, double y, int from, {int reach = 9}) {
    var best = from;
    var least = double.infinity;
    for (var k = -reach; k <= reach; k++) {
      final i = (from + k) % points.length;
      final p = points[i];
      final d = (p.x - x) * (p.x - x) + (p.y - y) * (p.y - y);
      if (d < least) {
        least = d;
        best = i;
      }
    }
    return best;
  }

  /// Pixels to the right of the middle line.
  double sideOf(double x, double y, int at) {
    final p = points[at];
    return -(x - p.x) * math.sin(p.angle) + (y - p.y) * math.cos(p.angle);
  }
}
