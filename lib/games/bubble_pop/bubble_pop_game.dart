import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_sprites.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class BubblePopGame extends MiniGame {
  const BubblePopGame();

  @override
  String get id => 'bubble_pop';
  @override
  String get title => 'Bubble Pop';
  @override
  String get tagline => 'Pop drifting bubbles, slow and easy.';
  @override
  String get howToPlay =>
      'Tap bubbles that match the target.\nOther pops are harmless.\nZen mode: pop anything, tap DONE.';
  @override
  GameCategory get category => GameCategory.calm;
  @override
  bool get hasEndlessMode => true;
  @override
  Sprite get iconSprite => const [
    '................',
    '..........aaa...',
    '.........a.4.a..',
    '.........a...a..',
    '...cccc...aaa...',
    '..c4...c........',
    '.c.4....c.......',
    '.c......c...dd..',
    '.c......c..d4.d.',
    '..c....c...d..d.',
    '...cccc.....dd..',
    '................',
    '......aa........',
    '.....a..a.......',
    'eeeeeeaaeeeeeeee',
    'eeeeeeeeeeeeeeee',
  ];
  @override
  List<Sprite> get sprites => [...bubbleSprites, ...Symbols.masks];

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      BubblePopView(config: config, onFinish: onFinish);
}
