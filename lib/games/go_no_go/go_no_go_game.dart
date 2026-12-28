import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_sprites.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_view.dart';

class GoNoGoGame extends MiniGame {
  const GoNoGoGame();

  @override
  String get id => 'go_no_go';
  @override
  String get title => 'Go / No-Go';
  @override
  String get tagline => 'Tap the friends, hold back on the rest.';
  @override
  String get howToPlay =>
      'Tap the round smiley as fast as you can.\nDo NOT tap spiky or horned critters.\nWatch the shape, not just the colour.';
  @override
  GameCategory get category => GameCategory.focus;
  @override
  Sprite get iconSprite => const [
    '................',
    '..6666..........',
    '.677776.........',
    '67077076........',
    '67777776........',
    '67000076........',
    '.677776.........',
    '..6666..........',
    '..........5..5..',
    '...........55...',
    '.........555555.',
    '..........5115..',
    '.........555555.',
    '..........5555..',
    '...........55...',
    '..........5..5..',
  ];
  @override
  List<Sprite> get sprites => GoNoGoSprites.all;

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.swift,
    LevelModifier.decoys,
    LevelModifier.marathon,
    LevelModifier.reverse,
    LevelModifier.sharp,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.swift => 'Critters leave sooner',
    LevelModifier.decoys => 'Every wrong critter is a look-alike',
    LevelModifier.marathon => 'Ten more critters',
    LevelModifier.reverse => 'Tap all but the smiley',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      GoNoGoView(config: config, onFinish: onFinish);
}
