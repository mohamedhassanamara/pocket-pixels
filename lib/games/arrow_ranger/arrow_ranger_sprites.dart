import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_level.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_logic.dart';

/// Mirrors a left half; outer transparent pixels can be left out.
Sprite _m(Sprite half, [int w = 8]) => [
  for (final r in half) r.padLeft(w, '.') + String.fromCharCodes(r.padLeft(w, '.').codeUnits.reversed),
];

abstract final class RangerSprites {
  /// Two walking frames per foe.
  static final Map<FoeKind, List<Sprite>> foes = {
    FoeKind.slime: [
      _m(const ['.', '888', '88888', '848888', '8888888', '8844888', '88408888', '88888800', '88888888', '.9999999']),
      _m(const ['.', '.', '.', '8888', '848888', '8844888', '88408888', '88888800', '88888888', '99999999']),
    ],
    FoeKind.bat: [
      _m(const [
        '2...c..',
        '22..cc.',
        'c22.cccc',
        'cc22cccc',
        'ccc2c47c',
        '.cc2cccc',
        '..c.cc00',
        '.....ccc',
        '......c.',
      ]),
      _m(const [
        '....c..',
        '....cc.',
        '....cccc',
        '.22ccccc',
        '2cc2c47c',
        'ccc2cccc',
        'cc..cc00',
        'c....ccc',
        '......c.',
      ]),
    ],
    FoeKind.boar: [
      _m(const [
        '22...',
        '.22222',
        '.222222',
        '2224222',
        '2220222',
        '4222ddd',
        '422d0dd',
        '.44dddd',
        '.222222',
        '..22...',
      ]),
      _m(const [
        '22...',
        '.22222',
        '.222222',
        '2224222',
        '2220222',
        '4222ddd',
        '422d0dd',
        '.44dddd',
        '.222222',
        '....22.',
      ]),
    ],
    FoeKind.turtle: [
      _m(const [
        '9999',
        '998888',
        '9888998',
        '98899889',
        '98898888',
        '98889988',
        '99888899',
        '.eeeeeee',
        '.e..e4ee',
        'ee..e0ee',
        '....eeee',
      ]),
      _m(const [
        '.',
        '9999',
        '998888',
        '9888998',
        '98899889',
        '98898888',
        '99889988',
        'eeeeeeee',
        'ee..e4ee',
        '....e0ee',
        '....eeee',
      ]),
    ],
    FoeKind.jelly: [
      _m(const [
        'dddd',
        'dd4ddd',
        'd44dddd',
        'ddddddd',
        'ddd44ddd',
        'ddd40ddd',
        'dddddd00',
        'dddddddd',
        'd.dd.dd.',
        'd..d..d.',
      ]),
      _m(const [
        'dddd',
        'dd4ddd',
        'd44dddd',
        'ddddddd',
        'ddd44ddd',
        'ddd40ddd',
        'dddddd00',
        'dddddddd',
        '.d.dd.dd',
        '.d..d..d',
      ]),
    ],
    FoeKind.jellyBit: [
      _m(const ['.ddd', 'd4dd', 'd40d', 'dddd', 'd.d.'], 5),
      _m(const ['.', '.ddd', 'd40d', 'dddd', '.d.d'], 5),
    ],
    FoeKind.ogre: [
      _m(_ogre, 14),
      _m([..._ogre.sublist(0, 23), '.........', '...22222..'], 14),
    ],
  };

  static const Sprite _ogre = [
    '4.......',
    '44.33333.',
    '.43333333',
    '.33333333',
    '333322333',
    '3.3244333',
    '..3240333',
    '..3333332',
    '..3333333',
    '..3400000',
    '...444444',
    '....333333',
    '.3333333333',
    '33333333333',
    '333.ffffffff',
    '3333.fffffff',
    '.333.f7fffff',
    '..44.fffffff',
    '..44.7777777',
    '.444.fffffff',
    '.44..fffffff',
    '.....ff.fff',
    '.....33.33.',
    '.....33.33.',
    '....222.22.',
  ];

  static final Sprite puff = _m(const ['..444', '.4444', '44444', '44443', '.3444', '..333'], 6);
  static const Sprite puffSmall = ['.44.', '4444', '4433', '.33.'];

  static const Map<Upgrade, Sprite> upgrades = {
    Upgrade.sharp: ['......44', '....4444', '...44443', '....443.', '...f43..', '..f.....', '7f......', '77......'],
    Upgrade.quick: ['..7777..', '.7....7.', '7..4...7', '7..4...7', '7..444.7', '7......7', '.7....7.', '..7777..'],
    Upgrade.twin: ['...4...4', '..444.44', '...4...4', '...f...f', '...f...f', '...f...f', '..5f5.5f', '..5.5.5.'],
    Upgrade.pierce: ['......4.', '.dd..444', 'd..d..4.', 'd..d.f..', '.dddf...', '...fdd..', '5.f.....', '55......'],
    Upgrade.frost: ['...a....', '.a.a.a..', '..aaa...', 'aaa4aaa.', '..aaa...', '.a.a.a..', '...a....', '........'],
    Upgrade.popcorn: ['..44.44.', '.4744744', '.4444474', '..47444.', '..55455.', '..54545.', '..54545.', '..55555.'],
    Upgrade.mend: ['f.ff.ff.', 'f.ff.ff.', '33333333', 'f.ff.ff.', 'f.88.ff.', 'f8888ff.', '33883333', 'f.ff.ff.'],
  };

  static const Sprite tree = [
    '....9999....',
    '..99888899..',
    '.9888888889.',
    '.9888898889.',
    '988888888889',
    '989888889889',
    '988888888889',
    '.9988888899.',
    '...99ff99...',
    '.....ff.....',
    '.....ff.....',
  ];

  static const Sprite flower = ['.7.', '7d7', '.7.'];
  static const Sprite tuft = ['8.8.8', '.888.'];

  static List<Sprite> get all => [
    for (final f in foes.values) ...f,
    puff,
    puffSmall,
    ...upgrades.values,
    tree,
    flower,
    tuft,
  ];
}
