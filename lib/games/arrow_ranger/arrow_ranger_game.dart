import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_sprites.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class ArrowRangerGame extends MiniGame {
  const ArrowRangerGame();

  @override
  String get id => 'arrow_ranger';
  @override
  String get title => 'Arrow Ranger';
  @override
  String get tagline => 'Guard the gate, one arrow at a time.';
  @override
  String get howToPlay => 'Drag to aim, let go to shoot.\nHold a moment for a full draw.\nKeep every foe off the gate!';
  @override
  GameCategory get category => GameCategory.adventure;
  @override
  Sprite get iconSprite => const [
    '................',
    '.....ffff.......',
    '...ff....4......',
    '..f......4......',
    '.f.......4......',
    '.f.......4....4.',
    'f........4...444',
    '7eeeeeeeeeeeeee4',
    'f........4...444',
    '.f.......4....4.',
    '.f.......4......',
    '..f......4......',
    '...ff....4......',
    '.....ffff.......',
    '................',
    '................',
  ];
  @override
  List<Sprite> get sprites => RangerSprites.all;

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      ArrowRangerView(config: config, onFinish: onFinish);
}
