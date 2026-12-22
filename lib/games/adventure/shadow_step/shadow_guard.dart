import 'dart:math' as math;

import 'package:pocket_pixels/games/adventure/shadow_step/shadow_map.dart';

/// Steps of a beat: a guard walks one tile in that time.
const int kBeat = 30;

enum GuardKind {
  /// Walks its round and looks ahead.
  watch,

  /// Sees hardly anything, hears twice as far.
  hound,

  /// A lamp on a post: only turns, hears nothing.
  lamp;

  factory GuardKind.of(String glyph) => switch (glyph) {
    'N' => hound,
    'K' || 'J' => lamp,
    _ => watch,
  };

  /// How far it sees, in pixels, and half the width of its view.
  double get range => switch (this) {
    watch => 56,
    hound => 32,
    lamp => 64,
  };
  double get wide => switch (this) {
    watch => 0.5,
    hound => 0.85,
    lamp => 0.42,
  };
  double get ears => switch (this) {
    watch => 1,
    hound => 2,
    lamp => 0,
  };
}

/// How good a guard is at its job; more than 1 is better than usual.
class GuardSkill {
  const GuardSkill({this.range = 1, this.ears = 1, this.eye = 1, this.beat = kBeat});

  static const usual = GuardSkill();

  final double range;
  final double ears;

  /// How quickly it is sure of what it sees.
  final double eye;

  /// Steps for one tile of its round.
  final int beat;
}

enum GuardMood { round, curious, look, chase, back }

double turnBetween(double a, double b) {
  var r = (b - a) % (2 * math.pi);
  if (r > math.pi) r -= 2 * math.pi;
  return r;
}

/// One leg of a round.
class _Leg {
  const _Leg(this.x, this.y, this.dx, this.dy, this.beats, this.angle);

  final int x;
  final int y;
  final int dx;
  final int dy;
  final int beats;
  final double angle;
}

class Guard {
  Guard(this.kind, this.homeX, this.homeY, String round, {this.skill = GuardSkill.usual}) {
    var x = homeX;
    var y = homeY;
    var angle = 0.0;
    for (final word in round.split(' ')) {
      final n = int.parse(word.substring(1));
      final (dx, dy, a) = switch (word[0]) {
        'R' => (1, 0, 0.0),
        'D' => (0, 1, math.pi / 2),
        'L' => (-1, 0, math.pi),
        'U' => (0, -1, -math.pi / 2),
        '>' => (0, 0, 0.0),
        'v' => (0, 0, math.pi / 2),
        '<' => (0, 0, math.pi),
        '^' => (0, 0, -math.pi / 2),
        'W' => (0, 0, angle),
        final c => throw FormatException('unknown leg $c'),
      };
      angle = a;
      _legs.add(_Leg(x, y, dx, dy, n, a));
      x += dx * n;
      y += dy * n;
      beats += n;
    }
    closes = x == homeX && y == homeY;
    pose(0);
  }

  final GuardKind kind;
  final GuardSkill skill;
  double get range => kind.range * skill.range;
  double get ears => kind.ears * skill.ears;
  final int homeX;
  final int homeY;
  final List<_Leg> _legs = [];

  /// Length of the round.
  int beats = 0;
  late final bool closes;

  /// Tiles of the round, for the tests.
  Iterable<(int, int)> get tiles sync* {
    for (final l in _legs) {
      for (var i = 0; i <= l.beats; i++) {
        yield (l.x + l.dx * i, l.y + l.dy * i);
      }
    }
  }

  double x = 0;
  double y = 0;
  double angle = 0;

  /// Own time on the round; stands still while something else is going on.
  int clock = 0;
  GuardMood mood = GuardMood.round;

  /// 0 has no idea, 1 has seen the hero.
  double sure = 0;
  int timer = 0;
  double goalX = 0;
  double goalY = 0;

  /// Puts the guard where its round is at [t].
  void pose(int t) {
    final beat = skill.beat;
    var left = t % (beats * beat);
    var before = _legs.last.angle;
    for (final l in _legs) {
      final long = l.beats * beat;
      if (left < long) {
        final f = l.dx == 0 && l.dy == 0 ? 0.0 : left / beat;
        x = (l.x + 0.5 + l.dx * f) * kFloorTile;
        y = (l.y + 0.5 + l.dy * f) * kFloorTile;
        // Turns in a third of a second, not at once.
        final turn = turnBetween(before, l.angle);
        angle = before + turn * math.min(1, left / 20);
        return;
      }
      left -= long;
      before = l.angle;
    }
  }

  (int, int) get tile => ((x / kFloorTile).floor(), (y / kFloorTile).floor());

  /// Whether it sees a place. [dark] is a place in deep shadow.
  bool sees(ShadowMap map, double px, double py, {bool dark = false}) {
    final dx = px - x;
    final dy = py - y;
    final d = math.sqrt(dx * dx + dy * dy);
    // Right beside a guard nothing helps.
    if (d < 11 && kind != GuardKind.lamp) return true;
    if (d > (dark ? 20 : range)) return false;
    if (turnBetween(angle, math.atan2(dy, dx)).abs() > kind.wide) return false;
    return map.clear(x, y, px, py);
  }

  /// Walks towards a tile; true when it is there.
  bool walk(ShadowMap map, (int, int) to, double pace) {
    final next = map.towards(tile, to) ?? to;
    final gx = (next.$1 + 0.5) * kFloorTile;
    final gy = (next.$2 + 0.5) * kFloorTile;
    final dx = gx - x;
    final dy = gy - y;
    final d = math.sqrt(dx * dx + dy * dy);
    if (d <= pace) {
      x = gx;
      y = gy;
      return next == to;
    }
    x += dx / d * pace;
    y += dy / d * pace;
    angle += turnBetween(angle, math.atan2(dy, dx)) * 0.18;
    return false;
  }
}
