import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// 8x8 tiles for Crate Push, drawn at 2x or 3x.
abstract final class CrateSprites {
  static const Sprite wall = [
    '22222221',
    '23333321',
    '23333321',
    '11111111',
    '22122222',
    '33123333',
    '33123333',
    '11111111',
  ];

  static const Sprite goal = [
    '........',
    '........',
    '..d..d..',
    '...dd...',
    '...dd...',
    '..d..d..',
    '........',
    '........',
  ];

  static const Sprite crate = [
    '66666666',
    '6eeeeee6',
    '6f6ee6f6',
    '6ef66fe6',
    '6ef66fe6',
    '6f6ee6f6',
    '6eeeeee6',
    'ffffffff',
  ];

  static const Sprite crateDone = [
    '88888888',
    '87777778',
    '89877898',
    '87988978',
    '87988978',
    '89877898',
    '87777778',
    '99999999',
  ];

  /// Player facing up, right, down, left.
  static const List<Sprite> player = [
    ['..bbbb..', '.bbbbbb.', '.bbbbbb.', '..bbbb..', '.555555.', 'e555555e', '..5..5..', '..1..1..'],
    ['..bbbb..', '.bbbe4e.', '.bbbe1e.', '..eeee..', '.555555.', '.55555e.', '..5..5..', '..1..1..'],
    ['..bbbb..', '.e4ee4e.', '.e1ee1e.', '..eeee..', '.555555.', 'e555555e', '..5..5..', '..1..1..'],
    ['..bbbb..', '.e4ebbb.', '.e1ebbb.', '..eeee..', '.555555.', '.e55555.', '..5..5..', '..1..1..'],
  ];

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

  static Sprite _rotate(Sprite s) => [
    for (var x = 0; x < s.first.length; x++)
      String.fromCharCodes([for (var y = s.length - 1; y >= 0; y--) s[y].codeUnitAt(x)]),
  ];

  static List<Sprite> get all => [wall, goal, crate, crateDone, ...player, undo, restart, ...arrows];
}
