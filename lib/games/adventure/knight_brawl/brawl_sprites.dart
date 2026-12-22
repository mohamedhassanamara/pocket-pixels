import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/sprite_tools.dart';

/// How a fighter is put together: a head and a body as pictures, arms and legs
/// drawn in the pose of the moment.
class FighterLook {
  FighterLook(
    Sprite head,
    this.torso, {
    required this.sleeve,
    required this.hand,
    required this.leg,
    required this.boot,
    this.unit = 2,
  }) : head = Facing(head);

  final Facing head;
  final Sprite torso;

  /// Palette indices.
  final int sleeve;
  final int hand;
  final int leg;
  final int boot;

  /// Size of a sprite pixel.
  final double unit;
}

abstract final class BrawlSprites {
  static const Sprite icon = [
    '.....555........',
    '....5555........',
    '....333333......',
    '...33444433.....',
    '...34444443.....',
    '...31111113..77.',
    '...31411413.7777',
    '...33333333.7777',
    '....333333..7777',
    '..bb777777b..77.',
    '.bbb7bb7bbbeeff.',
    '.bb.7bb7bb.eeff.',
    '.ee.777777...ff.',
    '....333333......',
    '....33..33......',
    '....22..22......',
  ];

  // --- heads, looking right, ten wide ----------------------------------------------
  static const Sprite pom = [
    '...555....',
    '..5555....',
    '..333333..',
    '.33444433.',
    '.34444444.',
    '.31111111.',
    '.31141141.',
    '.33333333.',
    '..333333..',
  ];
  static const Sprite petra = [
    '..777777..',
    '.7ff7fff7.',
    '.fffffff..',
    '.ffeeeee..',
    '.ffe1ee1..',
    '.ffeeeeee.',
    '.f.eeeee..',
    '.f.eddde..',
    '...eeee...',
  ];

  static const Sprite _lad = [
    '..ffff....',
    '.ffffff...',
    '.ffeeeee..',
    '.feeeeee..',
    '..ee1ee1..',
    '..eeeeeee.',
    '..eeddee..',
    '...eeee...',
  ];
  static const Sprite _cheese = [
    '....77....',
    '...7777...',
    '..777677..',
    '.7767777..',
    '.7771771..',
    '.77777777.',
    '.7677117..',
    '..777777..',
  ];
  static const Sprite _cook = [
    '..4444....',
    '.444444...',
    '.4444444..',
    '..44444...',
    '..eeeeee..',
    '..ee1ee1..',
    '..eefffff.',
    '...eeee...',
  ];
  static const Sprite _butcher = [
    '...ffff...',
    '..eeeeee..',
    '.eeeeeeee.',
    '.ee11e11e.',
    '.eee1ee1e.',
    '.eeefffff.',
    '.eeff44ff.',
    '..eeffff..',
  ];

  static const Sprite _deck = [
    '..bbbbb...',
    '.bbbbbbb..',
    '.44444444.',
    '..eeeeee..',
    '..ee1ee1..',
    '..eeeeeee.',
    '..ee11ee..',
    '...eeee...',
  ];
  static const Sprite _fishman = [
    '...aaa....',
    '..aaaaaa..',
    '.aaaa44aa.',
    '.aaaa41aa.',
    '.aaaaaaaaa',
    '.aaaaaa55.',
    '..aaaaa55.',
    '...aaaa...',
  ];
  static const Sprite _gullman = [
    '..4444....',
    '.444444...',
    '.4444144..',
    '.44444466.',
    '.444446666',
    '.4444466..',
    '..44444...',
    '...444....',
  ];
  static const Sprite _walrus = [
    '..22222...',
    '.fffffff..',
    '.ffffffff.',
    '.ff1fff1f.',
    '.fffeeeee.',
    '.ffeeeeeee',
    '.fffe4e4..',
    '..ff.4.4..',
  ];

  static const Sprite _frog = [
    '..88..88..',
    '.8448.844.',
    '.8418.814.',
    '.88888888.',
    '888888888.',
    '.85555555.',
    '.98888888.',
    '..999999..',
  ];
  static const Sprite _mush = [
    '..55555...',
    '.5455554..',
    '555554555.',
    '554555555.',
    '..eeeeee..',
    '..e1ee1e..',
    '..eeeeee..',
    '...eeee...',
  ];
  static const Sprite _hare = [
    '..4..4....',
    '..4d.4d...',
    '..44.44...',
    '..44444...',
    '.4444444..',
    '.444144144',
    '.44444d44.',
    '..44444...',
  ];
  static const Sprite _stump = [
    '.f.ff.f...',
    '.ffffffff.',
    '.fefffeff.',
    '.f11ff11f.',
    '.f17ff17f.',
    '.ffffffff.',
    '.ff1111ff.',
    '.fffffff..',
  ];

  static const Sprite _skier = [
    '...55.....',
    '..5555....',
    '.bb5555b..',
    '.bbbbbbb..',
    '..e44444..',
    '..e11411..',
    '..eeeeee..',
    '...eeee...',
  ];
  static const Sprite _penguin = [
    '..11111...',
    '.1111111..',
    '.1144144..',
    '.1141141..',
    '.11446666.',
    '.1144466..',
    '.1144444..',
    '..11444...',
  ];
  static const Sprite _snowman = [
    '...2222...',
    '..222222..',
    '...4444...',
    '..444444..',
    '.44414414.',
    '.44446666.',
    '.44444444.',
    '..441411..',
  ];
  static const Sprite _mammoth = [
    '..ffffff..',
    '.ffffffff.',
    '.ff1ff1ff.',
    '.ffffffff.',
    'fffffeeff.',
    '.ff4feef4.',
    '..f4.ee.44',
    '.....e....',
  ];

  static const Sprite _clown = [
    '.66....66.',
    '666444466.',
    '66444444..',
    '.4441441..',
    '.44b4b45..',
    '.4444555..',
    '.4455554..',
    '..44444...',
  ];
  static const Sprite _acrobat = [
    '...cc.....',
    '..cccccc..',
    '.cccccccc.',
    '..eeeeee..',
    '..ccccccc.',
    '..c4cc4c..',
    '..eeeeee..',
    '...eeee...',
  ];
  static const Sprite _juggler = [
    '.7..6..7..',
    '.77766777.',
    '.77666677.',
    '..eeeeee..',
    '..e1ee1e..',
    '..eeeeee..',
    '..ed55de..',
    '...eeee...',
  ];
  static const Sprite _strong = [
    '..1111....',
    '.1eeeee...',
    '.eeeeeee..',
    '.ee1ee1e..',
    '.eeeeeeee.',
    '.e111111..',
    '.1eeeee1..',
    '..eeeee...',
  ];

  static const Sprite _guardman = [
    '...5......',
    '..3335....',
    '.3333333..',
    '.33333333.',
    '.31111111.',
    '.31711711.',
    '.33333333.',
    '..33333...',
  ];
  static const Sprite _pikeman = [
    '....3.....',
    '...333....',
    '..33333...',
    '.33333333.',
    '.3eeeeee..',
    '.3e1ee1e..',
    '.33eeee3..',
    '..33333...',
  ];
  static const Sprite _page = [
    '..88888...',
    '.8888888..',
    '.88888877.',
    '..ffeeee..',
    '..fe1ee1..',
    '..feeeee..',
    '..eeddee..',
    '...eeee...',
  ];
  static const Sprite _jailer = [
    '..222222..',
    '.22222222.',
    '.22222222.',
    '.22ee2ee2.',
    '.22e12e12.',
    '.22222222.',
    '.22222222.',
    '..222222..',
  ];

  // --- bodies, eight wide ----------------------------------------------------------------
  static const Sprite _armor = ['.bb77bb.', 'bbb77bbb', 'bb7777bb', 'bbb77bbb', '.bb77bb.', '.ffffff.', '.333333.'];
  static const Sprite _shirt = ['.555555.', '55555555', '55555555', '55555555', '.555555.', '.111111.', '.222222.'];
  static const Sprite _apron = ['.444444.', '44ffff44', '4ffffff4', '4ffffff4', '.ffffff.', '.ff66ff.', '.ffffff.'];
  static const Sprite _smith = ['.555555.', '5ffffff5', '5ffffff5', '5ff77ff5', '.ffffff.', '.ffffff.', '.ffffff.'];
  static const Sprite _stripes = ['.444444.', 'bbbbbbbb', '44444444', 'bbbbbbbb', '.444444.', '.111111.', '.222222.'];

  static FighterLook _look(Sprite head, Sprite torso, String sleeveHandLegBoot, [double unit = 2]) {
    final c = [for (final d in sleeveHandLegBoot.split('')) int.parse(d, radix: 16)];
    return FighterLook(head, torso, sleeve: c[0], hand: c[1], leg: c[2], boot: c[3], unit: unit);
  }

  static final List<FighterLook> heroes = [_look(pom, _armor, '34b1'), _look(petra, _smith, '5e2f')];

  static final List<List<FighterLook>> foes = [
    [
      _look(_lad, recolored(_shirt, '5', '8'), '8eff'),
      _look(_cheese, recolored(_shirt, '5', '6'), '674f'),
      _look(_cook, _apron, '4e21'),
      _look(_butcher, recolored(_apron, '6', '5'), 'ee21', 2.5),
    ],
    [
      _look(_deck, _stripes, '4e21'),
      _look(_fishman, recolored(_shirt, '5', 'b'), 'aaaa'),
      _look(_gullman, recolored(_shirt, '5', '7'), '4466'),
      _look(_walrus, recolored(_stripes, 'b', '5'), 'ff21', 2.5),
    ],
    [
      _look(_frog, recolored(_shirt, '5', '9'), '8899'),
      _look(_mush, recolored(_shirt, '5', 'e'), 'eeff'),
      _look(_hare, recolored(_shirt, '5', 'c'), '444d'),
      _look(_stump, recolored(_shirt, '512', 'f9f'), 'ffff', 2.5),
    ],
    [
      _look(_skier, recolored(_shirt, '5', 'b'), 'b524'),
      _look(_penguin, recolored(_shirt, '512', '411'), '1166'),
      _look(_snowman, recolored(_shirt, '512', '4c4'), '4444'),
      _look(_mammoth, recolored(_shirt, '512', 'f7f'), 'ffff', 2.5),
    ],
    [
      _look(_clown, recolored(_shirt, '5', 'd'), '7455'),
      _look(_acrobat, recolored(_shirt, '5', 'c'), 'eecc'),
      _look(_juggler, recolored(_shirt, '5', '7'), '6ebb'),
      _look(_strong, recolored(_shirt, '5', '1'), 'ee1f', 2.5),
    ],
    [
      _look(_guardman, recolored(_armor, 'b7', '35'), '3322'),
      _look(_pikeman, recolored(_armor, 'b7', '58'), '5333'),
      _look(_page, recolored(_shirt, '5', '8'), '8e97'),
      _look(_jailer, recolored(_shirt, '5', '2'), 'ee21', 2.5),
    ],
  ];

  // --- bosses, built the same way, bigger ------------------------------------------------------
  static const Sprite _bun = [
    '...ffff....',
    '.ffffffff..',
    'fffefffeff.',
    'ffffffffff.',
    '.eeeeeeee..',
    '.ee1eee1e..',
    '.eeeeeeeee.',
    '.e4444444e.',
    '..e44444e..',
    '...eeeee...',
  ];
  static const Sprite _kipper = [
    '..2222222..',
    '.222272222.',
    '22222222222',
    '..eeeeeee..',
    '..e1ee222..',
    '..eeee222e.',
    '..eeeeeeee.',
    '..6666666..',
    '..66616666.',
    '...66666...',
  ];
  static const Sprite _moss = [
    '.9.9..9.9..',
    '.99999999..',
    '99899989999',
    '9ffffffff9.',
    '.ff7fff7f..',
    '.ff1fff1ff.',
    '.fffffffff.',
    '.99f444f99.',
    '..9999999..',
    '...99.99...',
  ];
  static const Sprite _frosta = [
    '..4444444..',
    '.444444444.',
    '444444444a.',
    '44bbbbbbb..',
    '44b4bb4bb..',
    '44b1bb1bb..',
    '444bbbbbb..',
    '4444b444b..',
    '.44bbbbb4..',
    '..4444444..',
  ];
  static const Sprite _rondo = [
    '...11111...',
    '...11111...',
    '...15551...',
    '.111111111.',
    '..eeeeeee..',
    '..e1eee1e..',
    '..eeeeeeee.',
    '.11.111.11.',
    '...eedee...',
    '...eeeee...',
  ];
  static const Sprite _vinegar = [
    '.7..7..7...',
    '.7777777...',
    '.7575757...',
    '..ccccccc..',
    '.cc1ccc1c..',
    '.ccccccccc.',
    '.cccccccc..',
    '..cc44444..',
    '..ccccccc..',
    '...ccccc...',
  ];

  static final List<Sprite> bossHeads = [_bun, _kipper, _moss, _frosta, _rondo, _vinegar];
  static final List<FighterLook> bosses = [
    _look(_bun, recolored(_apron, 'f6', '45'), '4eff', 3),
    _look(_kipper, recolored(_shirt, '5', 'b'), 'be2f', 3),
    _look(_moss, recolored(_shirt, '512', 'f89'), 'ff9f', 3),
    _look(_frosta, recolored(_shirt, '512', '4a4'), '4bb4', 3),
    _look(_rondo, recolored(_armor, 'b7', '57'), '5441', 3),
    _look(_vinegar, recolored(_armor, 'b7f', '8c7'), '9c92', 3),
  ];

  /// Head and body as one picture, for talks and the gallery.
  static Sprite bust(Sprite head, Sprite torso) {
    final w = head.first.length;
    final pad = (w - 8) ~/ 2;
    return [...head, for (final r in torso.take(6)) '${'.' * pad}$r${'.' * (w - 8 - pad)}'];
  }

  static final List<Sprite> bossBusts = [for (var i = 0; i < 6; i++) bust(bossHeads[i], bosses[i].torso)];
  static final Sprite pomBust = [...bust(pom, _armor), '..bb..bb..', '..11..11..'];
  static final Sprite petraBust = [...bust(heroes[1].head.right, _smith), '..22..22..', '..ff..ff..'];

  // --- things ---------------------------------------------------------------------------------
  static final Sprite crate = mirrored([
    'ffffff',
    'feeeee',
    'fefeee',
    'feefee',
    'feeefe',
    'feeeef',
    'feeefe',
    'feefee',
    'fefeee',
    'feeeee',
    'ffffff',
  ]);
  static final Sprite barrel = mirrored([
    '..ffff',
    '.ffeef',
    '222222',
    'ffeeff',
    'ffeeff',
    'ffeeff',
    'ffeeff',
    '222222',
    '.ffeef',
    '..ffff',
  ]);
  static const Sprite apple = ['....8..', '...f8..', '.55f55.', '5455555', '5555555', '5555555', '.55555.', '..5.5..'];
  static const Sprite meal = [
    '...4..4...',
    '....4..4..',
    '..ffff....',
    '.ffeffff..',
    'fffffeffee',
    'ffffffffee',
    '.ffffff...',
    '4444444444',
    '.44444444.',
  ];
  static const Sprite page = [
    '.eeeeee.',
    'eeeeeeee',
    'e5555eee',
    'eeeeeeee',
    'effffffe',
    'eeeeeeee',
    'efffeeee',
    'eeeeeeee',
    '.eeeeee.',
  ];
  static const Sprite miniPage = ['eeeee.', 'e55eee', 'eeeeee', 'effffe', 'eeeeee', 'efffee', 'eeeeee'];
  static final Sprite miniPageGone = recolored(miniPage, 'e5f', '211');

  /// What each area throws.
  static const List<Sprite> missiles = [
    ['.555.', '55485', '55555', '.555.'],
    ['..aa..a', '.aaaaaa', 'a1aaaaa', '.aaaaaa', '..aa..a'],
    ['.ff.', 'ffff', '.ff.', '.ee.'],
    ['.444.', '44444', '44444', '.444.'],
    ['.7.6.', '77766', '.5b5.', '55bbb', '.5.b.'],
    ['.88.', '8558', '8558', '.88.'],
  ];

  // --- the streets --------------------------------------------------------------------------------
  static final Sprite house = mirrored([
    '......5',
    '....555',
    '..55555',
    '5555555',
    '4444444',
    '4bb4444',
    '4bb4fff',
    '4444f7f',
    '4444fff',
    '4444fff',
  ]);
  static final Sprite stall = mirrored([
    '5544554',
    '5544554',
    '4455445',
    '.f.....',
    '.f.....',
    '.f86756',
    '.feeeee',
    '.feeeee',
  ]);
  static const Sprite ship = [
    '.......f........',
    '.......f444.....',
    '.......f44444...',
    '.......f4444....',
    '.......f444.....',
    'ff.....f.....fff',
    '.ffffffffffffff.',
    '..ffeffeffefff..',
    '...ffffffffff...',
  ];
  static final Sprite net = mirrored(['f.....', 'f3.3.3', 'f.3.3.', 'f3.3.3', 'f.3.3.', 'f3.3.3', 'f.....', 'f.....']);
  static final Sprite tree = mirrored([
    '...999',
    '.99989',
    '999899',
    '998999',
    '.99999',
    '...9ff',
    '....ff',
    '....ff',
    '...fff',
  ]);
  static final Sprite toadstool = mirrored(['..555', '.5545', '55555', '...ee', '...ee']);
  static final Sprite pine = mirrored([
    '.....4',
    '....44',
    '...499',
    '..4999',
    '...444',
    '..4499',
    '.49999',
    '499999',
    '....ff',
    '....ff',
  ]);
  static final Sprite tent = mirrored([
    '......7',
    '.....55',
    '....554',
    '...5544',
    '..55445',
    '.554455',
    '5544555',
    '4444444',
    '5544411',
    '5544111',
    '5544111',
  ]);
  static final Sprite ring = mirrored([
    '..777',
    '.7...',
    '7....',
    '7....',
    '7....',
    '.7...',
    '..777',
    '....f',
    '....f',
  ]);
  static final Sprite tower = mirrored([
    '2.2.22',
    '222222',
    '.22222',
    '.22772',
    '.22772',
    '.22222',
    '.22222',
    '.22222',
    '.22211',
    '.22211',
  ]);
  static final Sprite banner = mirrored(['77777', '88888', '88c88', '8ccc8', '88c88', '88888', '8888.', '88...']);
}
