import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_sprites.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_view.dart';

class KoiPondGame extends MiniGame {
  const KoiPondGame();

  @override
  String get id => 'koi_pond';
  @override
  String get title => 'Koi Pond';
  @override
  String get tagline => 'Feed the koi and lead them home.';
  @override
  String get howToPlay =>
      'Tap the water to drop food.\nLead each koi to the lily of its color.\nZen mode: a free pond, tap DONE.';
  @override
  GameCategory get category => GameCategory.calm;
  @override
  bool get hasEndlessMode => true;
  @override
  Sprite get iconSprite => const [
    '.aaaaaaaaaaaaaa.',
    'aaaaaaaaaaa4aaaa',
    'aaa4aaaaaaaaaaaa',
    'aaaaaaaa6666aaaa',
    'a66aa666644666aa',
    'a666664466666066',
    'aa66664446666666',
    'a666666666446066',
    'a66aa666644666aa',
    'aaaaaaaa6666aaaa',
    'aaaaaaaaaaaaaaaa',
    'aaaa88dd88aaaaaa',
    'aaa88d77d888aa4a',
    'aaa888dd8888aaaa',
    'aaaa888888aaaaaa',
    '.aaaaaaaaaaaaaa.',
  ];
  @override
  List<Sprite> get sprites => pondStaticSprites;

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      KoiPondView(config: config, onFinish: onFinish);
}
