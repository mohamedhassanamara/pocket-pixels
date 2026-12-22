import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_sprites.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_view.dart';

class TrailRecallGame extends MiniGame {
  const TrailRecallGame();

  @override
  String get id => 'trail_recall';
  @override
  String get title => 'Trail Recall';
  @override
  String get tagline => 'Walk the same path from memory.';
  @override
  String get howToPlay =>
      'Watch the hiker walk a trail.\nThen trace the same steps with a finger.\n'
      'Later trails cross their own path.';
  @override
  GameCategory get category => GameCategory.memory;
  @override
  Sprite get iconSprite => TrailSprites.icon;
  @override
  List<Sprite> get sprites => const [TrailSprites.walker, TrailSprites.flag];

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.swift,
    LevelModifier.marathon,
    LevelModifier.reverse,
    LevelModifier.sharp,
    LevelModifier.negative,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.swift => 'The hiker walks faster',
    LevelModifier.marathon => 'Five trails instead of three',
    LevelModifier.reverse => 'Walk from the flag back to the start',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      TrailRecallView(config: config, onFinish: onFinish);
}
