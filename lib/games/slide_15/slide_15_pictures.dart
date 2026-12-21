import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// Original 24x24 pictures revealed on later Slide 15 levels.
abstract final class SlidePictures {
  static const List<Sprite> all = [
    // boat
    [
      'cccccccccccccccccccccccc',
      'cccccccccccccccccccccccc',
      'ccccccccc1cccccccccccccc',
      'ccccccccc14ccccccccccccc',
      'ccccccccc14ccccccccccccc',
      'ccccccccc144cccccccccccc',
      'dddddddd4144dddddddddddd',
      'dddddddd41444ddddddddddd',
      'ddddddd4414444dddddddddd',
      'ddddddd4414444dddd777ddd',
      '666666444144444667777766',
      '666666444144444677777776',
      '666664444144444477777776',
      '666666666166666677777776',
      'bbbffffffffffffbbbbbbbbb',
      'bbbbffffffffffbbbbbbbbbb',
      'baabbffffffffaabbbbaabbb',
      'bbbbbbbbbbbbbbbbbbbbbbbb',
      'bbbbbbbbbbbbbbbbbbbbbbbb',
      'bbbbaabbbbaabbbbaabbbbaa',
      'bbbbbbbbbbbbbbbbbbbbbbbb',
      'bbbbbbbbbbbbbbbbbbbbbbbb',
      'bbaabbbbaabbbbaabbbbaabb',
      'bbbbbbbbbbbbbbbbbbbbbbbb',
    ],
    // cat
    [
      'aaaaaaaaaaaaaaaaaaaaaaaa',
      'aaaaaaaaaaaaaaaaaaaaaaaa',
      'aaaaaaaaaaaaaaaaaaaaaaaa',
      'aaaa6aaaaaaaaaaaaaa6aaaa',
      'aaaa66aaaaaaaaaaaa66aaaa',
      'aaaa6d6aaa66666aa6d6aaaa',
      'aaaa6dd6666666666dd6aaaa',
      'aaaa6d66666666666666aaaa',
      'aaaa6666666666666666aaaa',
      'aaaaa666666666666666aaaa',
      'aaaaa666666666666666aaaa',
      'aaaa66666666666666666aaa',
      'aaaa66666666666666666aaa',
      'aaaa66666666666666666aaa',
      'a4446666666666666666644a',
      'aaaa66666666666666666aaa',
      'a4444666666666666666444a',
      'aaaaa666666666666666aaaa',
      'aaaaaa6666666666666aaaaa',
      'aaaaaa6664444446666aaaaa',
      'aaaaaaaa644444466aaaaaaa',
      'eeeeeeeeeeeeeeeeeeeeeeee',
      'eeeeeeeeeeeeeeeeeeeeeeee',
      'eeeeeeeeeeeeeeeeeeeeeeee',
    ],
    // mushroom
    [
      'bbbbbbbbbbbbbbbbbbbb777b',
      'bbbbbbbbbbbbbbbbbbbb777b',
      'bbbbbbbbb5445555bbbb777b',
      'bbbbbbb55544555555bbbbbb',
      'bbbbbb5555555554455bbbbb',
      'bbbbb555445555544555bbbb',
      'bbbb55554455555555555bbb',
      'bbbb55555555555555555bbb',
      'bbb5555555554455555555bb',
      'bbb5555555554455554455bb',
      'bbb5544555555555554455bb',
      'bbb5544555555555555555bb',
      'bbbbbbbffffffffffbbbbbbb',
      'bbbbbbbeeeeeeeeeebbbbbbb',
      'bbbbbbbe77eeee77ebbbbbbb',
      'bbbbbbbe77efff77ebbbbbbb',
      'bbbbbbbeeeefffeeebbbbbbb',
      'bd97bbbeeeeff7eeebbd97bb',
      'bb9bbbbeeeefffeeebbb9bbb',
      '8888888eeeefffeee8888888',
      '888888888888888888888888',
      '888888888888888888888888',
      '999999999999999999999999',
      '999999999999999999999999',
    ],
    // rocket
    [
      '000000000000000000000000',
      '000000000000004000000000',
      '004000000005500000000000',
      '000000000055550000004000',
      '000007000555555000000000',
      '000000000555555000000000',
      '000000000344444000000000',
      '000000000344444000000000',
      '000000000344444000000000',
      '0000040003bbb44000070000',
      '0000000003bab44000000000',
      '0000000003bbb44000000000',
      '000000000344444000000040',
      '000000555345544555000000',
      '000070555345544555000000',
      '000000555345544555000000',
      '000000555345544555000000',
      '040000555022220555000000',
      '000000000022220000000000',
      '0000000000666600000ccc00',
      '000000000066660000ccccc0',
      '00000000006776000ccccccc',
      '00040000000770000ccccccc',
      '00000000000000000ccccccc',
    ],
  ];

  static final Map<int, Sprite> _padded = {};

  /// Picture [i] padded to 25x25 (last row/column repeated) for 5x5 boards.
  static Sprite padded25(int i) => _padded[i] ??= [
    for (final row in all[i]) row + row[row.length - 1],
    all[i].last + all[i].last[all[i].last.length - 1],
  ];

  /// Picture [i] sized so it divides evenly into [size] x [size] tiles.
  static Sprite forBoard(int i, int size) => size == 5 ? padded25(i) : all[i];
}

/// A 3x5 digit font as white masks, for tile numbers.
abstract final class SlideDigits {
  static const List<Sprite> masks = [
    ['444', '4.4', '4.4', '4.4', '444'],
    ['.4.', '44.', '.4.', '.4.', '444'],
    ['444', '..4', '444', '4..', '444'],
    ['444', '..4', '.44', '..4', '444'],
    ['4.4', '4.4', '444', '..4', '..4'],
    ['444', '4..', '444', '..4', '444'],
    ['444', '4..', '444', '4.4', '444'],
    ['444', '..4', '.4.', '.4.', '.4.'],
    ['444', '4.4', '444', '4.4', '444'],
    ['444', '4.4', '444', '..4', '444'],
  ];
}
