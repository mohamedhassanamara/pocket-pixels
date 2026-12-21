import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// 12x12 white-mask arrows (draw tinted). Index by direction:
/// 0 left, 1 right, 2 up, 3 down.
abstract final class FlankerSprites {
  static const Sprite right = [
    '............',
    '......4.....',
    '......44....',
    '......444...',
    '4444444444..',
    '44444444444.',
    '44444444444.',
    '4444444444..',
    '......444...',
    '......44....',
    '......4.....',
    '............',
  ];

  static final Sprite left = [for (final r in right) r.split('').reversed.join()];
  static final Sprite up = [
    for (var y = 0; y < 12; y++) [for (var x = 0; x < 12; x++) right[x][11 - y]].join(),
  ];
  static final Sprite down = [
    for (var y = 0; y < 12; y++) [for (var x = 0; x < 12; x++) right[x][y]].join(),
  ];

  /// Neutral flanker: a plain bar with no direction.
  static const Sprite bar = [
    '............',
    '............',
    '............',
    '............',
    '.4444444444.',
    '.4444444444.',
    '.4444444444.',
    '.4444444444.',
    '............',
    '............',
    '............',
    '............',
  ];

  static final List<Sprite> arrows = [left, right, up, down];
  static final List<Sprite> all = [...arrows, bar];
}
