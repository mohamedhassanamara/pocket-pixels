import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// Replaces the placeholder chars `x`, `y`, `z` with three palette digits.
Sprite tintShape(Sprite shape, String colors) => [
  for (final row in shape) row.replaceAll('x', colors[0]).replaceAll('y', colors[1]).replaceAll('z', colors[2]),
];

/// 8x8 gear outlines. `x` main colour, `y` shade, `z` accent.
abstract final class GearShapes {
  static const Sprite sword = [
    '......xx',
    '.....xxy',
    '....xxy.',
    'z..xxy..',
    '.zxxy...',
    '..zy....',
    '.f.z....',
    'f...z...',
  ];
  static const Sprite bow = [
    '..xxx...',
    '.x.3.x..',
    '...3..x.',
    'zyyyyyyz',
    '...3..x.',
    '.x.3.x..',
    '..xxx...',
    '........',
  ];
  static const Sprite staff = [
    '....zz..',
    '...zyyz.',
    '...zyyz.',
    '....zz..',
    '....x...',
    '...x....',
    '..x.....',
    '.x......',
  ];
  static const Sprite hammer = [
    '..xxxx..',
    '.xxxxxy.',
    '.xxxxxy.',
    '..xxyy..',
    '...ff...',
    '...ff...',
    '...ff...',
    '...zz...',
  ];
  static const Sprite spear = [
    '......yx',
    '.....yxx',
    '....zxy.',
    '...f....',
    '..f.....',
    '.f......',
    'f.......',
    '........',
  ];
  static const Sprite quill = [
    '.....xx.',
    '....xxx.',
    '...xxy..',
    '..xxy...',
    '..xy....',
    '.z......',
    'z.......',
    '........',
  ];
  static const Sprite tunic = [
    '.xx..xx.',
    'xxxxxxxx',
    'xxxxxxxx',
    'x.xxxx.x',
    '..xzzx..',
    '..xxxx..',
    '..yyyy..',
    '..yyyy..',
  ];
  static const Sprite plate = [
    '.xx..xx.',
    'xxxzzxxx',
    'xyxxxxyx',
    '.yxyyxy.',
    '..xxxx..',
    '..yxxy..',
    '..xyyx..',
    '...yy...',
  ];
  static const Sprite cloak = [
    '...zz...',
    '..xzzx..',
    '.xxxxxx.',
    '.xyxxyx.',
    '.xyxxyx.',
    'xxyxxyxx',
    'xxyxxyxx',
    'yyyyyyyy',
  ];
  static const Sprite ring = [
    '...zz...',
    '..zzzz..',
    '...zz...',
    '..xxxx..',
    '.x....y.',
    '.x....y.',
    '.x....y.',
    '..yyyy..',
  ];
  static const Sprite amulet = [
    'x......x',
    '.x....x.',
    '..x..x..',
    '...xy...',
    '..zzzz..',
    '.zz4zzz.',
    '..zzzz..',
    '...zz...',
  ];
  static const Sprite boots = [
    '........',
    '.xx..xx.',
    '.xx..xx.',
    '.xx..xx.',
    '.xxz.xxz',
    '.xxx.xxx',
    '.yyy.yyy',
    '........',
  ];
  static const Sprite clover = [
    '..xx.xx.',
    '.xxxyxxx',
    '.xxyxyxx',
    '..xxyxx.',
    '.xxyxyxx',
    '.xxx.xxx',
    '..x.z.x.',
    '....z...',
  ];
  static const Sprite crown = [
    '........',
    'z..zz..z',
    'x..xx..x',
    'xx.xx.xx',
    'xxxxxxxx',
    'xzxxxxzx',
    'yyyyyyyy',
    '........',
  ];
}
