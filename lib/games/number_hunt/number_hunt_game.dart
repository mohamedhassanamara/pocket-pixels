import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/number_hunt/number_hunt_view.dart';

class NumberHuntGame extends MiniGame {
  const NumberHuntGame();

  @override
  String get id => 'number_hunt';
  @override
  String get title => 'Number Hunt';
  @override
  String get tagline => 'Find every number in order, fast.';
  @override
  String get howToPlay => 'Tap the numbers from 1 upward.\nWrong taps add 2 seconds.\nIgnore the tile colours.';
  @override
  GameCategory get category => GameCategory.focus;
  @override
  Sprite get iconSprite => const [
    '2222222222222222',
    '2111121111211112',
    '2144121441214412',
    '2144121441214412',
    '2111121111211112',
    '2222222222222222',
    '2111126666211112',
    '2144126446214412',
    '2144126446214412',
    '2111126666211112',
    '2222222222222222',
    '21111211112bbbb2',
    '21441214412b44b2',
    '21441214412b44b2',
    '21111211112bbbb2',
    '2222222222222222',
  ];

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      NumberHuntView(config: config, onFinish: onFinish);
}
