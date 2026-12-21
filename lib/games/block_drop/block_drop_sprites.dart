import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// Board geometry in logical pixels (the game is 180x320).
abstract final class BD {
  static const double cell = 12;
  static const double boardX = 4;
  static const double boardY = 28;
  static const double panelX = 130;
  static const double previewY = 44;
  static const double previewCell = 8;
  static const double buttonsY = 274;
  static const double buttonH = 42;
}

Sprite _cell(String body, {String hi = '4', String lo = '1'}) => [
  '${hi * 11}$body',
  '$hi$hi${body * 9}$lo',
  for (var y = 2; y < 10; y++) '$hi${body * 10}$lo',
  '$hi${body * 10}$lo',
  '$body${lo * 11}',
];

abstract final class BlockSprites {
  /// Palette digit per shape (bar, square, tee, step R, step L, hook L,
  /// hook R) plus junk rows at index 7.
  static const shapeHex = ['a', '7', 'c', '8', '5', 'b', '6', '3'];

  static final List<Sprite> cells = [for (final h in shapeHex) _cell(h, lo: h == '3' ? '2' : '1')];

  static final Sprite ghost = [
    '222222222222',
    '2..........2',
    for (var y = 2; y < 10; y++) '2..........2',
    '2..........2',
    '222222222222',
  ];

  static List<Sprite> get all => [...cells, ghost];
}
