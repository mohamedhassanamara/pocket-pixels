import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// Shared UI glyphs. Hex digit = palette index, `.` = transparent.
abstract final class Sprites {
  /// The app icon; `tool/make_icon.py` renders the same grid to PNG.
  static const Sprite appIcon = [
    '................',
    '...bbbbbbbbbb...',
    '..bbbbbbbbbbbb..',
    '..bb00000000bb..',
    '..bb0a0000c0bb..',
    '..bb0aa00cc0bb..',
    '..bb00077000bb..',
    '..bb00777700bb..',
    '..bb00000000bb..',
    '..bbbbbbbbbbbb..',
    '..bb4bbbbbb5bb..',
    '..b444bbbb5b5b..',
    '..bb4bbbbbb5bb..',
    '..bbbbbbbbbbbb..',
    '...bbbbbbbbbb...',
    '................',
  ];

  static const Sprite heart = ['.55.55.', '5445555', '5455555', '.55555.', '..555..', '...5...'];

  static const Sprite star = [
    '....7....',
    '....7....',
    '...777...',
    '777747777',
    '.7777777.',
    '..77777..',
    '..77.77..',
    '.77...77.',
    '.7.....7.',
  ];

  static const Sprite starEmpty = [
    '....2....',
    '....2....',
    '...222...',
    '222222222',
    '.2222222.',
    '..22222..',
    '..22.22..',
    '.22...22.',
    '.2.....2.',
  ];

  static const Sprite coin = ['.7777.', '774477', '774767', '774767', '776667', '.7777.'];

  static const Sprite flame = ['...6...', '..66...', '..666..', '.66766.', '.67776.', '6677766', '.67776.', '..666..'];

  static const Sprite flameOff = [
    '...2...',
    '..22...',
    '..222..',
    '.22322.',
    '.23332.',
    '2233322',
    '.23332.',
    '..222..',
  ];

  static const Sprite snowflake = ['...a...', '.a.a.a.', '..aaa..', 'aaa4aaa', '..aaa..', '.a.a.a.', '...a...'];

  static const Sprite lock = ['..333..', '.3...3.', '.3...3.', '7777777', '7766677', '7776777', '7777777'];

  static const Sprite pause = ['44.44', '44.44', '44.44', '44.44', '44.44'];

  static const Sprite play = ['4....', '444..', '44444', '444..', '4....'];

  static const Sprite back = ['..4....', '.44....', '4444444', '.44....', '..4....'];

  static const Sprite gear = ['..4.4..', '.44444.', '4441444', '.41114.', '4441444', '.44444.', '..4.4..'];

  static const Sprite trophy = ['7777777', '7.777.7', '.77777.', '..777..', '...7...', '..666..', '.66666.'];

  static const Sprite check = ['......8', '.....88', '8...88.', '88.88..', '.888...', '..8....'];

  static const Sprite cross = ['5....5', '55..55', '.5555.', '.5555.', '55..55', '5....5'];

  static const Sprite restart = ['.4444.', '4....4', '4..4.4', '...444', '4...4.', '.444..'];

  static const Sprite home = ['...4...', '..444..', '.44444.', '4444444', '.4...4.', '.4.6.4.', '.4.6.4.'];

  static const Sprite person = ['..444..', '..444..', '...4...', '.44444.', '4.444.4', '..4.4..', '.44.44.'];

  static const Sprite cart = ['4......', '.444444', '.4.4.4.', '.444444', '.44444.', '.......', '..4..4.'];

  static const Sprite dice = ['4444444', '4.....4', '4.4...4', '4..4..4', '4...4.4', '4.....4', '4444444'];

  static const Sprite infinity = ['.44...44.', '4..4.4..4', '4...4...4', '4..4.4..4', '.44...44.'];

  static const Sprite medal = ['55...55', '.55.55.', '..555..', '.33333.', '3344433', '3343333', '3333333', '.33333.'];

  static const Sprite calendar = [
    '.5...5.',
    '5555555',
    '5555555',
    '4444444',
    '4.4.4.4',
    '4444444',
    '4.4.444',
    '4444444',
  ];

  static const Sprite glove = [
    '..4.4.4.', '..4.4.4.', '4.44444.', '4444444.', '.444444.', '..44444.', '..77777.', '..77777.', //
  ];

  static const Sprite question = ['.444.', '4...4', '...4.', '..4..', '.....', '..4..'];

  // Category glyphs (10x10).
  static const Sprite calm = [
    '.....aa...',
    '....aaaa..',
    '...aa4aa..',
    '..aaa4aaa.',
    '.aaaa4aaaa',
    '.aaa4aaaa.',
    '..aa4aaa..',
    '...4aaa...',
    '..4.......',
    '.4........',
  ];

  static const Sprite focus = [
    '..666666..',
    '.6......6.',
    '6..4444..6',
    '6.4....4.6',
    '6.4.55.4.6',
    '6.4.55.4.6',
    '6.4....4.6',
    '6..4444..6',
    '.6......6.',
    '..666666..',
  ];

  static const Sprite memory = [
    '..cccccc..',
    '.cc4cc4cc.',
    'c4cccc4ccc',
    'cccc4ccc4c',
    'cc4ccccc4c',
    'c4ccc4cccc',
    'ccc4ccc4cc',
    '.cccc4ccc.',
    '..cccccc..',
    '....cc....',
  ];

  static const Sprite playCat = [
    '..........',
    '.88888888.',
    '8888888888',
    '8848888778',
    '8444887887',
    '8848888778',
    '8888888888',
    '888....888',
    '.8......8.',
    '..........',
  ];

  static const Sprite adventure = [
    '........44',
    '.......443',
    '......443.',
    '.....443..',
    '7...443...',
    '.7.443....',
    '..743.....',
    '..f77.....',
    '.f...7....',
    'f.........',
  ];

  static const Sprite casino = [
    '...ddd....',
    '.4dddddd4.',
    '.ddd44ddd.',
    'ddd4444ddd',
    'dd444444dd',
    'dd444444dd',
    'ddd4444ddd',
    '.ddd44ddd.',
    '.4dddddd4.',
    '....ddd...',
  ];

  // Mood faces 1..5 (7x7).
  static const List<Sprite> moods = [
    ['.55555.', '5555555', '5.555.5', '5555555', '55...55', '5.555.5', '.55555.'],
    ['.66666.', '6666666', '6.666.6', '6666666', '66...66', '6666666', '.66666.'],
    ['.77777.', '7777777', '7.777.7', '7777777', '7777777', '7.....7', '.77777.'],
    ['.88888.', '8888888', '8.888.8', '8888888', '8.888.8', '88...88', '.88888.'],
    ['.aaaaa.', 'aaaaaaa', 'a.aaa.a', 'aaaaaaa', 'a.aaa.a', 'aa...aa', '.a444a.'],
  ];

  static const List<Sprite> all = [
    appIcon,
    heart,
    star,
    starEmpty,
    coin,
    flame,
    flameOff,
    snowflake,
    lock,
    pause,
    play,
    back,
    gear,
    trophy,
    check,
    cross,
    restart,
    home,
    person,
    cart,
    dice,
    infinity,
    question,
    medal,
    calendar,
    glove,
    calm,
    focus,
    memory,
    playCat,
    adventure,
    casino,
  ];
}
