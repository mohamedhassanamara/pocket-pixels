import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/light_flip/light_flip_view.dart';

class LightFlipGame extends MiniGame {
  const LightFlipGame();

  @override
  String get id => 'light_flip';
  @override
  String get title => 'Light Flip';
  @override
  String get tagline => 'Switch every light off.';
  @override
  String get howToPlay =>
      'Tap a tile to flip it and its 4 neighbours.\nTurn every light off.\nMatch PAR moves for 3 stars.';
  @override
  GameCategory get category => GameCategory.play;
  @override
  Sprite get iconSprite => const [
    '................',
    '.66666.22222.66.',
    '.67776.21112.67.',
    '.67476.21112.67.',
    '.67776.21112.67.',
    '.66666.22222.66.',
    '................',
    '.22222.66666.22.',
    '.21112.67776.21.',
    '.21112.67476.21.',
    '.21112.67776.21.',
    '.22222.66666.22.',
    '................',
    '.66666.22222.66.',
    '.67776.21112.67.',
    '.66666.22222.66.',
  ];
  @override
  List<Sprite> get sprites => [Symbols.masks[3]];

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.reverse,
    LevelModifier.fog,
    LevelModifier.sway,
    LevelModifier.sharp,
    LevelModifier.bonus,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.reverse => 'A tap flips the corners, not the sides',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      LightFlipView(config: config, onFinish: onFinish);
}
