import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_pictures.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_view.dart';

class Slide15Game extends MiniGame {
  const Slide15Game();

  @override
  String get id => 'slide_15';
  @override
  String get title => 'Slide 15';
  @override
  String get tagline => 'Slide the tiles back into order.';
  @override
  String get howToPlay =>
      'Tap or swipe a tile next to the gap to slide it.\nRestore the order (or the picture).\nFewer moves = more stars.';
  @override
  GameCategory get category => GameCategory.play;
  @override
  Sprite get iconSprite => const [
    '................',
    '.5555.6666.7777.',
    '.5115.6116.7117.',
    '.5515.6616.7177.',
    '.5555.6666.7777.',
    '................',
    '.8888.bbbb.5555.',
    '.8118.bb1b.5115.',
    '.8818.bbbb.5515.',
    '.8888.bbbb.5555.',
    '................',
    '.6666.7777......',
    '.6116.7117..44..',
    '.6616.7177.4444.',
    '.6666.7777..44..',
    '................',
  ];
  @override
  List<Sprite> get sprites => [...SlidePictures.all, ...SlideDigits.masks];

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.reverse,
    LevelModifier.fog,
    LevelModifier.sharp,
    LevelModifier.bonus,
    LevelModifier.negative,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.reverse => 'Sort from the highest number down',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      Slide15View(config: config, onFinish: onFinish);
}
