import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/sprite_tools.dart';

abstract final class QuestSprites {
  static const Sprite icon = [
    '................',
    '..66......66....',
    '..6d6....6d6....',
    '..6666666666....',
    '.666666666666...',
    '.666166661666...',
    '.664166661466...',
    '.644446644446...',
    '..4444114444..7.',
    '...44444444..747',
    '..aaaaaaaaaa..7.',
    '..a66aaaa66a....',
    '88888888888888.8',
    '8898888988889888',
    'ffffffffffffffff',
    'ff2fffff2ffff2ff',
  ];

  // --- Dot the fox -----------------------------------------------------------
  static const List<String> _head = [
    '....6....6..',
    '....66..66..',
    '....666666..',
    '...66666666.',
    '...66616616.',
    '...66616616.',
    '...66444411.',
  ];
  static const Sprite _stand = [
    ..._head,
    '...aaaaaa...',
    '6..aa6666...',
    '66.666446...',
    '466666446...',
    '.4666666....',
    '...66.66....',
    '...11.11....',
  ];
  static const Sprite _run1 = [
    ..._head,
    '.a.aaaaaa...',
    'a..6a6666...',
    '6..666446...',
    '6666666461..',
    '466666666...',
    '..66...66...',
    '.11.....11..',
  ];
  static const Sprite _run2 = [
    ..._head,
    '...aaaaaa...',
    '.aa6a6666...',
    '6..666446...',
    '466666446...',
    '.4666666....',
    '....666.....',
    '....111.....',
  ];
  static const Sprite _jump = [
    ..._head,
    'a..aaaaaa.6.',
    '.aa6a66666..',
    '...666446...',
    '66.666446...',
    '4666666666..',
    '.4.66...11..',
    '..11........',
  ];

  static Sprite _tall(Sprite s) => [...s.take(9), s[9], s[9], ...s.skip(10).take(1), s[10], ...s.skip(11)];
  static Sprite _glow(Sprite s) => recolored(s, 'a6', '7e');

  /// Frames per power: stand, two running steps, jump.
  static final List<List<Facing>> hero = [
    [
      for (final s in const [_stand, _run1, _run2, _jump]) Facing(s),
    ],
    [
      for (final s in const [_stand, _run1, _run2, _jump]) Facing(_tall(s)),
    ],
    [
      for (final s in const [_stand, _run1, _run2, _jump]) Facing(_glow(_tall(s))),
    ],
  ];
  static const Sprite dot = _stand;

  // --- creatures, five wide and mirrored where it helps ------------------------
  static final Sprite _snail = [
    '...dddd.....',
    '..dd44dd....',
    '.dd4dd4d..8.',
    '.dd4d44d.8.8',
    '.ddd44dd.881',
    '..dddddd8888',
    '..88888888..',
    '.88888888...',
  ];
  static final Sprite _bee = [
    '...44.44....',
    '..4444444...',
    '...44.44....',
    '..77177177..',
    '.7771771777.',
    '17771771717.',
    '.7771771777.',
    '..77177177..',
  ];
  static final Sprite _frog = mirrored([
    '.99...',
    '.919..',
    '.99999',
    '999999',
    '991999',
    '999111',
    '.99999',
    '99..99',
  ]);
  static final Sprite _thistle = mirrored([
    '..d.dd',
    '..dddd',
    '...ddd',
    '..8888',
    '.88181',
    '.88888',
    '..8811',
    '...888',
    '.8.888',
    '8888..',
  ]);

  static final Sprite _beetle = mirrored([
    '..1...',
    '...1..',
    '..bbbb',
    '.bbb4b',
    '.bbbbb',
    '.bb1bb',
    '1.bbbb',
    '.1.1.1',
  ]);
  static final Sprite _bat = mirrored(['c....c', 'cc..cc', 'ccccc5', '.ccccc', '...ccc', '....4c', '.....c']);
  static final Sprite _urchin = mirrored([
    '..3..3',
    '3..3.c',
    '.3cccc',
    '..c4cc',
    '3ccccc',
    '..cccc',
    '.3cc11',
    '3..ccc',
  ]);
  static final Sprite _crystal = mirrored([
    '.....4',
    '....4a',
    '...4aa',
    '..a1aa',
    '..aaaa',
    '.aaa11',
    '.aaaaa',
    '.bbbbb',
    '222222',
  ]);

  static final Sprite _scarab = mirrored([
    '...666',
    '..6676',
    '.66676',
    '.66676',
    '.61666',
    '.11666',
    '1..111',
    '.1..1.',
  ]);
  static final Sprite _vulture = mirrored([
    'f.....',
    'ff....',
    'fff..e',
    '.fffee',
    '..ff1e',
    '...ffe',
    '....f7',
    '....7.',
  ]);
  static final Sprite _cactus = mirrored([
    '....d8',
    '...888',
    '8..848',
    '8.8818',
    '888888',
    '..8811',
    '..8848',
    '..8888',
    '.eeeee',
  ]);
  static final Sprite _burrow = mirrored([
    '..eeee',
    '.eefee',
    '.e1eee',
    'eeeeee',
    'ee1111',
    'eeeeee',
    'effeff',
    '.ff.ff',
  ]);

  static final Sprite _penguin = mirrored([
    '...111',
    '..1111',
    '..1441',
    '.11414',
    '.11467',
    '111444',
    '1.1444',
    '..1444',
    '..66..',
  ]);
  static final Sprite _owl = mirrored([
    '.4..44',
    '.44444',
    '447714',
    '447117',
    '.44446',
    '443444',
    '434444',
    '.4444.',
    '..6...',
  ]);
  static final Sprite _snowball = mirrored([
    '..4444',
    '.44444',
    '444a44',
    '441444',
    '4444a4',
    '444411',
    'a44444',
    '.aaaaa',
  ]);
  static final Sprite _icer = mirrored([
    '.....4',
    '..bbbb',
    '.bbbbb',
    '.b1b44',
    '.bbbbb',
    '..bb66',
    '.4bbbb',
    '44bbbb',
    '.44444',
  ]);

  static final Sprite _gearling = mirrored([
    '..3..3',
    '.33333',
    '.33222',
    '332414',
    '332222',
    '.33233',
    '.33333',
    '..3..3',
  ]);
  static final Sprite _drone = mirrored([
    '444...',
    '..3...',
    '..3333',
    '.33555',
    '.35545',
    '.33555',
    '..3333',
    '...7..',
  ]);
  static final Sprite _springbot = mirrored([
    '...333',
    '..3444',
    '..3414',
    '..3333',
    '...22.',
    '..22..',
    '...22.',
    '..3333',
  ]);
  static final Sprite _cannon = mirrored([
    '...111',
    '..1222',
    '.12222',
    '.12111',
    '.12222',
    '.12242',
    '..1222',
    '.fffff',
    'ff..ff',
  ]);

  static final Sprite _inkling = recolored(
    mirrored(['....11', '..1111', '.11111', '.14411', '.14111', '111111', '111ccc', '11.11.']),
    '1c',
    'b1',
  );
  static final Sprite _ghost = mirrored([
    '..cccc',
    '.ccccc',
    '.c44cc',
    '.c14cc',
    '.ccccc',
    '.ccc11',
    '.ccccc',
    '.cc.cc',
    '.c...c',
  ]);
  static final Sprite _knight = mirrored([
    '....55',
    '..3333',
    '.33333',
    '.31111',
    '.31444',
    '.33333',
    '333233',
    '3.3233',
    '..11..',
  ]);
  static final Sprite _quill = mirrored([
    '.....4',
    '....44',
    '...4b4',
    '..44b4',
    '..4414',
    '...444',
    '..1111',
    '.11111',
    '.11111',
  ]);

  /// By world and type.
  static final List<List<Facing>> foes = [
    for (final row in [
      [_snail, _bee, _frog, _thistle],
      [_beetle, _bat, _urchin, _crystal],
      [_scarab, _vulture, _cactus, _burrow],
      [_penguin, _owl, _snowball, _icer],
      [_gearling, _drone, _springbot, _cannon],
      [_inkling, _ghost, _knight, _quill],
    ])
      [for (final s in row) Facing(s)],
  ];

  // --- bosses, 28x26 ---------------------------------------------------------
  static final Sprite boar = mirrored([
    '..............',
    '..99..........',
    '..999...9..99.',
    '...9999999999.',
    '..999fffff99ff',
    '.ff9ffffffffff',
    '.fffffffffffff',
    'fffff44fffffff',
    'fffff41fffffff',
    'fffff11fffeeee',
    'ffffffffeeeeee',
    'fffffffeeddddd',
    '.f4ffffeedd1dd',
    '.f44fffeeddddd',
    '..444ffeeeeeee',
    '..f44ffffeeeee',
    '.ffffff1111111',
    'fffffffffeeeee',
    'fff8ffffffffff',
    'ff888fffffffff',
    'fff8ffffffffff',
    '.fffffffffffff',
    '..ffff....ffff',
    '..ffff....ffff',
    '..1111....1111',
  ]);
  static final Sprite crab = mirrored([
    '...........4..',
    '..55......44a.',
    '.555.5...4aa4a',
    '555..55.44a4aa',
    '555.555.4aa4aa',
    '55555554aa4aaa',
    '.55555.4a4aaaa',
    '..555.4aa4aaaa',
    '...5.55555555.',
    '...5555555555d',
    '..555544555555',
    '..555541555555',
    '.5555511555555',
    '.5555555555555',
    '.55d5555551111',
    '..5dd555554141',
    '..555555555111',
    '...55555555555',
    '..5.5555dddddd',
    '.55..555555555',
    '55.55.55555555',
    '5.55...5..5...',
    '5.5...55..5...',
    '..5...5..55...',
  ]);
  static final Sprite scarab = mirrored([
    '..........1..1',
    '..........1.11',
    '.........11111',
    '.......1166666',
    '......16667766',
    '.....166677666',
    '....1666776661',
    '...16667766661',
    '...16677666661',
    '..166677666661',
    '..166776666661',
    '..166766666661',
    '1.166666666661',
    '11.16666666661',
    '..1.1111111111',
    '..1eeee44eeeee',
    '.11eeee41eeeee',
    '11.eeee11eeeee',
    '1..eeeeeeeeee1',
    '...1eeeee11111',
    '..11.eeeeeeeee',
    '.11..1111..111',
    '11..11.11.....',
    '1...1...1.....',
  ]);
  static final Sprite walrus = mirrored([
    '........444444',
    '......44444444',
    '.....444bbbbbb',
    '.....44bbbbbbb',
    '....44bbbbbbbb',
    '....4bbb44bbbb',
    '...44bbb41bbbb',
    '...4bbbb11bb11',
    '...4bbbbbbb111',
    '..44bbbb444444',
    '..4bbbb4444444',
    '..4bbb44444411',
    '.44bbb44444444',
    '.4bbbbb44e4444',
    '.4bbbbbbb4e4bb',
    '4bbbbbbbb4e4bb',
    '4bbbbbbbb4e4bb',
    'bbbbbbbbbb4bbb',
    'bbbb33bbbb4bbb',
    'bbb3333bbbbbbb',
    'bb333333bbbbbb',
    'bb33333bbbbbbb',
    '.bbbbbbbbbbbbb',
    '..222bbbb22222',
  ]);
  static final Sprite condor = mirrored([
    '...........777',
    '..........1111',
    '.........11111',
    '2.......111441',
    '22......114411',
    '222.....114166',
    '2222....111666',
    '22222...111166',
    '222222..444446',
    '2222222.444444',
    '22222222244444',
    '32222222222444',
    '33222222222222',
    '.3322222222322',
    '.3332222223222',
    '..333222222232',
    '..3.3322222222',
    '....3.32222322',
    '.......3222222',
    '........222222',
    '.........22222',
    '.........66.33',
    '........666..3',
    '........6.6..3',
  ]);
  static final Sprite blot = recolored(
    mirrored([
      '..........7..7',
      '..........7777',
      '.........77577',
      '........777777',
      '......11111111',
      '....1111111111',
      '...11111111111',
      '..111111111111',
      '..114444111111',
      '.1114554411111',
      '.1111455411111',
      '.1111144411111',
      '11111111111111',
      '11111111111111',
      '1111c111111111',
      '111cc4c4c4c4c4',
      '1111c444444444',
      '11111c4c4c4c4c',
      '11111111111111',
      '.1111111111111',
      '11111111111111',
      '11111.11111111',
      '111.11.111.111',
      '.1...1..1...11',
    ]),
    '1c',
    'c2',
  );
  static final List<Sprite> bosses = [boar, crab, scarab, walrus, condor, blot];

  // --- things ------------------------------------------------------------------
  static const Sprite coin = ['..77..', '.7447.', '747767', '747767', '747767', '747767', '.7667.', '..66..'];
  static const Sprite coinThin = ['..7...', '..47..', '..47..', '..47..', '..47..', '..47..', '..47..', '..6...'];
  static const Sprite starCoin = [
    '...7777...',
    '.77777777.',
    '.77747777.',
    '7774447777',
    '7444444477',
    '7744444777',
    '7744744777',
    '.74777476.',
    '.77777766.',
    '...6666...',
  ];
  static const Sprite apple = [
    '....98....',
    '...988....',
    '.66677666.',
    '6664777666',
    '6647777666',
    '6677777666',
    '6677776666',
    '.66666665.',
    '..665665..',
  ];
  static const Sprite bloom = [
    '...4774...',
    '.77.77.77.',
    '.77477477.',
    '..777777..',
    '4777dd7774',
    '..77dd77..',
    '.77477477.',
    '.77.88.77.',
    '....88....',
    '..98889...',
  ];
  static const Sprite spring = [
    '333333333333',
    '.2222222222.',
    '..55....55..',
    '....5555....',
    '..55....55..',
    '.2222222222.',
  ];
  static const Sprite sign = [
    'f.....',
    'f6666.',
    'f66666',
    'f6666.',
    'f.....',
    'f.....',
    'f.....',
    'f.....',
    'f.....',
    'f.....',
  ];
  static final Sprite signOn = recolored(sign, '6', '8');
  static const Sprite bell = [
    '.....77.....',
    '....7777....',
    '...777777...',
    '..77477777..',
    '..74777777..',
    '..74777776..',
    '..74777776..',
    '.7747777766.',
    '777777776666',
    '666666666666',
    '....1111....',
    '.....11.....',
  ];
  static const Sprite miniStar = ['..77..', '.7447.', '744447', '774477', '.7777.', '..66..'];
  static final Sprite miniStarGone = recolored(miniStar, '467', '122');
  static const Sprite spark = ['..77..', '.7447.', '744447', '744447', '.7447.', '..77..'];
  static const Sprite dizzy = ['.7.', '747', '.7.'];

  // --- map scenery ---------------------------------------------------------------
  static final Sprite tree = mirrored(['...99', '..998', '.9988', '.9888', '.9988', '..999', '....f', '....f']);
  static const Sprite flower = ['.d.d.', 'dd7dd', '.d8d.', '..8..'];
  static const Sprite gem = ['..4..', '.4aa.', '4aaab', 'aaabb', '.abb.'];
  static const Sprite rock = ['..33..', '.3333.', '333332', '333322', '.2222.'];
  static final Sprite palm = mirrored(['99..9', '.9999', '99.9f', '9...f', '....f', '....f', '....f']);
  static final Sprite pyramid = mirrored(['....e', '...ee', '..eee', '.eeef', 'eeeff']);
  static final Sprite pine = mirrored(['....4', '...44', '..499', '...99', '..999', '.4999', '....f']);
  static const Sprite snowman = ['.444.', '.414.', '.446.', '44444', '44444', '.444.'];
  static const Sprite cloud = ['...444....', '.4444444..', '4444444444', '.33333333.'];
  static final Sprite gear = mirrored(['..3.3', '.3333', '33322', '.3322', '33322', '.3333', '..3.3']);
  static final Sprite tower = mirrored(['2.2.2', '22222', '.2222', '.2272', '.2222', '.2222', '22211']);
  static const Sprite puddle = ['..1111..', '.111111.', '11111c11', '.111111.'];
}
