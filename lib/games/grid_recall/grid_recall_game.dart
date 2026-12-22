import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/grid_recall/grid_recall_view.dart';

class GridRecallGame extends MiniGame {
  const GridRecallGame();

  @override
  String get id => 'grid_recall';
  @override
  String get title => 'Grid Recall';
  @override
  String get tagline => 'A pattern flashes. Tap it back.';
  @override
  String get howToPlay =>
      'Some cells light up for a moment.\nTap every cell that was lit.\nFewer wrong taps = more stars.';
  @override
  GameCategory get category => GameCategory.memory;
  @override
  Sprite get iconSprite => const [
    '................',
    '.2222.2222.2222.',
    '.2112.2cc2.2112.',
    '.2112.2cc2.2112.',
    '.2222.2222.2222.',
    '................',
    '.2222.2222.2222.',
    '.2cc2.2112.2cc2.',
    '.2cc2.2112.2cc2.',
    '.2222.2222.2222.',
    '................',
    '.2222.2222.2222.',
    '.2112.2cc2.2112.',
    '.2112.2cc2.2112.',
    '.2222.2222.2222.',
    '................',
  ];

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.swift,
    LevelModifier.decoys,
    LevelModifier.marathon,
    LevelModifier.reverse,
    LevelModifier.sharp,
    LevelModifier.negative,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.swift => 'The flash is shorter',
    LevelModifier.decoys => 'Two more hollow cells: leave them out',
    LevelModifier.marathon => 'Two more rounds',
    LevelModifier.reverse => 'The board turns upside down after the flash',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      GridRecallView(config: config, onFinish: onFinish);
}
