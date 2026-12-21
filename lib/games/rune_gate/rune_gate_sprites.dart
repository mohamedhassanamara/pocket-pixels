import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// 16x16 art for Rune Gate.
abstract final class RuneSprites {
  static const Sprite wall = [
    '9999999999999999',
    '9222222292222229',
    '9233333292333329',
    '9232222292322229',
    '9232222292322229',
    '9222222292222229',
    '9999999999999999',
    '1111111111111111',
    '9999999999999999',
    '2229222222922222',
    '3329233333923333',
    '2229232222923222',
    '2229232222923222',
    '2229222222922222',
    '9999999999999999',
    '1111111111111111',
  ];

  static const Sprite boulder = [
    '................',
    '.....333333.....',
    '...3344444333...',
    '..334444333333..',
    '..344433333333..',
    '.33443333333332.',
    '.33433333333332.',
    '.33333cc3333332.',
    '.3333c33c333322.',
    '.33333cc3333322.',
    '.3333c33c333222.',
    '..333333333222..',
    '..233333332222..',
    '...2222222222...',
    '.....222222.....',
    '................',
  ];

  /// A mirror on a round pedestal, slanted like `/`. Turns when bumped.
  static const Sprite turnerUp = [
    '................',
    '.....eeeeee.....',
    '...eeffffffee...',
    '..effffffff44e..',
    '..effffffff4ae..',
    '.effffffff4abfe.',
    '.efffffff4abffe.',
    '.effffff4abfffe.',
    '.efffff4abffffe.',
    '.effff4abfffffe.',
    '.efff4abffffffe.',
    '..ef4abffffffe..',
    '..eaabfffffffe..',
    '...eeffffffee...',
    '.....eeeeee.....',
    '................',
  ];
  static final Sprite turnerDown = _flip(turnerUp);

  /// A mirror in a square sled, slanted like `/`. Can be pushed.
  static const Sprite slideUp = [
    '................',
    '.66666666666666.',
    '.6000000000004b.',
    '.600000000004ab.',
    '.60000000004ab6.',
    '.6000000004ab06.',
    '.600000004ab006.',
    '.60000004ab0006.',
    '.6000004ab00006.',
    '.600004ab000006.',
    '.60004ab0000006.',
    '.6004ab00000006.',
    '.604ab000000006.',
    '.64ab0000000006.',
    '.66666666666666.',
    '.ff..........ff.',
  ];
  static final Sprite slideDown = _flip(slideUp);

  static const Sprite crystalOff = [
    '................',
    '.......22.......',
    '......2332......',
    '.....233332.....',
    '....23333332....',
    '....23332332....',
    '....23322332....',
    '....23332332....',
    '....23322332....',
    '....23332332....',
    '.....233332.....',
    '......2332......',
    '.....222222.....',
    '....ffffffff....',
    '...ffffffffff...',
    '................',
  ];
  static const Sprite crystalOn = [
    '.......4........',
    '.4.....77.....4.',
    '..4...7447...4..',
    '.....744447.....',
    '....74444447....',
    '....74447447....',
    '4...74477447...4',
    '....74447447....',
    '....74477447....',
    '....74447447....',
    '.....744447.....',
    '..4...7447...4..',
    '.4...666666...4.',
    '....ffffffff....',
    '...ffffffffff...',
    '................',
  ];

  /// Lamp shining right; other directions are rotations.
  static const Sprite _lamp = [
    '................',
    '..3333333333....',
    '..3222222223....',
    '..32666666233...',
    '..326777762233..',
    '..3267777762233.',
    '..3267444776223.',
    '..3267444477744.',
    '..3267444477744.',
    '..3267444776223.',
    '..3267777762233.',
    '..326777762233..',
    '..32666666233...',
    '..3222222223....',
    '..3333333333....',
    '................',
  ];
  static final List<Sprite> lamps = [_rotate(_rotate(_rotate(_lamp))), _lamp, _rotate(_lamp), _rotate(_rotate(_lamp))];

  static const Sprite gateShut = [
    '3333333333333333',
    '3cccccccccccccc3',
    '3cc2222222222cc3',
    '3c222222222222c3',
    '3c22c22cc22c22c3',
    '3c22c2c22c2c22c3',
    '3c222cc22cc222c3',
    '3c22222cc22222c3',
    '3c22222cc22222c3',
    '3c222cc22cc222c3',
    '3c22c2c22c2c22c3',
    '3c22c22cc22c22c3',
    '3c222222222222c3',
    '3c222222222222c3',
    '3c222222222222c3',
    '3333333333333333',
  ];
  static const Sprite gateOpen = [
    '4444444444444444',
    '4cccccccccccccc4',
    '4ccaaaaaaaaaacc4',
    '4caa44aaaaaaaac4',
    '4ca4aaa44aaaaac4',
    '4ca4aa4aa4aaaac4',
    '4caaaa4aaa4aaac4',
    '4caa4aa44a4aaac4',
    '4caa4aaaaa4aaac4',
    '4caaa4aaa4aaaac4',
    '4caaaa444aaa4ac4',
    '4caaaaaaaaa4aac4',
    '4caa44aaa44aaac4',
    '4caaaa444aaaaac4',
    '4caaaaaaaaaaaac4',
    '4444444444444444',
  ];

  /// `x` is recoloured per group.
  static const Sprite _plate = [
    '................',
    '................',
    '..xxxxxxxxxxxx..',
    '..x1111111111x..',
    '..x1222222221x..',
    '..x1222222221x..',
    '..x1222222221x..',
    '..x1222222221x..',
    '..x1222222221x..',
    '..x1222222221x..',
    '..x1222222221x..',
    '..x1222222221x..',
    '..x1111111111x..',
    '..xxxxxxxxxxxx..',
    '................',
    '................',
  ];
  static const Sprite _door = [
    'xxxxxxxxxxxxxxxx',
    'xffffffffffffffx',
    'xfeffeffeffefffx',
    'xfeffeffeffefffx',
    'xfef22222222fffx',
    'xfef22222222fffx',
    'xfef22222222fffx',
    'xfef22222222fffx',
    'xfef22222222fffx',
    'xfef22222222fffx',
    'xfef22222222fffx',
    'xfef22222222fffx',
    'xfeffeffeffefffx',
    'xfeffeffeffefffx',
    'xffffffffffffffx',
    'xxxxxxxxxxxxxxxx',
  ];
  static const Sprite _doorway = [
    'xxxx........xxxx',
    'xff..........ffx',
    'xf............fx',
    'x..............x',
    '................',
    '................',
    '................',
    '................',
    '................',
    '................',
    '................',
    '................',
    'x..............x',
    'xf............fx',
    'xff..........ffx',
    'xxxx........xxxx',
  ];
  static const Sprite _leverOff = [
    '................',
    '..44............',
    '.4444...........',
    '.4444...........',
    '..443...........',
    '....33..........',
    '.....33.........',
    '......33........',
    '.......33.......',
    '..xxxxxxxxxxxx..',
    '..x2222222222x..',
    '..x2222222222x..',
    '..x2222222222x..',
    '..x2222222222x..',
    '..xxxxxxxxxxxx..',
    '................',
  ];

  static const _groupColors = ['7', 'a', 'd'];
  static List<Sprite> _perGroup(Sprite s) => [
    for (final c in _groupColors) [for (final row in s) row.replaceAll('x', c)],
  ];

  static final List<Sprite> plates = _perGroup(_plate);
  static final List<Sprite> doors = _perGroup(_door);
  static final List<Sprite> doorways = _perGroup(_doorway);
  static final List<Sprite> leversOff = _perGroup(_leverOff);
  static final List<Sprite> leversOn = [for (final s in leversOff) _flip(s)];

  /// 4x4 marks so groups can be told apart without colour: dot, cross, bars.
  static const List<Sprite> marks = [
    ['.77.', '7777', '7777', '.77.'],
    ['a..a', '.aa.', '.aa.', 'a..a'],
    ['dddd', '....', '....', 'dddd'],
  ];

  static const Sprite arrow = [
    '...44...',
    '..4444..',
    '.444444.',
    '44444444',
    '...44...',
    '...44...',
    '...44...',
    '........',
  ];
  static final List<Sprite> arrows = [arrow, _rotate(arrow), _rotate(_rotate(arrow)), _rotate(_rotate(_rotate(arrow)))];

  static const Sprite undo = [
    '..4.....',
    '.44.....',
    '4444444.',
    '.44....4',
    '..4....4',
    '.......4',
    '..44444.',
    '........',
  ];
  static const Sprite restart = [
    '..4444..',
    '.4....4.',
    '4......4',
    '4......4',
    '4....444',
    '.4....44',
    '..444.4.',
    '........',
  ];

  static Sprite _flip(Sprite s) => [for (final row in s) String.fromCharCodes(row.codeUnits.reversed)];

  static Sprite _rotate(Sprite s) => [
    for (var x = 0; x < s.first.length; x++)
      String.fromCharCodes([for (var y = s.length - 1; y >= 0; y--) s[y].codeUnitAt(x)]),
  ];

  static List<Sprite> get all => [
    wall, boulder, turnerUp, turnerDown, slideUp, slideDown, crystalOff, crystalOn, ...lamps, gateShut, gateOpen, //
    ...plates, ...doors, ...doorways, ...leversOff, ...leversOn, ...marks, ...arrows, undo, restart,
  ];
}
