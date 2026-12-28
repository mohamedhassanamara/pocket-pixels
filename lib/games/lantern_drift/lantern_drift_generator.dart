import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_shapes.dart';

/// Families of made-up constellations with the names they may carry.
enum SkyFamily {
  wave(['Snake', 'River', 'Ribbon', 'Eel']),
  zigzag(['Lightning', 'Stairway', 'Mountain', 'Saw']),
  arc(['Bow', 'Bridge', 'Moonboat', 'Smile']),
  spiral(['Shell', 'Snail', 'Fern', 'Whirl']),
  loop(['Pond', 'Lantern', 'Coin', 'Drum']),
  star(['Star', 'Flower', 'Compass', 'Snowflake']),
  crown(['Crown', 'Castle', 'Tulip', 'Fence']),
  tree(['Tree', 'Feather', 'Arrow', 'Reed']),
  fish(['Fish', 'Whale', 'Tadpole', 'Kite']),
  bird(['Crane', 'Owl', 'Moth', 'Gull']);

  SkyFamily(this.names);

  final List<String> names;

  /// Fewest stars that still look like it.
  int get least => switch (this) {
    wave || zigzag || arc || loop => 3,
    spiral || crown || tree || bird => 5,
    star || fish => 6,
  };
}

/// Draws a new constellation for every level.
abstract final class SkyShapeGenerator {
  static const _moods = [
    'Quiet', 'Sleepy', 'Little', 'Golden', 'Silver', 'Gentle', 'Old', 'Hidden', 'Paper', //
    'Winter', 'Summer', 'Lost', 'Merry', 'Misty', 'Velvet', 'Distant',
  ];

  static int starsFor(LevelConfig c) => math.min(12, 3 + (c.difficulty * 7).round());

  static SkyShape generate(LevelConfig c) {
    final rng = SeededRng(c.seed);
    final n = starsFor(c);
    final families = [
      for (final f in SkyFamily.values)
        if (f.least <= n) f,
    ];
    for (var tries = 0; tries < 20; tries++) {
      final family = rng.pick(families);
      final (raw, lines) = _draw(family, n, rng);
      final points = _fit(raw, rng);
      if (!_spaced(points)) continue;
      return SkyShape('The ${rng.pick(_moods)} ${rng.pick(family.names)}', points, lines);
    }
    final (raw, lines) = _draw(SkyFamily.loop, n, rng);
    return SkyShape('The ${rng.pick(_moods)} Pond', _fit(raw, rng, wobble: 0), lines);
  }

  static (List<(double, double)>, List<List<int>>) _draw(SkyFamily family, int n, SeededRng rng) {
    final path = [for (var i = 0; i < n; i++) i];
    final ring = [...path, 0];
    final turn = rng.nextDouble() * math.pi * 2;
    (double, double) at(double angle, double r) => (math.cos(angle) * r, math.sin(angle) * r);
    switch (family) {
      case SkyFamily.wave:
        final bend = 0.9 + rng.nextDouble() * 0.7;
        return ([for (final i in path) (i / (n - 1), math.sin(i * bend + turn) * 0.35)], [path]);
      case SkyFamily.zigzag:
        final climb = rng.nextDouble() - 0.5;
        return ([for (final i in path) (i / (n - 1), (i.isEven ? 0.25 : -0.25) + climb * i / (n - 1))], [path]);
      case SkyFamily.arc:
        final sweep = 2.4 + rng.nextDouble() * 1.4;
        return ([for (final i in path) at(turn + sweep * i / (n - 1), 1)], [path]);
      case SkyFamily.spiral:
        final step = 5.6 / n + 0.35;
        return ([for (final i in path) at(turn + step * i, 0.3 + i / (n - 1))], [path]);
      case SkyFamily.loop:
        final flat = 0.75 + rng.nextDouble() * 0.5;
        return (
          [for (final i in path) (math.cos(turn + i * 2 * math.pi / n), math.sin(turn + i * 2 * math.pi / n) * flat)],
          [ring],
        );
      case SkyFamily.star:
        // Points and dents in turn; an odd star goes to the middle.
        final around = n - n % 2;
        return (
          [
            for (var i = 0; i < around; i++) at(turn + i * 2 * math.pi / around, i.isEven ? 1 : 0.5),
            if (n.isOdd) (0.0, 0.0),
          ],
          [
            [for (var i = 0; i < around; i++) i, 0],
          ],
        );
      case SkyFamily.crown:
        final tops = n - 2;
        return (
          [
            (0.0, 0.8),
            for (var i = 0; i < tops; i++) (i / (tops - 1) * 1.2 - 0.1, i.isEven ? -0.1 - rng.nextDouble() * 0.2 : 0.3),
            (1.0, 0.8),
          ],
          [ring],
        );
      case SkyFamily.tree:
        // A trunk with pairs of branches hanging from its joints.
        final pairs = (n - 2) ~/ 3 == 0 ? 1 : (n - 1) ~/ 3;
        final trunk = n - pairs * 2;
        final points = [for (var i = 0; i < trunk; i++) (0.0, i / (trunk - 1) * 1.2)];
        final lines = [
          [for (var i = 0; i < trunk; i++) i],
        ];
        for (var p = 0; p < pairs; p++) {
          final joint = math.min(p, trunk - 2);
          final width = 0.4 + p * 0.18;
          lines.add([points.length, joint, points.length + 1]);
          points.addAll([(-width, joint / (trunk - 1) * 1.2 + 0.3), (width, joint / (trunk - 1) * 1.2 + 0.3)]);
        }
        return (points, lines);
      case SkyFamily.fish:
        final body = n - 2;
        final side = rng.chance(0.5) ? 1.0 : -1.0;
        return (
          [
            for (var i = 0; i < body; i++)
              (side * math.cos(i * 2 * math.pi / body), math.sin(i * 2 * math.pi / body) * 0.62),
            (side * -1.55, -0.5),
            (side * -1.55, 0.5),
          ],
          [
            [for (var i = 0; i < body; i++) i, 0],
            if (body.isEven) [body ~/ 2, body, body + 1, body ~/ 2] else [body ~/ 2, body, body + 1, body ~/ 2 + 1],
          ],
        );
      case SkyFamily.bird:
        // Two wings from a middle star, and a body below.
        final wing = (n - 1) ~/ 2;
        final droop = 0.3 + rng.nextDouble() * 0.5;
        double y(int i) => -math.sin(i / wing * math.pi * 0.75) * 0.5 + droop * i / wing * 0.6;
        return (
          [
            (0.0, 0.0),
            for (var i = 1; i <= wing; i++) (-i / wing, y(i)),
            for (var i = 1; i <= wing; i++) (i / wing, y(i)),
            if (n.isEven) (0.0, 0.65),
          ],
          [
            [0, for (var i = 1; i <= wing; i++) i],
            [0, for (var i = 1; i <= wing; i++) wing + i],
            if (n.isEven) [0, n - 1],
          ],
        );
    }
  }

  /// Scales the drawing onto the 0-100 field and moves every star a little.
  static List<(int, int)> _fit(List<(double, double)> raw, SeededRng rng, {int wobble = 3}) {
    final xs = [for (final p in raw) p.$1];
    final ys = [for (final p in raw) p.$2];
    final (x0, x1) = (xs.reduce(math.min), xs.reduce(math.max));
    final (y0, y1) = (ys.reduce(math.min), ys.reduce(math.max));
    // At least a third as high as wide, and the other way round.
    final w = math.max(x1 - x0, (y1 - y0) * 0.35);
    final h = math.max(y1 - y0, (x1 - x0) * 0.35);
    final flat = (y1 - y0) / h;
    final slim = (x1 - x0) / w;
    int place(double v, double from, double size, double share) =>
        (50 - 42 * share + (v - from) / size * 84 + rng.range(-wobble, wobble)).round().clamp(6, 94);
    return [for (final p in raw) (place(p.$1, x0, w, slim), place(p.$2, y0, h, flat))];
  }

  /// Lanterns need room: stars stay at least 19 pixels apart on the sky.
  static bool _spaced(List<(int, int)> points) {
    for (var i = 0; i < points.length; i++) {
      for (var j = 0; j < i; j++) {
        final dx = (points[i].$1 - points[j].$1) * 1.48;
        final dy = (points[i].$2 - points[j].$2) * 1.7;
        if (dx * dx + dy * dy < 19 * 19) return false;
      }
    }
    return true;
  }
}
