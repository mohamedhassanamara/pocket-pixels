import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_levels.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_sprites.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class CratePushGame extends MiniGame {
  const CratePushGame();

  @override
  String get id => 'crate_push';
  @override
  String get title => 'Crate Push';
  @override
  String get tagline => 'Push every crate onto a target.';
  @override
  String get howToPlay =>
      'Swipe or use the pad to walk.\nPush crates onto the pink marks (no pulling!).\nUndo and restart are free.';
  @override
  GameCategory get category => GameCategory.play;
  @override
  Sprite get iconSprite => const [
    '2222222222222222',
    '2333333333333332',
    '23......d..d...2',
    '23.......dd....2',
    '23.......dd....2',
    '23..bbbb.d..d..2',
    '23.bbbbbb......2',
    '23.e4ee4e66666.2',
    '23..eeee.6eee6.2',
    '23.5555556f6f6.2',
    '23.5555556e6e6.2',
    '23..5..5.6f6f6.2',
    '23..1..1.6eee6.2',
    '23.......fffff.2',
    '2333333333333332',
    '2222222222222222',
  ];
  @override
  BonusWorld get bonusWorld => BonusWorld('Classic', crateLevels.length);
  @override
  List<Sprite> get sprites => [...CrateSprites.all, Symbols.masks[1]];

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.upsideDown,
    LevelModifier.fog,
    LevelModifier.sharp,
    LevelModifier.bonus,
    LevelModifier.negative,
  ];

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      CratePushView(config: config, onFinish: onFinish);
}
