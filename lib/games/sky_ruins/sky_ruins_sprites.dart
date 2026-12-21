import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// Colours for one third of the level track.
class RuinTheme {
  RuinTheme(this.sky, this.far, this.near, this.star, String stone)
    : top = _tint(SkySprites.stoneTop, stone),
      inner = _tint(SkySprites.stoneInner, stone),
      ledge = _tint(SkySprites.ledge, stone),
      pillar = _tint(SkySprites.pillar, '$near$near$far');

  /// Backdrop colours: sky, far hills, near columns, stars or clouds.
  final int sky;
  final String far;
  final String near;
  final int star;

  final Sprite top;
  final Sprite inner;
  final Sprite ledge;
  final Sprite pillar;

  static Sprite _tint(Sprite s, String c) => [
    for (final r in s) r.replaceAll('x', c[0]).replaceAll('y', c[1]).replaceAll('z', c[2]),
  ];

  static final List<RuinTheme> all = [
    RuinTheme(P.blue, 'a', 'a', P.white, 'ef8'),
    RuinTheme(P.lilac, 'd', 'd', P.sand, '32a'),
    RuinTheme(P.navy, '1', '2', P.yellow, 'c2d'),
  ];

  static RuinTheme of(int levelIndex) => all[(levelIndex < 0 ? 0 : levelIndex ~/ 10).clamp(0, all.length - 1)];
}

abstract final class SkySprites {
  // Placeholders: x stone, y shade, z growth on top.
  static const Sprite stoneTop = [
    'zzzzzzzzzzzz',
    'zzzzzzzzzzzz',
    'xzxxzzxxxzxx',
    'xxxxxyxxxxxx',
    'xxxxxyxxxxxx',
    'yyyyyyyyyyyy',
    'xxyxxxxxxyxx',
    'xxyxxxxxxyxx',
    'xxyxxxxxxyxx',
    'yyyyyyyyyyyy',
    'xxxxxyxxxxxx',
    'xxxxxyxxxxxx',
  ];
  static const Sprite stoneInner = [
    'yyyyyyyyyyyy',
    'xxyxxxxxxyxx',
    'xxyxxxxxxyxx',
    'xxyxxxxxxyxx',
    'yyyyyyyyyyyy',
    'xxxxxyxxxxxx',
    'xxxxxyxxxxxx',
    'xxxxxyxxxxxx',
    'yyyyyyyyyyyy',
    'xxyxxxxxxyxx',
    'xxyxxxxxxyxx',
    'xxyxxxxxxyxx',
  ];
  static const Sprite ledge = [
    'zzzzzzzzzzzz',
    'xxxxxxxxxxxx',
    'xxyxxxxxyxxx',
    'yyyyyyyyyyyy',
    '.yy......yy.',
    '..y......y..',
  ];
  static const Sprite pillar = [
    'zzzzzzzzzzzzzz',
    '.xxxxxxxxxxxx.',
    '..yxxxyxxxyx..',
    '..yxxxyxxxyx..',
    '..yxxxyxxxyx..',
    '..yxxxyxxxyx..',
    '..yxxxyxxxyx..',
    '..yxxxyxxxyx..',
  ];

  static const Sprite spikes = [
    '............',
    '............',
    '............',
    '............',
    '............',
    '.4.....4....',
    '.4.....4....',
    '343...343.4.',
    '343...343.4.',
    '3332.3332343',
    '333223332343',
    '333323332333',
  ];

  static const List<Sprite> gem = [
    ['..5555..', '.544d55.', '544dd555', '54ddd555', '.55d555.', '..5555..', '...55...', '........'],
    ['........', '...55...', '..5d55..', '..4dd5..', '..4dd5..', '..5d55..', '...55...', '...55...'],
  ];

  /// A grumblestone: a loose block with opinions.
  static const List<Sprite> grumble = [
    [
      '.33333333.',
      '3344333332',
      '3223332232',
      '3342334232',
      '3340334032',
      '3333333332',
      '3330000332',
      '.33333332.',
      '..22..22..',
    ],
    [
      '..........',
      '.33333333.',
      '3223332232',
      '3342334232',
      '3340334032',
      '3333333332',
      '3330000332',
      '.33333332.',
      '.22....22.',
    ],
  ];

  static const Sprite doorShut = [
    '....eeeeeeee....',
    '..eeeeeeeeeeee..',
    '.eeeffffffffeee.',
    '.eeffffffffffee.',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eeffff7777ffffee',
    'eefff770077fffee',
    'eefff770077fffee',
    'eefff777777fffee',
    'eefff777777fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eefff2ffff2fffee',
    'eeeeeeeeeeeeeeee',
  ];
  static final Sprite doorOpen = [
    ...doorShut.sublist(0, 2),
    for (final r in doorShut.sublist(2, 4)) r.replaceAll('f', '7'),
    for (var i = 4; i < 23; i++) 'ee777744447777ee',
    doorShut.last,
  ];

  static const Sprite cloud = [
    '......xxxx........',
    '....xxxxxxxx.xx...',
    '..xxxxxxxxxxxxxxx.',
    'xxxxxxxxxxxxxxxxxx',
    '.xxxxxxxxxxxxxxxx.',
  ];

  static const Sprite puff = [
    '...4444...',
    '.44444444.',
    '4444444443',
    '4444444433',
    '3444444433',
    '.34444333.',
    '...3333...',
  ];
  static const Sprite puffSmall = ['.44.', '4444', '4433', '.33.'];

  static const Sprite arrowLeft = [
    '......44..',
    '....4444..',
    '..444444..',
    '44444444..',
    '44444444..',
    '..444444..',
    '....4444..',
    '......44..',
  ];
  static final Sprite arrowRight = [for (final r in arrowLeft) String.fromCharCodes(r.codeUnits.reversed)];
  static const Sprite arrowUp = [
    '....44....',
    '...4444...',
    '..444444..',
    '.44444444.',
    '4444444444',
    '...4444...',
    '...4444...',
    '...4444...',
  ];

  static List<Sprite> get all => [
    for (final t in RuinTheme.all) ...[t.top, t.inner, t.ledge, t.pillar],
    spikes,
    ...gem,
    ...grumble,
    doorShut,
    doorOpen,
    puff,
    puffSmall,
    arrowLeft,
    arrowRight,
    arrowUp,
  ];
}
