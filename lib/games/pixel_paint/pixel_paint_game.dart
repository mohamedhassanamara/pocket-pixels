import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_painter.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_pictures.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_view.dart';

class PixelPaintGame extends MiniGame {
  const PixelPaintGame();

  @override
  String get id => 'pixel_paint';
  @override
  String get title => 'Pixel Paint';
  @override
  String get tagline => 'Paint by number, reveal a cute picture.';
  @override
  String get howToPlay =>
      'Pick a number from the palette.\nTap or drag over cells with that number.\nFill them all to reveal the picture.';
  @override
  GameCategory get category => GameCategory.calm;
  @override
  Sprite get iconSprite => const [
    '................',
    '.1111111111.....',
    '.1aa3a3cc31.....',
    '.1aaa3ccc31.....',
    '.13a3dd3c31.....',
    '.133ddd3331.....',
    '.1333d33331..ff.',
    '.1111111111.ff..',
    '...........ff...',
    '..........ff....',
    '.........ee.....',
    '........eee.....',
    '.......eee......',
    '.......ee.......',
    '................',
    '................',
  ];
  @override
  List<Sprite> get sprites => [...kDigitsDim, ...kDigitsBright];

  @override
  BonusWorld get bonusWorld => BonusWorld('Gallery', kPaintPictures.length);

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      PixelPaintView(config: config, onFinish: onFinish);
}
