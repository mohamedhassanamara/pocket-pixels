import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_pictures.dart';

enum PaintMotif { creature, landscape, mandala }

/// Draws a new picture for every level: mirrored creatures, simple landscapes
/// and round mandalas.
abstract final class PaintPictureGenerator {
  /// Cells along a side, 12 to 24.
  static int sideFor(int tier) => switch (tier) {
    < 6 => 12,
    < 12 => 14,
    < 18 => 16,
    < 22 => 18,
    < 26 => 20,
    _ => 24,
  };

  static PaintPicture generate(LevelConfig c) {
    final rng = SeededRng(c.seed);
    final n = sideFor(c.tier);
    for (var tries = 0; ; tries++) {
      final motif = PaintMotif.values[(c.levelIndex.abs() + c.levelIndex.abs() ~/ 20 + tries) % 3];
      final picture = switch (motif) {
        PaintMotif.creature => _Creature(rng, n, filled: c.tier >= 14 && rng.chance(0.5)).draw(),
        PaintMotif.landscape => _Landscape(rng, n).draw(),
        PaintMotif.mandala => _mandala(rng, n),
      };
      if (tries >= 10 || _good(picture.grid)) return picture;
    }
  }

  /// Three to eight colours, none of them a stray cell, enough to paint.
  static bool _good(List<String> grid) {
    final count = <String, int>{};
    for (final ch in grid.join().split('')) {
      count[ch] = (count[ch] ?? 0) + 1;
    }
    final empty = count.remove('.') ?? 0;
    final n = grid.length;
    return count.length >= 3 && count.length <= 8 && count.values.every((v) => v > 1) && empty < n * n * 0.55;
  }

  static const _tints = {
    '5': 'RED', '6': 'AMBER', '7': 'GOLD', '8': 'GREEN', '9': 'FOREST', 'a': 'TEAL', //
    'b': 'BLUE', 'c': 'LILAC', 'd': 'ROSE', 'e': 'SAND', 'f': 'BROWN',
  };

  /// Rings with a pattern that repeats eight times around the middle.
  static PaintPicture _mandala(SeededRng rng, int n) {
    final colours = rng.sample(_tints.keys.toList(), rng.range(3, 5));
    final half = n ~/ 2;
    final round = rng.chance(0.6);
    final a = rng.range(1, 3);
    final b = rng.range(1, 4);
    final every = rng.range(3, 5);
    final width = rng.range(1, 2) + (n > 18 ? 1 : 0);
    final weave = rng.nextInt(3);
    final base = [
      for (var i = 0; i < 14; i++)
        if (i < colours.length) colours[i] else rng.pick(colours),
    ];
    String at(int x, int y) {
      // Fold into one eighth: p is the larger distance from the middle.
      final dx = x >= half ? x - half : half - 1 - x;
      final dy = y >= half ? y - half : half - 1 - y;
      final (p, q) = dx > dy ? (dx, dy) : (dy, dx);
      final d = math.sqrt((dx + 0.5) * (dx + 0.5) + (dy + 0.5) * (dy + 0.5));
      if (round && d > half) return '.';
      final ring = round ? d ~/ width : p ~/ width;
      final accent = switch (weave) {
        0 => (p * a + q * b) % every == 0,
        1 => (p - q) % every == 0,
        _ => (p ^ q) % every == 0,
      };
      if (round && d > half - 1.1) return '1';
      return accent ? '4' : base[ring % base.length];
    }

    final name = rng.pick(['ROSETTE', 'WHEEL', 'TILE', 'STAR', 'QUILT', 'BLOSSOM']);
    return PaintPicture('${_tints[colours.first]} $name', [
      for (var y = 0; y < n; y++) [for (var x = 0; x < n; x++) at(x, y)].join(),
    ]);
  }
}

/// A grid to draw on with coordinates from -1 to 1.
class _Canvas {
  _Canvas(this.n) : cells = List.generate(n, (_) => List.filled(n, '.'));

  final int n;
  final List<List<String>> cells;

  double unit(int i) => (i + 0.5) / n * 2 - 1;

  void fill(String colour, bool Function(double u, double v) inside) {
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (inside(unit(x), unit(y))) cells[y][x] = colour;
      }
    }
  }

  void ellipse(String colour, double cx, double cy, double rx, double ry) => fill(colour, (u, v) {
    final a = (u - cx) / rx;
    final b = (v - cy) / ry;
    return a * a + b * b <= 1;
  });

  /// An ellipse on both sides.
  void pair(String colour, double cx, double cy, double rx, double ry) {
    ellipse(colour, cx, cy, rx, ry);
    ellipse(colour, -cx, cy, rx, ry);
  }

  void dot(int x, int y, String colour) {
    if (x >= 0 && y >= 0 && x < n && y < n) cells[y][x] = colour;
  }

  List<String> get grid => [for (final row in cells) row.join()];
}

class _Creature {
  _Creature(this.rng, this.n, {required this.filled}) : c = _Canvas(n);

  final SeededRng rng;
  final int n;

  /// Whether the background is painted, too.
  final bool filled;
  final _Canvas c;

  static const _coats = [
    ('5', 'd'),
    ('6', '7'),
    ('7', 'e'),
    ('8', '7'),
    ('9', '8'),
    ('a', '4'),
    ('b', 'a'),
    ('c', 'd'),
    ('d', '4'),
    ('e', '4'),
    ('f', 'e'),
    ('3', '4'),
  ];

  PaintPicture draw() {
    final (coat, light) = rng.pick(_coats);
    final big = n >= 16;
    final headY = big ? -0.28 : 0.05;
    final headX = big ? 0.46 + rng.nextDouble() * 0.12 : 0.66;
    final headH = big ? 0.36 + rng.nextDouble() * 0.06 : 0.58;
    final accent = rng.pick([
      for (final t in ['5', '6', '7', 'a', 'c', 'd'])
        if (t != coat && t != light) t,
    ]);

    // Behind the head: ears, horns, feelers or a crest.
    final top = headY - headH;
    final ears = rng.nextInt(5);
    switch (ears) {
      case 0: // pointed
        c.fill(coat, (u, v) => v > top - 0.2 && v < headY && (u.abs() - headX * 0.72).abs() < (v - top + 0.2) * 0.5);
      case 1: // round
        c
          ..pair(coat, headX * 0.78, top + 0.08, 0.22, 0.22)
          ..pair(light, headX * 0.78, top + 0.08, 0.11, 0.11);
      case 2: // long
        c
          ..pair(coat, headX * 0.45, top - 0.02, 0.15, 0.36)
          ..pair(light, headX * 0.45, top - 0.02, 0.07, 0.24);
      case 3: // horns
        c.fill(
          accent,
          (u, v) => v > top - 0.18 && v < headY && (u.abs() - headX * (0.95 - (v - top) * 0.4)).abs() < 0.09,
        );
      default: // crest
        c.fill(accent, (u, v) => v > top - 0.2 && v < headY && u.abs() < 0.12 + (v - top) * 0.3);
    }

    if (big) {
      final bodyX = 0.38 + rng.nextDouble() * 0.16;
      if (rng.chance(0.5)) c.pair(coat, bodyX + 0.12, 0.38, 0.16, 0.2); // arms or wings
      c
        ..pair(accent, bodyX * 0.55, 0.88, 0.2, 0.12)
        ..ellipse(coat, 0, 0.46, bodyX, 0.44)
        ..ellipse(light, 0, 0.52, bodyX * 0.6, 0.3);
      if (rng.chance(0.4)) {
        c.fill(accent, (u, v) => u.abs() < bodyX * 0.6 && v > 0.3 && v < 0.75 && (v * n ~/ 2).isEven);
      }
    }
    c.ellipse(coat, 0, headY, headX, headH);

    // Markings, only where the coat is.
    final mark = rng.nextInt(4);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final u = c.unit(x).abs();
        final v = c.unit(y);
        if (c.cells[y][x] != coat || v > headY + headH) continue;
        final on = switch (mark) {
          0 => v < headY - headH * 0.35 && u < headX * 0.22, // blaze
          1 => v > headY + headH * 0.25 && u < headX * 0.62, // muzzle
          2 => (u - headX * 0.45).abs() < 0.2 && (v - headY + 0.02).abs() < 0.2, // mask
          _ => false,
        };
        if (on) c.cells[y][x] = light;
      }
    }
    _face(headX, headY, headH);
    _outline();
    if (filled) {
      final back = rng.pick([
        for (final t in ['b', 'c', 'a', 'e', '8'])
          if (t != coat && t != light && t != accent) t,
      ]);
      for (final row in c.cells) {
        for (var x = 0; x < n; x++) {
          if (row[x] == '.') row[x] = back;
        }
      }
    }
    return PaintPicture(_name(), c.grid);
  }

  void _face(double headX, double headY, double headH) {
    final half = n ~/ 2;
    int row(double v) => ((v + 1) * n / 2).floor();
    final out = math.max(1, (headX * 0.45 * half).round());
    final eyeY = row(headY - 0.02);
    final cheek = rng.chance(0.6);
    for (final (side, x) in [(1, half + out), (-1, half - 1 - out)]) {
      c
        ..dot(x, eyeY, '1')
        ..dot(x, eyeY - 1, '1');
      if (n >= 18) {
        c
          ..dot(x + side, eyeY, '1')
          ..dot(x + side, eyeY - 1, '4');
      }
      if (cheek) c.dot(x + side, eyeY + 2, 'd');
    }
    final mouth = row(headY + headH * 0.45);
    c
      ..dot(half, mouth, '1')
      ..dot(half - 1, mouth, '1');
    if (rng.chance(0.5)) {
      c
        ..dot(half + 1, mouth - 1, '1')
        ..dot(half - 2, mouth - 1, '1');
    }
  }

  void _outline() {
    final before = [for (final row in c.cells) List.of(row)];
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (before[y][x] != '.') continue;
        final touches = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)].any((p) {
          final (px, py) = p;
          return px >= 0 && py >= 0 && px < n && py < n && before[py][px] != '.';
        });
        if (touches) c.cells[y][x] = '1';
      }
    }
  }

  String _name() {
    const first = ['MO', 'TU', 'BI', 'LO', 'PA', 'KI', 'NU', 'WE', 'ZU', 'FI', 'GO', 'RA'];
    const last = ['BI', 'KO', 'LU', 'MI', 'PO', 'ZA', 'NI', 'TO', 'WU', 'RI', 'GA', 'VI'];
    return '${rng.pick(['LITTLE', 'SLEEPY', 'MERRY', 'SHY', 'BRAVE', 'FLUFFY'])} ${rng.pick(first)}${rng.pick(last)}';
  }
}

class _Landscape {
  _Landscape(this.rng, this.n) : c = _Canvas(n);

  final SeededRng rng;
  final int n;
  final _Canvas c;

  static const _skies = [
    ('MORNING', 'e', 'd', '7'),
    ('NOON', 'b', '4', '7'),
    ('EVENING', '6', '7', '5'),
    ('NIGHT', '0', '4', '7'),
    ('MISTY', 'c', 'd', '4'),
  ];

  PaintPicture draw() {
    final (time, sky, haze, sun) = rng.pick(_skies);
    c.fill(sky, (u, v) => true);
    final sunX = rng.nextDouble() * 1.1 - 0.55;
    c.ellipse(sun, sunX, -0.55, 0.24, 0.24);
    if (time == 'NIGHT') {
      for (var i = 0; i < n ~/ 2; i++) {
        final (x, y) = (rng.nextInt(n), rng.nextInt(n ~/ 2));
        if (c.cells[y][x] == sky) c.cells[y][x] = haze;
      }
    } else {
      for (var i = 0; i < 2; i++) {
        final x = rng.nextDouble() * 1.6 - 0.8;
        final y = -0.75 + rng.nextDouble() * 0.45;
        c.fill(haze, (u, v) => (u - x).abs() < 0.3 && (v - y).abs() < 1.1 / n);
      }
    }
    final place = rng.nextInt(5);
    final far = 0.02 + rng.nextDouble() * 0.12;
    double Function(double) ridge(double size, double freq) {
      final a = rng.nextDouble() * 6;
      return (u) => math.sin(u * freq + a) * size + math.sin(u * freq * 2.3 + a * 2) * size * 0.4;
    }

    final soft = ridge(0.12, 3);
    final near = ridge(0.08, 2.2);
    late final String name;
    switch (place) {
      case 0: // hills
        c
          ..fill('9', (u, v) => v > far + soft(u))
          ..fill('8', (u, v) => v > far + 0.38 + near(u));
        _trees('9', 'f', far + 0.5);
        name = 'HILLS';
      case 1: // lake
        c
          ..fill('9', (u, v) => v > far + soft(u))
          ..fill('a', (u, v) => v > far + 0.3)
          ..fill('4', (u, v) => v > far + 0.36 && (v * n / 2).floor().isEven && math.sin(u * 7 + v * 30) > 0.45);
        _boat(far + 0.62);
        name = 'LAKE';
      case 2: // dunes
        c
          ..fill('f', (u, v) => v > far + soft(u))
          ..fill(sky == 'e' ? '6' : 'e', (u, v) => v > far + 0.3 + near(u));
        _trees('8', '9', far + 0.55);
        name = 'DUNES';
      case 3: // peaks
        final x = rng.nextDouble() * 0.8 - 0.4;
        final peak = -0.35 - rng.nextDouble() * 0.2;
        bool hill(double u, double v, double cx, double tip) => v > tip + (u - cx).abs() * 1.15;
        c
          ..fill('2', (u, v) => hill(u, v, x + 0.7, peak + 0.25) || hill(u, v, x - 0.8, peak + 0.3))
          ..fill('3', (u, v) => hill(u, v, x, peak))
          ..fill('4', (u, v) => hill(u, v, x, peak) && v < peak + 0.32 && sky != '4')
          ..fill('8', (u, v) => v > 0.45 + near(u));
        _trees('9', 'f', 0.55);
        name = 'PEAKS';
      default: // village
        c.fill('8', (u, v) => v > far + 0.25 + soft(u));
        _house(rng.nextDouble() * 0.7 - 0.6, far + 0.62);
        _trees('9', 'f', far + 0.6, from: 0.45);
        name = 'COTTAGE';
    }
    return PaintPicture('$time $name', c.grid);
  }

  void _trees(String leaf, String trunk, double ground, {double from = -0.9}) {
    for (var i = 0; i < 2 + rng.nextInt(2); i++) {
      final x = from + rng.nextDouble() * (0.9 - from);
      final h = 0.4 + rng.nextDouble() * 0.2;
      final foot = ground + rng.nextDouble() * 0.2;
      c
        ..fill(trunk, (u, v) => (u - x).abs() < 1.1 / n && v > foot - h * 0.3 && v < foot + 2.1 / n)
        ..fill(leaf, (u, v) => v > foot - h && v < foot - h * 0.2 && (u - x).abs() < (v - foot + h) * 0.5);
    }
  }

  void _boat(double y) {
    final x = rng.nextDouble() - 0.5;
    c
      ..fill('4', (u, v) => v > y - 0.5 && v < y - 0.06 && u > x && u - x < (v - y + 0.5) * 0.7)
      ..fill('5', (u, v) => v > y - 0.06 && v < y + 0.12 && (u - x).abs() < 0.36 - (v - y) * 0.8);
  }

  void _house(double x, double ground) {
    final w = 0.32 + rng.nextDouble() * 0.1;
    final wall = rng.pick(['e', '4', 'd']);
    c
      ..fill(wall, (u, v) => (u - x).abs() < w && v > ground - 0.42 && v < ground)
      ..fill('5', (u, v) => v > ground - 0.8 && v <= ground - 0.4 && (u - x).abs() < (v - ground + 0.82) * 1.1)
      ..fill('f', (u, v) => (u - x).abs() < 1.6 / n + 0.03 && v > ground - 0.26 && v < ground);
  }
}
