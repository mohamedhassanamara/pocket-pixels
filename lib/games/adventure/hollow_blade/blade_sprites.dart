import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/sprite_tools.dart';

abstract final class BladeSprites {
  static const Sprite icon = [
    '..............44',
    '.............4a4',
    '............4a4.',
    '...........4aa4.',
    '..........4aa4..',
    '.........4aa4...',
    '........4aa4....',
    '.......4aa4.....',
    '......4aa4......',
    '.77..4aa4.......',
    '..7744a4........',
    '...7774.........',
    '..ff777.........',
    '.ff..777........',
    'cf.....7........',
    '.c..............',
  ];

  // --- Wren, 12 by 14: down, up and to the side, two steps each -----------------
  static final Sprite _down = mirrored([
    '...9..',
    '..9999',
    '.99999',
    '.99888',
    '.9eeee',
    '.9e1ee',
    '.9e1ee',
    '..eeee',
    '.c4444',
    'cc7777',
    'ec4444',
    '..4444',
    '..ff..',
    '..11..',
  ]);
  static const Sprite _down2 = [
    '...9....9...',
    '..99999999..',
    '.9999999999.',
    '.9988888899.',
    '.9eeeeeeee9.',
    '.9e1eeee1e9.',
    '.9e1eeee1e9.',
    '..eeeeeeee..',
    '.c44444444c.',
    'cc77777777ce',
    'ec44444444..',
    '..444444ff..',
    '..ff....11..',
    '..11........',
  ];
  static final Sprite _up = mirrored([
    '...9..',
    '..9999',
    '.99999',
    '.99999',
    '.99999',
    '.99999',
    '.99999',
    '..9999',
    '.c4ccc',
    'ccc7cc',
    'ecc4cc',
    '..cccc',
    '..ff..',
    '..11..',
  ]);
  static const Sprite _up2 = [
    '...9....9...',
    '..99999999..',
    '.9999999999.',
    '.9999999999.',
    '.9999999999.',
    '.9999999999.',
    '.9999999999.',
    '..99999999..',
    '.c4cccccc4c.',
    'ccc7cccc7cce',
    'ecc4cccc4c..',
    '..ccccccff..',
    '..ff....11..',
    '..11........',
  ];
  static const Sprite _side = [
    '....99.99...',
    '..99999999..',
    '.9999999999.',
    '.9999988889.',
    '.999eeeeee..',
    '.999eee1ee..',
    '.999eee1ee..',
    '..99eeeee...',
    '..cc4444....',
    '.ccc7777e...',
    '.cc44444e...',
    '..c4444.....',
    '...ff.ff....',
    '...11.11....',
  ];
  static const Sprite _side2 = [
    '....99.99...',
    '..99999999..',
    '.9999999999.',
    '.9999988889.',
    '.999eeeeee..',
    '.999eee1ee..',
    '.999eee1ee..',
    '..99eeeee...',
    '..cc4444....',
    '.cce7777....',
    '.cce4444....',
    '..c4444.....',
    '..fff.ff....',
    '..11...11...',
  ];

  /// By direction (up, right, down, left) and step.
  static final List<List<Sprite>> hero = [
    [_up, _up2],
    const [_side, _side2],
    [_down, _down2],
    [flipped(_side), flipped(_side2)],
  ];
  static final Sprite wren = _down;

  // --- creatures -------------------------------------------------------------------
  static final Sprite _sprout = mirrored([
    '....8.',
    '..88..',
    '...999',
    '..9988',
    '.99888',
    '.98188',
    '.98188',
    '.99888',
    '..9999',
    '..f..f',
  ]);
  static final Sprite _wasp = mirrored([
    '44....',
    '.44..7',
    '..4477',
    '...711',
    '...777',
    '...711',
    '....77',
    '....1.',
  ]);
  static final Sprite _toad = mirrored([
    '.88...',
    '8448..',
    '8148.8',
    '888888',
    '988888',
    '988555',
    '998888',
    '99..88',
  ]);
  static final Sprite _puffcap = mirrored([
    '..5555',
    '.55455',
    '555555',
    '544555',
    '..eeee',
    '..e1ee',
    '..eeee',
    '..ee11',
    '...eee',
  ]);

  static final Sprite _mole = mirrored([
    '..ffff',
    '.fffff',
    '.f1fff',
    '.ffffd',
    'ffff11',
    'e.ffff',
    'ee.fff',
    '..ff..',
  ]);
  static final Sprite _boulderbug = mirrored([
    '..3333',
    '.33233',
    '.33333',
    '331433',
    '332333',
    '.33322',
    '..2222',
    '.1..1.',
  ]);
  static final Sprite _miner = mirrored([
    '..7777',
    '.77447',
    '.eeeee',
    '.e1eee',
    '.eeeee',
    '.33333',
    '333333',
    '.33333',
    '..11..',
  ]);
  static final Sprite _lamp = mirrored([
    '...777',
    '..7447',
    '..7447',
    '..7777',
    '...666',
    '..ffff',
    '..f1ff',
    '..ffff',
    '.ff.ff',
  ]);

  static final Sprite _slime = mirrored([
    '...aaa',
    '..aaaa',
    '.aa4aa',
    '.a11aa',
    'aaa1aa',
    'aaaaaa',
    'aaaaaa',
    '.bbbbb',
  ]);
  static final Sprite _crabling = mirrored([
    '.6..1.',
    '66..6.',
    '6.6666',
    '..6666',
    '.66616',
    '6.6666',
    '6..666',
    '..6..6',
  ]);
  static final Sprite _eel = mirrored(['...bbb', '..bbbb', '..b7bb', '..b1bb', '..bbbb', '...bb4', '..b.bb', '.bb..b']);
  static final Sprite _urn = mirrored([
    '..eeee',
    '...fff',
    '..eeee',
    '.ee1ee',
    'eee1ee',
    'eeeeee',
    'effeef',
    '.eeeee',
    '..eeee',
  ]);

  static final Sprite _book = mirrored([
    '555555',
    '544444',
    '541144',
    '544144',
    '544444',
    '554411',
    '.55555',
    '..f..f',
  ]);
  static final Sprite _shade = mirrored([
    '..cccc',
    '.ccccc',
    '.c1111',
    '.c1711',
    '.c1111',
    '.ccccc',
    'cccccc',
    'cc.ccc',
    'c...c.',
  ]);
  static final Sprite _librarian = mirrored([
    '..3333',
    '.33333',
    '.eeeee',
    '.4141e',
    '.eeeee',
    '.bbbbb',
    'bbb4bb',
    '.bbbbb',
    '..11..',
  ]);
  static final Sprite _candle = mirrored([
    '.....7',
    '....77',
    '....76',
    '...444',
    '...444',
    '..4144',
    '..4444',
    '..4411',
    '.33333',
  ]);

  static final Sprite _ram = mirrored([
    '.33...',
    '3.3444',
    '.34444',
    '.44144',
    '444444',
    '4444ee',
    '.44e1e',
    '..4eee',
    '..1..1',
  ]);
  static final Sprite _leafling = mirrored([
    '....6.',
    '..666.',
    '.66766',
    '666666',
    '661666',
    '.66666',
    '..6611',
    '...6..',
  ]);
  static final Sprite _kite = mirrored([
    '.....d',
    '...ddd',
    '..dddd',
    '.dd4dd',
    'ddd1dd',
    '.ddddd',
    '..ddd1',
    '....dd',
    '....4.',
  ]);
  static final Sprite _cloudling = mirrored([
    '...444',
    '.44444',
    '444444',
    '441444',
    '441444',
    '444433',
    '.33333',
    '...7..',
    '..77..',
  ]);

  static final Sprite _armor = mirrored([
    '....55',
    '..3333',
    '.33333',
    '.31111',
    '.31b11',
    '.33333',
    '2233.3',
    '223333',
    '.2.33.',
    '...11.',
  ]);
  static final Sprite _wraith = mirrored([
    '..2222',
    '.22222',
    '.21111',
    '.21511',
    '.22111',
    '.22222',
    '222222',
    '2.2222',
    '..2.22',
  ]);
  static final Sprite _shadow = mirrored([
    '...ccc',
    '..cccc',
    '.c55cc',
    '.cc5cc',
    'cccccc',
    'cc1111',
    'cccccc',
    '.cc.cc',
  ]);
  static final Sprite _hound = mirrored([
    '.2...2',
    '.22.22',
    '.22222',
    '.25222',
    '222222',
    '222211',
    '.22444',
    '..2222',
    '.2..2.',
  ]);

  static final List<List<Sprite>> beasts = [
    [_sprout, _wasp, _toad, _puffcap],
    [_mole, _boulderbug, _miner, _lamp],
    [_slime, _crabling, _eel, _urn],
    [_book, _shade, _librarian, _candle],
    [_ram, _leafling, _kite, _cloudling],
    [_armor, _wraith, _shadow, _hound],
  ];

  // --- bosses ----------------------------------------------------------------------
  static final Sprite thornroot = mirrored([
    '......d.....dd',
    '.....d7d...ddd',
    '......d..dddd4',
    '..9....dddd444',
    '.999..ddd44444',
    '9989.dd4488888',
    '.99..d48888888',
    '...9.d88888888',
    '..99.888448888',
    '.989.888418888',
    '9999888811888d',
    '.9..8888888888',
    '...98888888888',
    '..998888811111',
    '.9.9.888141414',
    '9..9.888811111',
    '..99..88888888',
    '.99..f.8888888',
    '99..ff..fff8ff',
    '...ff..ff..fff',
    '..ff..ff..ff.f',
    '.ff..ff..ff..f',
  ]);
  static final Sprite grumm = mirrored([
    '......33333333',
    '....3333333333',
    '...33323333333',
    '..333222333333',
    '..333333333222',
    '.3333333333333',
    '.333311113331.',
    '.3333177133333',
    '.3333177133333',
    '..333311333333',
    '33.33333333333',
    '333.3333222222',
    '3333.333244442',
    '33333.33222222',
    '33233.33333333',
    '33333..9933333',
    '33333.99993333',
    '.333.333993333',
    '..3..333333333',
    '.....3333..333',
    '....33333..333',
    '....22222..222',
  ]);
  static final Sprite tidecoil = mirrored([
    '...........aaa',
    '.........aaaaa',
    '....a...aaaaaa',
    '...aa..aaaaaaa',
    '..aaa.aaa44aaa',
    '..aaaaaaa41aaa',
    '..aaaaaaa11aaa',
    '...aaaaaaaaaaa',
    '....aaaaaaaaa1',
    '.....aaaaaaaaa',
    '.....aaa111111',
    '......aa141414',
    '......aaa11111',
    '.......aaaaaaa',
    '..bb....eeeeee',
    '.baab..aaeeeee',
    'baaaab.aaaaaaa',
    'baaaaabbaeeeee',
    '.baaaaaabbaaaa',
    '..bbaaaaaabbee',
    '....bbaaaaaabb',
    '......bbbbbbbb',
  ]);
  static final Sprite gloom = mirrored([
    '...........1.1',
    '.........1.111',
    '..........1111',
    '........111111',
    '......11111111',
    '....111111eeee',
    '.......1eeeeee',
    '.......1e11eee',
    '.......1e71eee',
    '.......1eeeeee',
    '........eeee55',
    '...cc....eeeee',
    '..cccc..cccccc',
    '.cccccccccc7cc',
    'cccc.ccccccccc',
    'ccc..cccc7cccc',
    'ee...ccccccccc',
    '7...cccccccccc',
    '4..ccccccc7ccc',
    '4..ccccccccccc',
    '..cccccccccccc',
    '.cc.ccc.ccc.cc',
  ]);
  static final Sprite vane = mirrored([
    '............77',
    '...........777',
    '..........7777',
    '.........33333',
    '........333333',
    '........311111',
    '.......3311771',
    '.......3311111',
    '........333333',
    '4........33333',
    '44...666666666',
    '444.6666677777',
    '4444.666666666',
    '34444.33333333',
    '334444.3333733',
    '.33444.3333333',
    '..3344.6666666',
    '...33..6666666',
    '.......333.333',
    '.......333.333',
    '......3333.333',
    '......2222.222',
  ]);
  static final Sprite king = mirrored([
    '....7.....7..7',
    '....77...77.77',
    '....7777777777',
    '....7757777577',
    '....2222222222',
    '....2111111111',
    '....21a1111111',
    '...221aa111111',
    '...2211111111.',
    '...222111aaaaa',
    '....2221111111',
    '..5522222.....',
    '.5555522222222',
    '55555552222772',
    '5555555222a22a',
    '55.555522222a2',
    '55.55555222222',
    '.5.55555222772',
    '...55555522222',
    '..555555552222',
    '..555555555555',
    '.5555555555555',
  ]);
  static final List<Sprite> bosses = [thornroot, grumm, tidecoil, gloom, vane, king];

  // --- things --------------------------------------------------------------------------
  static final Sprite pot = mirrored([
    '..ffff',
    '...eee',
    '..ffff',
    '.fefff',
    'ffefff',
    'fffeff',
    'ffffff',
    '.fffff',
    '..2222',
  ]);
  static final Sprite rock = mirrored([
    '...333',
    '..3343',
    '.33433',
    '333333',
    '331133',
    '333213',
    '333311',
    '333321',
    '222222',
    '.22222',
  ]);
  static final Sprite block = mirrored([
    '222222',
    '2eeeee',
    '2effff',
    '2efeee',
    '2efeff',
    '2efeff',
    '2efeee',
    '2effff',
    '2eeeee',
    '2fffff',
    '222222',
  ]);
  static const Sprite shard = [
    '....4...',
    '...4a...',
    '..4aab..',
    '.4aaaab.',
    '.aaaabb.',
    '..aabb..',
    '..abb...',
    '...b....',
  ];
  static const Sprite miniShard = ['..4...', '.4ab..', '4aaab.', 'aaabb.', '.abb..', '..b...'];
  static final Sprite miniShardGone = recolored(miniShard, '4ab', '211');
  static const Sprite key = ['.777....', '7...7...', '7...7777', '7...7.77', '.777..7.'];
  static const Sprite miniKey = ['.77...', '7..777', '7..7.7', '.77...'];
  static final Sprite shrine = mirrored([
    '....33',
    '...344',
    '...344',
    '...333',
    '....3b',
    '....3b',
    '....3b',
    '...333',
    '..3333',
    '.22222',
  ]);
  static final Sprite shrineOn = recolored(shrine, 'b4', '87');
  static final Sprite chest = mirrored([
    '.fffff',
    'ffeeee',
    'feffff',
    'feffff',
    '777777',
    'feff77',
    'feff71',
    'feffff',
    'ffffff',
  ]);
  static final Sprite stairs = mirrored([
    '222222',
    '233333',
    '233333',
    '222222',
    '2.2222',
    '2.2222',
    '2.1111',
    '2.1111',
    '2.1111',
    '2.0000',
    '2.0000',
  ]);
  static final Sprite post = mirrored(['...ff', '..fee', '...ff', '...ff', '...ff', '..ffe', '..fff', '.2222']);
  static final Sprite switchOff = mirrored(['...bb', '..bbb', '.bb4b', '.bbbb', '..bbb', '...bb', '..222', '.2222']);
  static final Sprite switchOn = recolored(switchOff, 'b', '7');
  static final Sprite orbOff = recolored(switchOff, 'b', 'c');
  static final Sprite orbOn = recolored(switchOff, 'b', 'd');
  static final Sprite torch = mirrored(['.....', '.....', '.....', '..333', '...ff', '...ff', '...ff', '..222']);
  static const Sprite flameA = ['..7..', '.77..', '.777.', '67776', '.666.'];
  static const Sprite flameB = ['..7..', '..77.', '.777.', '67776', '.666.'];
  static final Sprite bomb = mirrored([
    '....7',
    '....6',
    '..111',
    '.1112',
    '11142',
    '11111',
    '11111',
    '.1111',
    '..111',
  ]);
  static const Sprite _bent = ['.bbbb', '.b44b', '...bb', '....b', '....b'];

  /// Four pictures of its spin.
  static final List<Sprite> boomerang = [
    _bent,
    [..._bent.reversed],
    flipped([..._bent.reversed]),
    flipped(_bent),
  ];

  /// Tool pictures, in the order of the tools.
  static final List<Sprite> tools = [
    const ['.bbbbbb.', 'b4444444', 'bbbbbbb4', '......b4', '......b4', '......b4', '......bb', '........'],
    const ['.....77.', '....6..7', '..1111..', '.111111.', '11441111', '11411111', '.111111.', '..1111..'],
    const ['3..3....', '3..3....', '.33.....', '.33f....', '...ff...', '....ff..', '.....fff', '......ff'],
    const ['..3333..', '.3....3.', '.777777.', '.744447.', '.746647.', '.744447.', '.777777.', '..3333..'],
    const ['.ff.....', '.ff..44.', '.fff.444', '.fff444.', '.ffff4..', '.fffffff', '.fffffff', '.2222222'],
    const ['.....dd.', '....d44d', '....d44d', '.....dd.', '....f...', '...f....', '..f.....', '.f......'],
  ];

  // --- map scenery -----------------------------------------------------------------------
  static final Sprite oak = mirrored(['..999', '.9998', '99988', '99888', '99998', '.9999', '...ff', '...ff']);
  static final Sprite keep = mirrored(['3.3.3', '33333', '.3333', '.3313', '.3333', '.3311', '.3311']);
  static const Sprite boulder = ['..333..', '.33333.', '3343332', '3333322', '.22222.'];
  static const Sprite reed = ['.f.f.', 'ff.ff', '.8.8.', '.8.88', '88.8.'];
  static const Sprite books = ['55.bb', '55.bb', '557bb', '557bb', '557bb', 'fffff'];
  static const Sprite vaneSmall = ['..7..', '.777.', '..3..', '7.3.7', '77377', '..3..', '..3..'];
  static const Sprite grave = ['.333.', '33333', '32323', '33333', '32223', '33333'];
}
