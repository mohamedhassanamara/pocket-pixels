import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_sprites.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_view.dart';

class PipeFlowGame extends MiniGame {
  const PipeFlowGame();

  @override
  String get id => 'pipe_flow';
  @override
  String get title => 'Pipe Flow';
  @override
  String get tagline => 'Turn the pipes and water the flowers.';
  @override
  String get howToPlay =>
      'Tap a pipe to turn it.\nLead water from the tap to every flower.\nTwo colors? Do not mix the water!';
  @override
  GameCategory get category => GameCategory.play;
  @override
  Sprite get iconSprite => const [
    '...3bb3.........',
    '...3bb3.........',
    '...3bb3..dd.dd..',
    '...3bb3.dddddd..',
    '...3bb3..d77d...',
    '...3bb3.dd77dd..',
    '...3bb3..dddd...',
    '...3bb3.dd88dd..',
    '...3bb3...88....',
    '...3bb3333883...',
    '...3bbbbbbbb3...',
    '...3bbbbbbbb3...',
    '...3333333333...',
    '................',
    '8888888888888888',
    '9999999999999999',
  ];
  @override
  List<Sprite> get sprites => PipeSprites.all;

  @override
  String? preLevelNote(LevelConfig config) => switch (config.levelIndex) {
    _ when config.mode != LevelMode.normal => null,
    final i when i == LevelConfig.firstAt(12) =>
      'New: bridges!\nOne pipe crosses over\nthe other. The water\ndoes not mix there.',
    final i when i == LevelConfig.firstAt(18) => 'New: two waters!\nGive every flower\nwater of its own color.',
    _ => null,
  };

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.reverse,
    LevelModifier.fog,
    LevelModifier.sharp,
    LevelModifier.bonus,
    LevelModifier.negative,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.reverse => 'Pipes turn the other way',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      PipeFlowView(config: config, onFinish: onFinish);
}
