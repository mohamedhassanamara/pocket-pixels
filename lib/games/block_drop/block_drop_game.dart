import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_sprites.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class BlockDropGame extends MiniGame {
  const BlockDropGame();

  @override
  String get id => 'block_drop';
  @override
  String get title => 'Block Drop';
  @override
  String get tagline => 'Stack falling blocks, clear full rows.';
  @override
  String get howToPlay =>
      "Tap left/right side to move, middle to turn.\nSwipe down or DROP to slam a block.\nFill rows to clear them; don't top out!";
  @override
  GameCategory get category => GameCategory.play;
  @override
  bool get hasEndlessMode => true;
  @override
  Sprite get iconSprite => const [
    '2..............2',
    '2..............2',
    '2.....cccc.....2',
    '2.....cccc.....2',
    '2...cccccccc...2',
    '2...cccccccc...2',
    '2..............2',
    '2..............2',
    '2..............2',
    '2aaaaaaaa..77772',
    '2aaaaaaaa..77772',
    '2..5555..8877772',
    '2..5555..8877772',
    '2bb..55558888bb2',
    '2bb..55558888bb2',
    '2222222222222222',
  ];
  @override
  List<Sprite> get sprites => BlockSprites.all;

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.upsideDown,
    LevelModifier.swift,
    LevelModifier.marathon,
    LevelModifier.fog,
    LevelModifier.sharp,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.upsideDown => 'Blocks fall upwards',
    LevelModifier.swift => 'Blocks fall faster',
    LevelModifier.marathon => 'A longer mission',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      BlockDropView(config: config, onFinish: onFinish);
}
