import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_pairs/pixel_pairs_view.dart';

class PixelPairsGame extends MiniGame {
  const PixelPairsGame();

  @override
  String get id => 'pixel_pairs';
  @override
  String get title => 'Pixel Pairs';
  @override
  String get tagline => 'Flip cards, find the matching pairs.';
  @override
  String get howToPlay => 'Tap two cards to flip them.\nMatching pairs stay up.\nFewer misses = more stars.';
  @override
  GameCategory get category => GameCategory.memory;
  @override
  Sprite get iconSprite => const [
    '................',
    '.cccccc.........',
    '.c4444c.........',
    '.c4cc4c..222222.',
    '.c4cc4c..2cccc2.',
    '.c4444c..2c22c2.',
    '.c4444c..2c22c2.',
    '.c4cc4c..2cccc2.',
    '.c4cc4c..2c22c2.',
    '.c4444c..2c22c2.',
    '.cccccc..2cccc2.',
    '.........222222.',
    '................',
    '..5.5...........',
    '..555...........',
    '...5............',
  ];
  @override
  List<Sprite> get sprites => Symbols.masks;

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.swift,
    LevelModifier.sway,
    LevelModifier.sharp,
    LevelModifier.bonus,
    LevelModifier.negative,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.swift => 'Missed cards turn back sooner',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      PixelPairsView(config: config, onFinish: onFinish);
}
