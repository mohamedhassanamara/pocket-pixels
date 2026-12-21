import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

class Pet {
  const Pet(this.id, this.name, this.price, this.frames);

  final String id;
  final String name;
  final int price;
  final List<Sprite> frames;
}

abstract final class Pets {
  static const blob = Pet('blob', 'Blob', 0, [
    [
      '............',
      '....aaaa....',
      '..aaaaaaaa..',
      '.aaaaaaaaaa.',
      '.aa4aaaa4aa.',
      '.aa0aaaa0aa.',
      'aaaaaaaaaaaa',
      'aaaaaddaaaaa',
      'aaaaaaaaaaaa',
      '.aaaaaaaaaa.',
    ],
    [
      '............',
      '............',
      '....aaaa....',
      '..aaaaaaaa..',
      '.aa4aaaa4aa.',
      '.aa0aaaa0aa.',
      'aaaaaaaaaaaa',
      'aaaaaddaaaaa',
      'aaaaaaaaaaaa',
      'aaaaaaaaaaaa',
    ],
  ]);

  static const cat = Pet('cat', 'Moss Cat', 120, [
    [
      '.6........6.',
      '.66......66.',
      '.6666666666.',
      '.6646666466.',
      '.6606666066.',
      '.666660d666.',
      '..66666666..',
      '..666..666..',
      '..666..666..',
      '..44....44..',
    ],
    [
      '............',
      '.6........6.',
      '.66......66.',
      '.6666666666.',
      '.6606666066.',
      '.666660d666.',
      '..66666666..',
      '..666..666..',
      '..666..666..',
      '..44....44..',
    ],
  ]);

  static const bird = Pet('bird', 'Chirp', 120, [
    [
      '............',
      '.....bbbb...',
      '....bbbbbb..',
      '....bb4b0b7.',
      '..bbbbbbbb77',
      '.bbbbbbbbb..',
      'bbb4444bbb..',
      '.bb4444bb...',
      '...7..7.....',
      '...7..7.....',
    ],
    [
      '............',
      '.....bbbb...',
      '....bbbbbb..',
      '....bb4b0b7.',
      'bbbbbbbbbb77',
      '..bbbbbbbb..',
      '..b4444bbb..',
      '.bb4444bb...',
      '...7..7.....',
      '...7..7.....',
    ],
  ]);

  static const bot = Pet('bot', 'Bolt', 200, [
    [
      '.....7......',
      '.....3......',
      '..33333333..',
      '..3bb33bb3..',
      '..3bb33bb3..',
      '..33333333..',
      '..33555533..',
      '...333333...',
      '..3.3..3.3..',
      '..3.3..3.3..',
    ],
    [
      '.....6......',
      '.....3......',
      '..33333333..',
      '..3bb33bb3..',
      '..33333333..',
      '..33333333..',
      '..33555533..',
      '...333333...',
      '..3.3..3.3..',
      '.3..3..3..3.',
    ],
  ]);

  static const List<Pet> all = [blob, cat, bird, bot];

  static Pet byId(String id) => all.firstWhere((p) => p.id == id, orElse: () => blob);
}
