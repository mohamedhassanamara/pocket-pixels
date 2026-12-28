import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/color_clash/color_clash_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class ColorClashGame extends MiniGame {
  const ColorClashGame();

  @override
  String get id => 'color_clash';
  @override
  String get title => 'Color Clash';
  @override
  String get tagline => 'Name the ink, not the word.';
  @override
  String get howToPlay =>
      'A colour word appears in some ink.\nTap the button matching the INK colour.\nShape mode: match the shape instead.';
  @override
  GameCategory get category => GameCategory.focus;
  @override
  Sprite get iconSprite => const [
    '................',
    '..bbbbbb........',
    '..bb...bb.......',
    '..bb...bb.......',
    '..bbbbbb........',
    '..bb.bb.........',
    '..bb..bb........',
    '..bb...bb.......',
    '................',
    '................',
    '.5555..bbbb..888',
    '.5555..bbbb..888',
    '.5555..bbbb..888',
    '.5555..bbbb..888',
    '.......4444.....',
    '................',
  ];
  @override
  List<Sprite> get sprites => Symbols.masks;

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.swift,
    LevelModifier.marathon,
    LevelModifier.reverse,
    LevelModifier.sharp,
    LevelModifier.sway,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.swift => 'Less time per word',
    LevelModifier.marathon => 'Eight more words',
    LevelModifier.reverse => 'Tap the word, not its ink',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      ColorClashView(config: config, onFinish: onFinish);
}
