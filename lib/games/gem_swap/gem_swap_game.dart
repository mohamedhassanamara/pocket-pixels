import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_sprites.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_view.dart';

class GemSwapGame extends MiniGame {
  const GemSwapGame();

  @override
  String get id => 'gem_swap';
  @override
  String get title => 'Gem Swap';
  @override
  String get tagline => 'Swap gems, melt ice, drop acorns.';
  @override
  String get howToPlay =>
      'Swap two neighbours to line up three.\nMeet the goal before the moves run out.\n'
      'Four or more leave a burst gem.';
  @override
  GameCategory get category => GameCategory.play;
  @override
  Sprite get iconSprite => GemSprites.icon;
  @override
  List<Sprite> get sprites => const [...GemSprites.gems, GemSprites.acorn, GemSprites.burst];

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.upsideDown,
    LevelModifier.swift,
    LevelModifier.fog,
    LevelModifier.sharp,
    LevelModifier.bonus,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.upsideDown => 'The gems fall upwards',
    LevelModifier.swift => 'Fewer moves',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      GemSwapView(config: config, onFinish: onFinish);
}
