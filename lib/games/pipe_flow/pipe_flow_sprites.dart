import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// Palette index of each water colour.
const List<int> kWaterColors = [P.blue, P.orange];

/// Shape-mode symbol of each water colour: drop and diamond.
const List<int> kWaterSymbols = [4, 14];

/// `x` becomes the water colour the art belongs to.
const Sprite _bud = [
  '...000000...',
  '..0xxxxxx0..',
  '.0xxffffxx0.',
  '0xxffffffxx0',
  '0xff8ff8ffx0',
  '0xff8888ffx0',
  '0xfff88fffx0',
  '0xfff88fffx0',
  '0xxff88ffxx0',
  '.0xxffffxx0.',
  '..0xxxxxx0..',
  '...000000...',
];

const Sprite _flower = [
  '...000000...',
  '..0xxxxxx0..',
  '.0xx4444xx0.',
  '0xx844448xx0',
  '0x44477444x0',
  '0x44777744x0',
  '0x44777744x0',
  '0x44477444x0',
  '0xx844448xx0',
  '.0xx4444xx0.',
  '..0xxxxxx0..',
  '...000000...',
];

const Sprite _tap = [
  '..00000000..',
  '.0444444440.',
  '044xxxxxx440',
  '04xxxxxxxx40',
  '04xx44xxxx40',
  '04xx4xxxxx40',
  '04xxxxxxxx40',
  '04xxxxxxxx40',
  '04xxxxxxxx40',
  '044xxxxxx440',
  '.0444444440.',
  '..00000000..',
];

List<Sprite> _dye(Sprite art) => [
  for (final c in kWaterColors) [for (final r in art) r.replaceAll('x', c.toRadixString(16))],
];

abstract final class PipeSprites {
  static final List<Sprite> bud = _dye(_bud);
  static final List<Sprite> flower = _dye(_flower);
  static final List<Sprite> source = _dye(_tap);
  static final List<Sprite> all = [...bud, ...flower, ...source];
}
