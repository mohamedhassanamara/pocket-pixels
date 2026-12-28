import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_sprites.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class BrickBounceGame extends MiniGame {
  const BrickBounceGame();

  @override
  String get id => 'brick_bounce';
  @override
  String get title => 'Brick Bounce';
  @override
  String get tagline => 'Bounce the ball, smash every brick.';
  @override
  String get howToPlay => 'Drag to move the paddle.\nLift your finger to launch.\nCatch capsules for power-ups.';
  @override
  GameCategory get category => GameCategory.play;
  @override
  bool get hasEndlessMode => true;
  @override
  Sprite get iconSprite => const [
    '................',
    '.5555.6666.7777.',
    '.5555.6666.7777.',
    '................',
    '.8888.bbbb.dddd.',
    '.8888.bbbb.dddd.',
    '................',
    '.aaaa...........',
    '.aaaa...........',
    '................',
    '........44......',
    '.......4444.....',
    '.......4443.....',
    '........33......',
    '....6bbbbbbbb6..',
    '.....11111111...',
  ];
  @override
  List<Sprite> get sprites => BrickSprites.all;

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
    LevelModifier.upsideDown => 'The wall stands at the bottom',
    LevelModifier.swift => 'A faster ball',
    LevelModifier.marathon => 'A sturdier wall',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      BrickBounceView(config: config, onFinish: onFinish);
}
