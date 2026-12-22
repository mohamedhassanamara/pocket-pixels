import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/sprite_tools.dart';

abstract final class StarSprites {
  static const Sprite icon = [
    '.......44.......',
    '......4bb4......',
    '......4bb4......',
    '.....44bb44.....',
    '.....4abba4.....',
    '....44a44a44....',
    '....44444444....',
    '...5444ee4445...',
    '..554eeeeee455..',
    '.5554e5ee5e4555.',
    '55544ee55ee44555',
    '5533eeeeeeee3355',
    '53..44444444..35',
    '3....67..76....3',
    '.....7....7.....',
    '................',
  ];

  // --- the ship -----------------------------------------------------------------
  static final Sprite ship = mirrored([
    '......4',
    '.....4b',
    '.....4b',
    '....44b',
    '....4aa',
    '....444',
    '..5444e',
    '.5544ee',
    '55544e5',
    '5534444',
    '53.3444',
    '3...336',
  ]);
  static const Sprite shipLeft = [
    '.....44......',
    '....4bb4.....',
    '....4bb4.....',
    '....4bb44....',
    '...44aa4.....',
    '...444444....',
    '...444ee45...',
    '..5444ee455..',
    '.55444e545555',
    '.533444444355',
    '..3.33433..35',
    '.....36......',
  ];
  static final Sprite shipRight = flipped(shipLeft);

  /// Juno, the pilot.
  static final Sprite juno = mirrored([
    '..5555',
    '.55555',
    '555555',
    '5b44b4',
    '5bbbbb',
    '.eeeee',
    '.e1eee',
    '.e1eee',
    '.eeeed',
    '..eeee',
    '.44444',
    '4447bb',
    'e44bbb',
    '..bbbb',
    '..bb.b',
    '..11.1',
  ]);

  /// Memo, the filing robot.
  static final Sprite memo = mirrored([
    '....7',
    '....3',
    '.3333',
    '33333',
    '3aaaa',
    '3a1aa',
    '3a1aa',
    '3aaaa',
    '33333',
    '.2222',
    '33533',
    '33333',
    '.3333',
    '.2..2',
  ]);

  // --- creatures ------------------------------------------------------------------------
  static final Sprite _gull = mirrored([
    '.....4',
    '44...4',
    '3444.4',
    '.34444',
    '..3414',
    '...344',
    '....46',
    '....46',
  ]);
  static final Sprite _kite = mirrored([
    '.....5',
    '....55',
    '...557',
    '..5577',
    '.55575',
    '..5557',
    '...555',
    '....55',
    '.....7',
    '....7.',
  ]);
  static final Sprite _puff = mirrored([
    '...444',
    '.44444',
    '444444',
    '441444',
    '441444',
    '444443',
    '.34433',
    '..333.',
  ]);
  static final Sprite _balloon = mirrored([
    '...666',
    '..6677',
    '.66776',
    '.66776',
    '.66776',
    '..6666',
    '...f..',
    '...fff',
    '...ffe',
    '....ff',
  ]);

  static final Sprite _drill = mirrored([
    '...333',
    '..3322',
    '..3773',
    '..3333',
    '.66666',
    '..3333',
    '..6666',
    '...333',
    '...666',
    '....33',
    '.....3',
  ]);
  static final Sprite _spike = mirrored([
    '..3..3',
    '...33.',
    '3.2222',
    '.32255',
    '.22555',
    '322557',
    '.22555',
    '.32255',
    '3.2222',
    '...33.',
    '..3..3',
  ]);
  static final Sprite _rockTurret = mirrored([
    '..ffff',
    '.fffff',
    'ffffee',
    'ff2222',
    'ff2772',
    'ff2772',
    'ff2222',
    '.fff33',
    '..ff33',
    '....33',
  ]);
  static final Sprite _hauler = mirrored([
    '..7777',
    '.77222',
    '.72222',
    '777777',
    '6.7777',
    '667744',
    '667741',
    '.77744',
    '..7777',
    '..6.66',
  ]);

  static final Sprite _jelly = mirrored([
    '...ddd',
    '..dddd',
    '.dd4dd',
    '.d1ddd',
    '.d1ddd',
    '.ddddd',
    '..d.d.',
    '.d..d.',
    '..d.d.',
    '...d..',
  ]);
  static final Sprite _angler = mirrored([
    '....7.',
    '....c.',
    '..cccc',
    '.ccccc',
    'cc4ccc',
    'cc1c44',
    '.ccc11',
    '..ccc4',
    '...c..',
  ]);
  static final Sprite _urchin = mirrored([
    'c..c.c',
    '.c.c.c',
    '..cccc',
    'cccc7c',
    '..c77c',
    'cccccc',
    '..cccc',
    '.c.c.c',
    'c..c.c',
  ]);
  static final Sprite _pearl = mirrored([
    '..eeee',
    '.eedee',
    'edeede',
    'eedeed',
    '..4444',
    '..4d44',
    '..4444',
    'eedeed',
    '.eeeee',
    '..eeee',
  ]);

  static final Sprite _swift = mirrored([
    '.....b',
    'b....b',
    'bb..bb',
    '.bbbb4',
    '..bb1b',
    '...bbb',
    '....b7',
    '...b..',
  ]);
  static final Sprite _icicle = mirrored([
    '..4444',
    '.444aa',
    '.44aaa',
    '..4aa4',
    '..4a4a',
    '...4aa',
    '...4a4',
    '....4a',
    '....44',
    '.....4',
  ]);
  static final Sprite _snowTurret = mirrored([
    '...444',
    '..4444',
    '..4144',
    '..4446',
    '.33333',
    '.44444',
    '444443',
    '444433',
    '.44333',
    '....11',
  ]);
  static final Sprite _walrus = mirrored([
    '..ffff',
    '.fffff',
    '.f1fff',
    'ffffee',
    'ffeeee',
    'ff4eee',
    'ff4fff',
    '.f4fff',
    '.fffff',
    '..ff..',
  ]);

  static final Sprite _nail = mirrored([
    '.33333',
    '..3333',
    '....33',
    '....34',
    '....34',
    '....34',
    '....34',
    '.....3',
    '.....3',
  ]);
  static final Sprite _spring = mirrored([
    '.55555',
    '...444',
    '..4...',
    '...444',
    '..4...',
    '...444',
    '.55155',
    '.55555',
    '..5555',
  ]);
  static final Sprite _wrench = mirrored([
    '.33..3',
    '.33..3',
    '.33333',
    '..3777',
    '...717',
    '...777',
    '....33',
    '....33',
    '...333',
    '...3.3',
  ]);
  static final Sprite _gearTurret = mirrored([
    '...3.3',
    '.33333',
    '.32222',
    '332666',
    '.32677',
    '332677',
    '.32666',
    '.33222',
    '..3333',
    '....33',
  ]);

  static final Sprite _bill = mirrored([
    '444444',
    '4e4444',
    '44e444',
    '444e4e',
    '4155ee',
    '444444',
    '4444dd',
    '4..444',
    '...4.4',
  ]);
  static final Sprite _ghost = mirrored([
    '..cccc',
    '.ccccc',
    '.c4ccc',
    '.c11cc',
    '.ccccc',
    '.cc111',
    '.ccccc',
    'ccc.cc',
    'c...c.',
  ]);
  static final Sprite _inkeye = mirrored([
    '.22222',
    '222222',
    '224444',
    '244455',
    '244551',
    '244551',
    '244455',
    '224444',
    '222222',
    '.2..2.',
  ]);
  static final Sprite _drawer = mirrored([
    'ffffff',
    'feeeee',
    'feee77',
    'feeeee',
    'ffffff',
    'fe4ee4',
    'fe1ee1',
    'feeeee',
    'ffffff',
    '.f...f',
  ]);

  static final List<List<Sprite>> foes = [
    [_gull, _kite, _puff, _balloon],
    [_drill, _spike, _rockTurret, _hauler],
    [_jelly, _angler, _urchin, _pearl],
    [_swift, _icicle, _snowTurret, _walrus],
    [_nail, _spring, _wrench, _gearTurret],
    [_bill, _ghost, _inkeye, _drawer],
  ];

  // --- bosses, drawn at double size ----------------------------------------------------------
  static final Sprite gullwing = mirrored([
    '..............',
    '........444444',
    '......44444444',
    '3....444444444',
    '433.4444444444',
    '44334444114444',
    '.4433444174444',
    '..443344444446',
    '...44334444466',
    'bb..4433444666',
    '7bbb.444446666',
    '.7bbbb444.6666',
    '..77bbbbbb..66',
    '....7777bbbb.6',
    '........7777bb',
    '............77',
  ]);
  static final Sprite pinch = mirrored([
    '.........5....',
    '........5745..',
    '........5715..',
    '.........55...',
    '......55555555',
    '....5555555555',
    '..555566555555',
    '.5555555555566',
    '55565555555555',
    '55555555544444',
    '.5555555541414',
    '..555555544444',
    '5..55555555555',
    '55..5555555555',
    '.5.55..55..555',
    '...5...5...5..',
  ]);
  static final Sprite bell = mirrored([
    '.........ddddd',
    '......dddddddd',
    '....ddddcddddd',
    '...dddcddddddd',
    '..ddddddddddcd',
    '..dddd444ddddd',
    '.ddddd411ddddd',
    '.ddddd411ddddd',
    '.ddddddddddddd',
    '.ccdddddddd111',
    '.cccccddddd1dd',
    '..cc7ccccccccc',
    '...c.cc7ccc7cc',
    '..c..c..c..c.c',
    '..c.c..c...c..',
    '...c...c..c..c',
  ]);
  static final Sprite icebelly = mirrored([
    '...........333',
    '.......bbbbbbb',
    '....bbbbbbbbbb',
    '..bbbbabbbbbbb',
    '.bbbbbbbbbabbb',
    'bbbbbbbbbbbbbb',
    'bbb44bbbbbbbbb',
    'bbb41bbbbbbbbb',
    'bbbbbbbb444444',
    '.bbbb444434434',
    '.4444443443443',
    '..444344344344',
    '...44443443443',
    '.....444444444',
    '4.......444444',
    '44............',
  ]);
  static final Sprite stamper = mirrored([
    '..........ffff',
    '.........fffff',
    '..........ffff',
    '...........fff',
    '..3333333..fff',
    '.3333333333333',
    '33222222222222',
    '33277722222222',
    '33271722222222',
    '33277722225555',
    '33222222225333',
    '33333333333333',
    '.3777377737773',
    '..333333333333',
    '...55555555555',
    '....5555555555',
  ]);
  static final Sprite undeliverer = mirrored([
    '..........2222',
    '.......2222222',
    '.....222222222',
    '....2222222222',
    '...22255555555',
    '..222222222222',
    '..eeeeeeeeeeee',
    '.eefeeeeeeeeee',
    '.eeefeeeeeeeee',
    'eee77eeeeeeeee',
    'ee7717eeeeeeee',
    'eee777feeeeeee',
    'eeeeeeefee1111',
    'eeeeeeeefee414',
    '.eeeeeeeefe111',
    '..eeeeeeeeefee',
  ]);
  static final List<Sprite> bosses = [gullwing, pinch, bell, icebelly, stamper, undeliverer];

  /// The outer part of each boss, also at double size.
  static final List<Sprite> parts = [
    mirrored(['.3333', '33333', '3b77b', '3b771', '3bbbb', '33333', '.3223', '..22.', '..11.', '....1']),
    mirrored(['55..5', '555.5', '55555', '.5555', '.5665', '..555', '..555', '...55', '...55', '...ff']),
    mirrored(['...cc', '..ccc', '..c7c', '..ccc', '...cc', '...cc', '..c7c', '..ccc', '...cc', '....c']),
    mirrored(['...44', '..44a', '.44aa', '44aaa', '4aaab', '44aab', '.4abb', '.44ab', '..44b', '...44']),
    mirrored(['.3.33', '33333', '33222', '.3277', '33277', '33277', '.3222', '33333', '.3.33', '....1']),
    mirrored(['44444', '4e444', '44e44', '444e4', '4444e', '44555', '44545', '44555', '44444', '44444']),
  ];

  // --- pickups -----------------------------------------------------------------------------------
  static const Sprite parcel = [
    'eeee55eeee',
    'effe55effe',
    'eeee55eeee',
    '5555555555',
    '5555555555',
    'eeee55eeee',
    'effe55eeee',
    'eeee55ee4e',
    'ffff55ffff',
  ];
  static const Sprite miniParcel = ['eee5eee', 'eee5eee', '5555555', 'eee5eee', 'eee5eee', 'fff5fff'];
  static const Sprite miniParcelGone = ['2222222', '2112112', '2221222', '2112112', '2112112', '2222222'];
  static const Sprite star = ['..7..', '.777.', '77477', '.777.', '..7..'];
  static final Sprite bomb = mirrored(['....7', '...66', '..bbb', '.bbbb', '.b4bb', '.bbbb', '.bbbb', '..bbb']);
  static const Sprite miniBomb = ['...7', '.bb.', 'b4bb', 'bbbb', '.bb.'];
  static final List<Sprite> capsules = [
    _capsule('6', ['.44.', '4...', '.4..', '..4.', '44..']),
    _capsule('b', ['4...', '4...', '4...', '4...', '444.']),
    _capsule('8', ['4.4.', '4.4.', '444.', '4.4.', '4.4.']),
  ];

  static Sprite _capsule(String c, List<String> letter) => [
    '..444444444..',
    '.4$c$c$c$c$c$c$c$c${c}4.',
    for (final l in letter) '4$c$c$c$c${l.replaceAll('.', c)}$c$c${c}4',
    '.4$c$c$c$c$c$c$c$c${c}4.',
    '..444444444..',
  ];
  static const Sprite missile = ['.4.', '484', '888', '.7.'];

  // --- scenery ---------------------------------------------------------------------------------------
  static final Sprite rock = mirrored([
    '...3333',
    '.333333',
    '3344333',
    '3333333',
    '3332233',
    '2333333',
    '2333323',
    '2223333',
    '.222333',
    '..22222',
  ]);
  static const Sprite cloud = ['....444.....', '..4444444...', '.44444444444', '444444444444', '.3344433444.'];
  static final Sprite asteroid = recolored(rock, '3', 'f');
  static final Sprite coral = mirrored(['...d.', '.d.d.', '.d.dd', '.ddd.', '...dd', '....d', '....d']);
  static final Sprite floe = mirrored(['....4', '..444', '.44aa', '444aa', '.aabb', '..bbb']);
  static final Sprite gear = mirrored(['...33', '.3333', '.3322', '33222', '33222', '.3322', '.3333', '...33']);
  static const Sprite letter = [
    '444444444',
    '4e44444e4',
    '44e444e44',
    '444e4e444',
    '4444e4444',
    '444444444',
    '444444444',
  ];
  static final Sprite planet = mirrored([
    '...666',
    '..6667',
    '.66677',
    '.66777',
    '777777',
    '.66666',
    '..6666',
    '...666',
  ]);
  static final Sprite office = mirrored([
    '....55',
    '....55',
    '..3333',
    '.33333',
    '333333',
    '3.33.3',
    '333333',
    '3.33.3',
    '333311',
    '333311',
  ]);
}
