import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_sprites.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_view.dart';

class SkyRuinsGame extends MiniGame {
  const SkyRuinsGame();

  @override
  String get id => 'sky_ruins';
  @override
  String get title => 'Sky Ruins';
  @override
  String get tagline => 'Run and jump through old stones.';
  @override
  String get howToPlay => 'Jump, then jump again in the air.\nSlide down walls and kick off.\nMore gems = more stars!';
  @override
  GameCategory get category => GameCategory.adventure;
  @override
  Sprite get iconSprite => const [
    'bbbbbbbbbbbbbbbb',
    'bb44bbbbbbbbbbbb',
    'b44444bbbb55bbbb',
    'bbbbbbbbb5445bbb',
    'bbbbbbbbb54d5bbb',
    'bbbbbbbbbb55bbbb',
    'bbbbbbbbbbbbbbbb',
    'bbb88888bbbbbbbb',
    'bbbeefeebbbbbbbb',
    'bbbbffffbbb88888',
    'bbbbbffbbbbeefee',
    'bbbbbbbbbbbffeff',
    '888888bbbbbeefee',
    'eefeeebbbbbffeff',
    'ffefffbbbbbeefee',
    'eefeeebbbbbffeff',
  ];
  @override
  List<Sprite> get sprites => SkySprites.all;

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      SkyRuinsView(config: config, onFinish: onFinish);
}
