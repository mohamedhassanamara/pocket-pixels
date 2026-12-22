import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_sprites.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class ArrowFlankerGame extends MiniGame {
  const ArrowFlankerGame();

  @override
  String get id => 'arrow_flanker';
  @override
  String get title => 'Arrow Flanker';
  @override
  String get tagline => 'Only the middle arrow matters.';
  @override
  String get howToPlay =>
      'Five arrows appear in a row.\nTap the direction of the MIDDLE one.\nIgnore the arrows around it.';
  @override
  GameCategory get category => GameCategory.focus;
  @override
  Sprite get iconSprite => const [
    '................',
    '................',
    '................',
    '..4......6...4..',
    '.44.....66..44..',
    '4444...6666.4444',
    '.44.....66..44..',
    '..4......6...4..',
    '................',
    '........66......',
    '................',
    '..bbbbb..bbbbb..',
    '..bb4bb..bb4bb..',
    '..b44bb..bb44b..',
    '..bb4bb..bb4bb..',
    '..bbbbb..bbbbb..',
  ];
  @override
  List<Sprite> get sprites => FlankerSprites.all;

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
    LevelModifier.swift => 'Less time per row',
    LevelModifier.decoys => 'Nearly every row tries to mislead you',
    LevelModifier.marathon => 'Eight more rows',
    LevelModifier.reverse => 'Tap the opposite direction',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      ArrowFlankerView(config: config, onFinish: onFinish);
}
