import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/breath_orb/breath_orb_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class BreathOrbGame extends MiniGame {
  const BreathOrbGame();

  @override
  String get id => 'breath_orb';
  @override
  String get title => 'Breath Orb';
  @override
  String get tagline => 'Breathe along with a glowing orb.';
  @override
  String get howToPlay =>
      'Breathe in as the orb grows.\nHold while it rests, out as it shrinks.\nSoft chimes mark each change.';
  @override
  GameCategory get category => GameCategory.calm;
  @override
  Sprite get iconSprite => const [
    '................',
    '.....cccccc.....',
    '...cc......cc...',
    '..c..aaaaaa..c..',
    '.c..aaaaaaaa..c.',
    '.c.aa44aaaaaa.c.',
    'c.aaa4aaaaaaaa.c',
    'c.aaaaaaaaaaaa.c',
    'c.aaaaaaaaaaaa.c',
    'c.aaaaaaaaaaaa.c',
    '.c.aaaaaaaaaa.c.',
    '.c..aaaaaaaa..c.',
    '..c..aaaaaa..c..',
    '...cc......cc...',
    '.....cccccc.....',
    '................',
  ];

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      BreathOrbView(config: config, onFinish: onFinish);
}
