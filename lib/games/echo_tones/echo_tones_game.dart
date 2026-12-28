import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/echo_tones/echo_tones_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class EchoTonesGame extends MiniGame {
  const EchoTonesGame();

  @override
  String get id => 'echo_tones';
  @override
  String get title => 'Echo Tones';
  @override
  String get tagline => 'Watch the pads sing, then sing it back.';
  @override
  String get howToPlay =>
      'Watch the pads light up with tones.\nTap them back in the same order.\nEach round adds a note. 3 lives.';
  @override
  GameCategory get category => GameCategory.memory;
  @override
  Sprite get iconSprite => const [
    '................',
    '.aaaaaa..dddddd.',
    '.a....a..d....d.',
    '.a.aa.a..d.dd.d.',
    '.a.aa.a..d.dd.d.',
    '.a....a..d....d.',
    '.aaaaaa..dddddd.',
    '................',
    '................',
    '.777777..bbbbbb.',
    '.744447..b....b.',
    '.744447..b.bb.b.',
    '.744447..b.bb.b.',
    '.744447..b....b.',
    '.777777..bbbbbb.',
    '................',
  ];
  @override
  List<Sprite> get sprites => EchoShapes.masks;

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
    LevelModifier.swift => 'The pads play faster',
    LevelModifier.marathon => 'The song starts shorter: more rounds',
    LevelModifier.reverse => 'Tap it back from the last note',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      EchoTonesView(config: config, onFinish: onFinish);
}
