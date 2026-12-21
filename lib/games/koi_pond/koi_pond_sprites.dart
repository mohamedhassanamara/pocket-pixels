import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// `x` is the koi's or flower's own colour and `y` its patches; both are
/// swapped for palette digits when the colour sets below are built.
const Sprite _koiEastA = [
  '......00000.....',
  '00..00xxyyx00...',
  '0x00xxxyyxxxx0..',
  '0xxxxyyxxxxx0x0.',
  '.0xxxyyxxxxxxx0.',
  '0xxxxxxxyyxx0x0.',
  '0x00xxxyyyxxx0..',
  '00..00xxxxx00...',
  '......00000.....',
];

const Sprite _koiEastB = [
  '......00000.....',
  '....00xxyyx00...',
  '0000xxxyyxxxx0..',
  '0xxxxyyxxxxx0x0.',
  '.0xxxyyxxxxxxx0.',
  '.0xxxxxxyyxx0x0.',
  '..00xxxyyyxxx0..',
  '....00xxxxx00...',
  '......00000.....',
];

const Sprite _koiSouthEastA = [
  '000.........',
  '0xx0........',
  '.0xx0000....',
  '..0xxxxx0...',
  '..0xxyyxx0..',
  '..0xyyyxxx0.',
  '..0xyyxxxx0.',
  '..0xxxxx0xx0',
  '...0xxxxxxx0',
  '....0xx0xxx0',
  '.....00xxx0.',
  '.......000..',
];

const Sprite _koiSouthEastB = [
  '............',
  '0000........',
  '0xxx0000....',
  '.00xxxxx0...',
  '..0xxyyxx0..',
  '..0xyyyxxx0.',
  '..0xyyxxxx0.',
  '..0xxxxx0xx0',
  '...0xxxxxxx0',
  '....0xx0xxx0',
  '.....00xxx0.',
  '.......000..',
];

const Sprite lilyPad = [
  '.......99999999.......',
  '....999888888889......',
  '..9988888888889...99..',
  '.988888888888.....889.',
  '.988888888889...98889.',
  '98888889888889988888.9',
  '9888888898888888888889',
  '9888888888888888888889',
  '.98888888888888898889.',
  '.98889888888889888889.',
  '..9988888888888888990.',
  '...09998888888899900..',
  '.....0099999999000....',
  '........0000000.......',
];

const Sprite _bud = [
  '............',
  '.....00.....',
  '....0xx0....',
  '...0xxxx0...',
  '..0xxxxxx0..',
  '..0xx4xxx0..',
  '..0x4xxxx0..',
  '..0xxxxxx0..',
  '...0xxxx0...',
  '....0000....',
  '............',
  '............',
];

const Sprite _opening = [
  '............',
  '............',
  '.....00.....',
  '..000xx000..',
  '.0xx0xx0xx0.',
  '.0xxx00xxx0.',
  '..0xxxxxx0..',
  '..0xxxxxx0..',
  '...0xxxx0...',
  '....0000....',
  '............',
  '............',
];

const Sprite _halfOpen = [
  '............',
  '....0000....',
  '.0000xx0000.',
  '0xxx0xx0xxx0',
  '0xxxx77xxxx0',
  '.0xx7777xx0.',
  '.00xx77xx00.',
  '0xxxxxxxxxx0',
  '0xxx0xx0xxx0',
  '.0000000000.',
  '............',
  '............',
];

const Sprite _open = [
  '...00..00...',
  '..0xx00xx0..',
  '.00xxxxxx00.',
  '0xxxx44xxxx0',
  '0xxx4774xxx0',
  '.0x477774x0.',
  '.0x477774x0.',
  '0xxx4774xxx0',
  '0xxxx44xxxx0',
  '.00xxxxxx00.',
  '..0xx00xx0..',
  '...00..00...',
];

const Sprite pondRock = [
  '.....0000000......',
  '...003333333000...',
  '..0334433333330...',
  '.033443333333320..',
  '.0334333333333220.',
  '033333333333332220',
  '033333333333322220',
  '033333333333222220',
  '.03333333322222220',
  '.0222333222222220.',
  '..00222222222200..',
  '....0000000000....',
];

const Sprite pondFood = ['.00.', '0ee0', '0ef0', '.00.'];

List<String> _mirror(List<String> g) => [for (final r in g) r.split('').reversed.join()];

List<String> _turn(List<String> g) => [
  for (var x = 0; x < g.first.length; x++) [for (var y = g.length - 1; y >= 0; y--) g[y][x]].join(),
];

Sprite _dye(Sprite g, int color) => [
  for (final r in g) r.replaceAll('x', color.toRadixString(16)).replaceAll('y', color == 4 ? '3' : '4'),
];

/// Sprites of one koi colour: facing 0..7 (clockwise from east) x 2 tail frames.
class KoiSprites {
  KoiSprites._(int color) {
    for (final (east, southEast) in [(_koiEastA, _koiSouthEastA), (_koiEastB, _koiSouthEastB)]) {
      var a = _dye(east, color);
      var b = _dye(southEast, color);
      final facings = <Sprite>[];
      for (var i = 0; i < 4; i++) {
        facings
          ..add(a)
          ..add(b);
        a = _turn(a);
        b = _turn(b);
      }
      // A left-facing koi is a mirror image, so its patches stay on its back.
      facings[4] = _mirror(facings[0]);
      _frames.add(facings);
    }
    flower = [_dye(_bud, color), _dye(_opening, color), _dye(_halfOpen, color), _dye(_open, color)];
  }

  static final Map<int, KoiSprites> _byColor = {};

  /// Built once per colour, so the atlas can cache by identity.
  factory KoiSprites.of(int color) => _byColor[color] ??= KoiSprites._(color);

  final List<List<Sprite>> _frames = [];

  /// Bloom stages 0 (bud) to 3 (open).
  late final List<Sprite> flower;

  Sprite facing(int direction, int frame) => _frames[frame & 1][direction & 7];
}

/// Pixel rings for growing ripples, smallest first; the outer ones are dashed.
final List<Sprite> pondRings = [
  for (final (i, r) in const [3, 6, 9, 13, 17, 21].indexed) _ring(r, dashed: i > 2),
];

Sprite _ring(int radius, {required bool dashed}) {
  final n = radius * 2 + 1;
  return [
    for (var y = 0; y < n; y++)
      [
        for (var x = 0; x < n; x++)
          if (_onRing(x - radius, y - radius, radius) && (!dashed || (x ~/ 2 + y ~/ 2).isEven)) '4' else '.',
      ].join(),
  ];
}

bool _onRing(int x, int y, int r) {
  final d = x * x + y * y;
  return d <= r * r + r && d > r * r - r;
}

List<Sprite> get pondStaticSprites => [lilyPad, pondRock, pondFood, ...pondRings];
