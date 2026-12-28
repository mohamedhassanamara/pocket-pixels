import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/n_back_blocks/n_back_blocks_logic.dart';
import 'package:pocket_pixels/games/n_back_blocks/n_back_blocks_view.dart';

class NBackBlocksGame extends MiniGame {
  const NBackBlocksGame();

  @override
  String get id => 'n_back_blocks';
  @override
  String get title => 'N-Back Blocks';
  @override
  String get tagline => 'Did the block land here N steps ago?';
  @override
  String get howToPlay =>
      'A block appears in the grid each step.\nTap MATCH if it is in the same spot as N steps ago.\nStay quiet when it is not.';
  @override
  GameCategory get category => GameCategory.memory;
  @override
  Sprite get iconSprite => const [
    '................',
    '.2222.2222.2222.',
    '.2..2.2..2.2..2.',
    '.2..2.2..2.2..2.',
    '.2222.2222.2222.',
    '................',
    '.2222.cccc.2222.',
    '.2..2.c44c.2..2.',
    '.2..2.cccc.2..2.',
    '.2222.cccc.2222.',
    '................',
    '.2222.2222.2222.',
    '.2..2.2..2.2..2.',
    '.2..2.2..2.2..2.',
    '.2222.2222.2222.',
    '................',
  ];

  @override
  String? preLevelNote(LevelConfig config) {
    final n = NBackGenerator.nFor(config.tier);
    final back = switch (n) {
      1 => 'the step just before',
      2 => 'two steps ago (skip one)',
      _ => 'three steps ago (skip two)',
    };
    return '$n-BACK\n\nBlocks appear one at a time. Tap MATCH when the block is in the same spot as $back.'
        '\n\nIf it is not, do nothing.';
  }

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.swift,
    LevelModifier.marathon,
    LevelModifier.decoys,
    LevelModifier.sharp,
    LevelModifier.negative,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.swift => 'The blocks come faster',
    LevelModifier.marathon => 'Eight more blocks',
    LevelModifier.decoys => 'A hollow block lights up too: ignore it',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      NBackBlocksView(config: config, onFinish: onFinish);
}
