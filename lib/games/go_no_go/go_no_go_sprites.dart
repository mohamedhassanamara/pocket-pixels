import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// 12x12 stimulus sprites. Bad look-alikes share the good colours but have a
/// different silhouette (square body with horns vs round body).
abstract final class GoNoGoSprites {
  static const Sprite good = [
    '....6666....',
    '..66777766..',
    '.6777777776.',
    '.6770770776.',
    '677707707776',
    '677777777776',
    '677077770776',
    '.6770000776.',
    '.6777777776.',
    '..66777766..',
    '....6666....',
    '............',
  ];

  static const Sprite urchin = [
    '5....55....5',
    '.5..5555..5.',
    '..55555555..',
    '.5551551555.',
    '555515515555',
    '.5555555555.',
    '555511115555',
    '.5555555555.',
    '..55555555..',
    '.5..5555..5.',
    '5....55....5',
    '............',
  ];

  static const Sprite lookAlike = [
    '.66......66.',
    '.676....676.',
    '666666666666',
    '677777777776',
    '677077770776',
    '677077770776',
    '677777777776',
    '677700007776',
    '677077770776',
    '677777777776',
    '666666666666',
    '............',
  ];

  static const List<Sprite> all = [good, urchin, lookAlike];
}
