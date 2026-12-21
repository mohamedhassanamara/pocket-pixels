import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// Original 12x12 reel art, in the order of `SlotSymbol.values`. Every symbol
/// has its own outline, so none relies on colour.
abstract final class SlotSprites {
  static const Sprite cherry = [
    '........888.',
    '.......8.88.',
    '......8.8...',
    '.....8..8...',
    '...88...8...',
    '..555...8...',
    '.55555.555..',
    '.54555555555',
    '.55555545555',
    '..555.555555',
    '.......5555.',
    '............',
  ];
  static const Sprite lemon = [
    '............',
    '.........88.',
    '...77777.8..',
    '..7777777...',
    '.774777777..',
    '.747777777..',
    '777777777777',
    '.777777777..',
    '.777777776..',
    '..7777766...',
    '...77766....',
    '............',
  ];
  static const Sprite plum = [
    '......ff....',
    '.....f.88...',
    '...cccc888..',
    '..cccccccc..',
    '.c44cccccbc.',
    '.c4ccccccbc.',
    '.ccccccccbc.',
    '.ccccccccbc.',
    '.cccccccbbc.',
    '..cccccbbc..',
    '...ccccc....',
    '............',
  ];
  static const Sprite bell = [
    '.....77.....',
    '....7777....',
    '...747777...',
    '...747777...',
    '..77477776..',
    '..77777776..',
    '..77777776..',
    '.7777777766.',
    '777777777766',
    '666666666666',
    '.....ee.....',
    '.....ee.....',
  ];
  static const Sprite star = [
    '.....44.....',
    '.....aa.....',
    '....aaaa....',
    '....aaaa....',
    '4aaaaaaaaaa4',
    '.aaaaaaaaaa.',
    '..aaaaaaaa..',
    '...aaaaaa...',
    '..aaaaaaaa..',
    '..aaa..aaa..',
    '.aa......aa.',
    '............',
  ];
  static const Sprite seven = [
    '555555555555',
    '544444444445',
    '555555554445',
    '.....554445.',
    '....554445..',
    '...554445...',
    '...54445....',
    '..554445....',
    '..54445.....',
    '..54445.....',
    '..55555.....',
    '............',
  ];

  static const List<Sprite> symbols = [cherry, lemon, plum, bell, star, seven];

  static const Sprite icon = [
    '..dddddddddd....',
    '.dd77d77d77dd...',
    '.dddddddddddd.55',
    '.d1111111111d.55',
    '.d1551881771d.3.',
    '.d1511811711d.3.',
    '.d1111111111d.3.',
    '7d4445444544d73.',
    '.d4545454545d.3.',
    '.d1111111111d33.',
    '.d1cc1aa1551d3..',
    '.d1cc1aa1551d...',
    '.dddddddddddd...',
    '.dd22222222dd...',
    'dddddddddddddd..',
    'dddddddddddddd..',
  ];
}
