import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_view.dart';

class TidyUpGame extends MiniGame {
  const TidyUpGame();

  @override
  String get id => 'tidy_up';
  @override
  String get title => 'Tidy Up';
  @override
  String get tagline => 'Put every little thing in its place.';
  @override
  String get howToPlay =>
      'Drag items from the pile to the shelf.\nMatch the shape and the symbol.\nNo timer: take it slow.';
  @override
  GameCategory get category => GameCategory.calm;
  @override
  Sprite get iconSprite => const [
    '................',
    '.ffffffffffffff.',
    '.f..aa....cc..f.',
    '.f..aa...ccc..f.',
    '.ffffffffffffff.',
    '.f.ee..dd.....f.',
    '.f.ee..dd..33.f.',
    '.ffffffffffffff.',
    '.f............f.',
    '.f............f.',
    '................',
    '.........cc.....',
    '...aa....c......',
    '...aa..eeeee....',
    '.......eeeee....',
    '................',
  ];
  @override
  List<Sprite> get sprites => Symbols.masks;

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      TidyUpView(config: config, onFinish: onFinish);
}
