import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';

/// Horses are one drawing in three gallop frames; `s` is the jockey's silk,
/// `b` the coat, `m` the mane. The saddle number is stamped in.
abstract final class DerbySprites {
  static const width = 22;
  static const height = 16;

  /// Silk colour per lane; the number carries the same meaning.
  static const List<int> silks = [P.red, P.yellow, P.green, P.blue, P.lilac, P.white];

  static const _coats = [('f', '1'), ('e', 'f'), ('3', '2'), ('f', 'e'), ('6', 'f'), ('2', '3')];

  static const Sprite _top = [
    '..........sss.........',
    '..........see.........',
    '.........sss.....m.m..',
    '........ssss....mbbb..',
    '........ss.s...mmbbbb.',
    '.......44.ss..mmbb0bbb',
    'mm....44444444mbbbbbbb',
    'mmm.bb44444bbbbbbb.bb.',
    '.mmbbb44444bbbbbb.....',
    '..mbbb44444bbbbbb.....',
    '...bbb44444bbbbb......',
    '...bbb44444bbbbb......',
  ];
  static const List<Sprite> _legs = [
    ['..bbb.......bbbbb.....', '.bb..........b..bbb...', 'bb...........b....bb..', '1.............1.....1.'],
    ['...bb.......bbb.......', '...b.b......b.bb......', '...b..b.....b..b......', '...1..1.....1..1......'],
    ['...bbb.....bbbb.......', '....bbb...bb.b........', '.....bb..bb.b.........', '......1.1..1..........'],
  ];

  /// `horses[lane][frame]`.
  static final List<List<Sprite>> horses = [
    for (var lane = 0; lane < silks.length; lane++) [for (final legs in _legs) _horse(lane, legs)],
  ];

  static Sprite _horse(int lane, Sprite legs) {
    final (coat, mane) = _coats[lane];
    final digit = TinyDigits.glyphs['${lane + 1}']!;
    final rows = [..._top, ...legs];
    for (var y = 0; y < digit.length; y++) {
      final row = rows[7 + y].split('');
      for (var x = 0; x < 3; x++) {
        if (digit[y][x] == '4') row[7 + x] = '0';
      }
      rows[7 + y] = row.join();
    }
    return [
      for (final r in rows)
        r.replaceAll('b', coat).replaceAll('m', mane).replaceAll('s', silks[lane].toRadixString(16)),
    ];
  }

  static const Sprite marker = ['7777777', '.77777.', '..777..', '...7...'];

  static const Sprite tree = [
    '...8888...',
    '.88888888.',
    '8898888888',
    '8888889888',
    '9888888889',
    '.99889999.',
    '....ff....',
    '....ff....',
  ];

  static const Sprite cloud = ['....444......', '..4444444.44.', '4444444444444', '.33333333333.'];

  static final List<Sprite> all = [for (final h in horses) ...h, marker, tree, cloud];
}
