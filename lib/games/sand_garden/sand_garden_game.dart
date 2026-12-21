import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_painter.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_view.dart';

class SandGardenGame extends MiniGame {
  const SandGardenGame();

  @override
  String get id => 'sand_garden';
  @override
  String get title => 'Sand Garden';
  @override
  String get tagline => 'Rake soft lines into quiet sand.';
  @override
  String get howToPlay =>
      'Drag to rake over the faint dots.\nSwitch to STONE to place stones.\nTap DONE when the goal is reached.';
  @override
  GameCategory get category => GameCategory.calm;
  @override
  bool get hasEndlessMode => true;
  @override
  Sprite get iconSprite => const [
    'ffffffffffffffff',
    'feeeeeeeeeeeeeef',
    'fffffffffffffeef',
    'feeeeeeeeeeefeef',
    'feffffffffeefeef',
    'fefeeeeeeefefeef',
    'fefe1111eefefeef',
    'fefe1331eefefeef',
    'fefe1341eefefeef',
    'fefe1111eefefeef',
    'fefeeeeeeefefeef',
    'feffffffffffefef',
    'feeeeeeeeeeeefef',
    'ffffffffffffffef',
    'feeeeeeeeeeeeeef',
    'ffffffffffffffff',
  ];
  @override
  List<Sprite> get sprites => const [kStone];

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      SandGardenView(config: config, onFinish: onFinish);
}
