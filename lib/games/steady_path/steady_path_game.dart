import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/steady_path/steady_path_view.dart';

class SteadyPathGame extends MiniGame {
  const SteadyPathGame();

  @override
  String get id => 'steady_path';
  @override
  String get title => 'Steady Path';
  @override
  String get tagline => 'Trace the corridor without touching walls.';
  @override
  String get howToPlay =>
      'Touch the green START pad.\nSlide your finger to the flag.\nTouch a wall and you start over.';
  @override
  GameCategory get category => GameCategory.focus;
  @override
  Sprite get iconSprite => const [
    '2222222222222222',
    '2888222222222222',
    '2888222222222222',
    '2bb0222222222222',
    '22b0222222222222',
    '22b0000000002222',
    '22bbbbbbbb402222',
    '2222222222002222',
    '2222222222002222',
    '2222000000002222',
    '2222000000002222',
    '2222002222222222',
    '2222000000776222',
    '2222000000776222',
    '2222222222667222',
    '2222222222222222',
  ];

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.upsideDown,
    LevelModifier.swift,
    LevelModifier.fog,
    LevelModifier.sharp,
    LevelModifier.negative,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.upsideDown => 'The way leads up, not down',
    LevelModifier.swift => 'Less time for three stars',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      SteadyPathView(config: config, onFinish: onFinish);
}
