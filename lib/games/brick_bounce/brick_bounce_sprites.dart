import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_logic.dart';

/// Builds a 16x8 brick (15x7 visible + 1px gap) with a bevel.
/// [marks] are (x, y) cells drawn in shadow colour (cracks / rivets).
Sprite _brick(String body, {String hi = '4', String lo = '1', List<(int, int)> marks = const []}) {
  final rows = <String>[
    '${hi * 14}$body.',
    for (var y = 1; y < 6; y++) '$hi${body * 13}$lo.',
    '$body${lo * 14}.',
    '.' * 16,
  ];
  for (final (x, y) in marks) {
    rows[y] = rows[y].replaceRange(x, x + 1, lo);
  }
  return rows;
}

const _crack1 = [(5, 2), (6, 3), (7, 3), (8, 4)];
const _crack2 = [(5, 2), (6, 3), (7, 3), (8, 4), (10, 2), (11, 3), (3, 4), (4, 4)];
const _rivets = [(2, 2), (12, 2), (2, 4), (12, 4)];

abstract final class BrickSprites {
  /// Palette hex digit per template colour letter (`roygbpc`).
  static const colourHex = {'r': '5', 'o': '6', 'y': '7', 'g': '8', 'b': 'b', 'p': 'd', 'c': 'a'};

  static final Map<String, Sprite> colour = {for (final e in colourHex.entries) e.key: _brick(e.value)};

  /// Steel by hp left: [1] cracked, [2] full.
  static final List<Sprite> steel = [
    _brick('3', lo: '2', marks: _crack1),
    _brick('3', lo: '2', marks: _crack1),
    _brick('3', lo: '2'),
  ];

  /// Gold by hp left: [1] heavily cracked, [2] cracked, [3] full.
  static final List<Sprite> gold = [
    _brick('e', hi: '7', lo: 'f', marks: _crack2),
    _brick('e', hi: '7', lo: 'f', marks: _crack2),
    _brick('e', hi: '7', lo: 'f', marks: _crack1),
    _brick('e', hi: '7', lo: 'f'),
  ];

  static final Sprite wall = _brick('2', hi: '3', marks: _rivets);

  static Sprite _paddle(int w) => [
    '.${'4' * (w - 2)}.',
    '66${'b' * (w - 4)}66',
    '6${'b' * (w - 2)}6',
    '66${'b' * (w - 4)}66',
    '.${'1' * (w - 2)}.',
  ];

  static final Sprite paddle = _paddle(28);
  static final Sprite paddleWide = _paddle(44);

  static const Sprite ball = ['.44.', '4444', '4443', '.33.'];

  /// Power-up capsules (10x7): arrows = wide, dots = multi, hourglass = slow.
  static const Map<PowerKind, Sprite> powers = {
    PowerKind.wide: ['.88888888.', '8884884888', '8844884488', '8444444448', '8844884488', '8884884888', '.88888888.'],
    PowerKind.multi: ['.dddddddd.', 'dddd44dddd', 'dddd44dddd', 'dddddddddd', 'd44dddd44d', 'd44dddd44d', '.dddddddd.'],
    PowerKind.slow: ['.bbbbbbbb.', 'bb444444bb', 'bbb4444bbb', 'bbbb44bbbb', 'bbb4444bbb', 'bb444444bb', '.bbbbbbbb.'],
  };

  static List<Sprite> get all => [
    ...colour.values,
    ...steel,
    ...gold,
    wall,
    paddle,
    paddleWide,
    ball,
    ...powers.values,
  ];
}
