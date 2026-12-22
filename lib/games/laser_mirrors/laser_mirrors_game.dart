import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_sprites.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_view.dart';

class LaserMirrorsGame extends MiniGame {
  const LaserMirrorsGame();

  @override
  String get id => 'laser_mirrors';
  @override
  String get title => 'Laser Mirrors';
  @override
  String get tagline => 'Bend one beam through every crystal.';
  @override
  String get howToPlay =>
      'Tap a mirror to turn it.\nYellow ones split the beam in two.\n'
      'Tap a frame to place a loose mirror.\nLight every crystal.';
  @override
  GameCategory get category => GameCategory.play;
  @override
  Sprite get iconSprite => LaserSprites.icon;
  @override
  List<Sprite> get sprites => LaserSprites.all;

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.upsideDown,
    LevelModifier.fog,
    LevelModifier.sharp,
    LevelModifier.bonus,
    LevelModifier.negative,
  ];

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      LaserMirrorsView(config: config, onFinish: onFinish);
}
