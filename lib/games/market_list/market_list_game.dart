import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/market_list/market_list_sprites.dart';
import 'package:pocket_pixels/games/market_list/market_list_view.dart';

class MarketListGame extends MiniGame {
  const MarketListGame();

  @override
  String get id => 'market_list';
  @override
  String get title => 'Market List';
  @override
  String get tagline => 'Memorise the shopping list, then fill the basket.';
  @override
  String get howToPlay =>
      'Remember the foods on the list.\nTap them on the shelf, skip the decoys.\nLater lists must be picked in order.';
  @override
  GameCategory get category => GameCategory.memory;
  @override
  Sprite get iconSprite => const [
    '................',
    '..4444444444....',
    '..4111111114....',
    '..41cc1cccc4....',
    '..4111111114....',
    '..41cc1ccc14....',
    '..4111111114....',
    '..41cc1cc114....',
    '..4111111114.f..',
    '..4444444444f...',
    '......5555.f....',
    '.....555555.....',
    '.....545555.....',
    '.....555555.....',
    '......5555......',
    '................',
  ];
  @override
  List<Sprite> get sprites => Foods.sprites;

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.swift,
    LevelModifier.reverse,
    LevelModifier.sharp,
    LevelModifier.bonus,
    LevelModifier.fog,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.swift => 'Less time with the list',
    LevelModifier.reverse => 'Pick the last food first',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      MarketListView(config: config, onFinish: onFinish);
}
