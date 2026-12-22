import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_sprites.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_view.dart';

class QuickCountGame extends MiniGame {
  const QuickCountGame();

  @override
  String get id => 'quick_count';
  @override
  String get title => 'Quick Count';
  @override
  String get tagline => 'Count the crowd in a blink.';
  @override
  String get howToPlay =>
      'A crowd of animals appears for a moment.\nCount the one shown at the top.\n'
      'Watch out: some look alike.';
  @override
  GameCategory get category => GameCategory.focus;
  @override
  Sprite get iconSprite => CountSprites.icon;
  @override
  List<Sprite> get sprites => CountSprites.animals;

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.swift,
    LevelModifier.decoys,
    LevelModifier.marathon,
    LevelModifier.sharp,
    LevelModifier.fog,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.swift => 'The crowd leaves sooner',
    LevelModifier.decoys => 'Many more look-alikes',
    LevelModifier.marathon => 'Two more crowds',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      QuickCountView(config: config, onFinish: onFinish);
}
