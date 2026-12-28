import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/depth/level_modifier.dart';

/// 8x8 badge pictures of the level modifiers, and the gate of a World.
abstract final class ModifierSprites {
  static const Map<LevelModifier, Sprite> icons = {
    LevelModifier.reverse: [
      '...44...', '...44...', 'b..44..a', 'bb.44.aa', 'bbb44aaa', 'bb.44.aa', 'b..44..a', '...44...', //
    ],
    LevelModifier.upsideDown: [
      '...44...', '..4444..', '.444444.', '...44...', '...bb...', '.bbbbbb.', '..bbbb..', '...bb...', //
    ],
    LevelModifier.fog: [
      '........', '..333...', '.33433..', '33333333', '........', '..444433', '44444444', '........', //
    ],
    LevelModifier.negative: [
      '..4444..', '.444111.', '4444111c', '4444111c', '4444111c', '4444111c', '.444111.', '..4444..', //
    ],
    LevelModifier.sway: [
      '........', '.aa.....', 'a..a..aa', '....aa..', '........', '.aa.....', 'a..a..aa', '....aa..', //
    ],
    LevelModifier.swift: [
      '....77..', '...77...', '..77....', '.777777.', '...77...', '..77....', '.77.....', '........', //
    ],
    LevelModifier.decoys: [
      '66....66', '6..66..6', '..6..6..', '.....6..', '...66...', '........', '6..66..6', '66....66', //
    ],
    LevelModifier.marathon: [
      '........', '.66..66.', '6..66..6', '6..66..6', '6..66..6', '.66..66.', '........', '66666666', //
    ],
    LevelModifier.sharp: [
      '.......4', '......44', '.....44.', '....44..', '5..44...', '.544....', '..5.....', '.5.5....', //
    ],
    LevelModifier.bonus: [
      '.777777.', '..7..7..', '..7777..', '...77...', '...77...', '..7667..', '..6666..', '.777777.', //
    ],
    LevelModifier.dawn: [
      '...e....', '.e...e..', '...77...', '..7777..', 'e.7777.e', '66666666', '.eeeeee.', '........', //
    ],
    LevelModifier.dusk: [
      '........', '...66...', '..6666..', 'dddddddd', '.6dddd6.', '..cccc..', 'cccccccc', '........', //
    ],
    LevelModifier.moonlight: [
      '..444...', '.44.....', '44...4..', '44......', '44.....4', '.44...44', '..4444..', '........', //
    ],
    LevelModifier.rain: [
      '..3333..', '.333333.', '33333333', '........', 'b..b..b.', '........', '.b..b..b', '........', //
    ],
    LevelModifier.snow: [
      '...4....', '.4.4.4..', '..444...', '4444444.', '..444...', '.4.4.4..', '...4....', '........', //
    ],
    LevelModifier.hush: [
      '...cc...', '...c.c..', '...c....', '.ccc....', 'cccc....', '.cc.....', '........', 'c.c.c.c.', //
    ],
  };

  static const Sprite gate = [
    '7..............7',
    '33.33.3333.33.33',
    '3333333333333333',
    '.33333333333333.',
    '.32222222222223.',
    '.32333333333323.',
    '.3233ffffff3323.',
    '.323ff7ff7ff323.',
    '.323ffffffff323.',
    '.323ffffffff323.',
    '.323ff7ff7ff323.',
    '.323ffff77ff323.',
    '.323ffffffff323.',
    '.323ff7ff7ff323.',
    '3333ffffffff3333',
    '3333333333333333',
  ];

  static List<Sprite> get all => [...icons.values, gate];
}
