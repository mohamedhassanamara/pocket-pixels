import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

abstract final class DiceSprites {
  /// Which of the nine pip places each face uses, row by row.
  static const List<String> _pips = ['....#....', '#.......#', '#...#...#', '#.#...#.#', '#.#.#.#.#', '#.##.##.#'];

  /// The six faces, 20x20: a white die with a shaded edge.
  static final List<Sprite> faces = [for (final p in _pips) _face(p)];

  static Sprite _face(String pips) => [
    for (var y = 0; y < 20; y++) [for (var x = 0; x < 20; x++) _pixel(pips, x, y)].join(),
  ];

  static String _pixel(String pips, int x, int y) {
    final corner = (x == 0 || x == 19) && (y == 0 || y == 19);
    if (corner) return '.';
    if (x == 0 || y == 0 || x == 19 || y == 19) return '2';
    for (var i = 0; i < 9; i++) {
      final px = 3 + (i % 3) * 5;
      final py = 3 + (i ~/ 3) * 5;
      if (pips[i] == '#' && x >= px && x < px + 4 && y >= py && y < py + 4) {
        final soft = (x == px || x == px + 3) && (y == py || y == py + 3);
        if (!soft) return i == 4 && pips == _pips.first ? '5' : '0';
      }
    }
    return x == 18 || y == 18 ? 'e' : '4';
  }

  /// A die seen on its corner while it tumbles, 20x20.
  static const Sprite tumble = [
    '.........22.........',
    '........2442........',
    '.......244442.......',
    '......24404442......',
    '.....2440004442.....',
    '....244440444442....',
    '...24444444444442...',
    '..2444444444404442..',
    '.244444444440004442.',
    '24444444444440444442',
    '24440444444444444ee2',
    '.2400044444444444e2.',
    '..24044444444444e2..',
    '...244444404444e2...',
    '....2444400044e2....',
    '.....24444044e2.....',
    '......244444e2......',
    '.......2444e2.......',
    '........24e2........',
    '.........22.........',
  ];

  static final List<Sprite> all = [...faces, tumble];

  static const Sprite icon = [
    '................',
    '.2222222........',
    '244444442.......',
    '240444042.......',
    '244444442.......',
    '244404442.......',
    '244444442.......',
    '240444042.......',
    '244444442222222.',
    '.22222225555552.',
    '......255455455.',
    '......255555555.',
    '......255455455.',
    '......255555555.',
    '......2554554552',
    '.......22222222.',
  ];
}
