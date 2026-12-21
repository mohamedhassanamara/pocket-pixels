import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/boss_duel/boss_data.dart';
import 'package:pocket_pixels/games/boss_duel/boss_duel_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class BossDuelGame extends MiniGame {
  const BossDuelGame();

  @override
  String get id => 'boss_duel';
  @override
  String get title => 'Boss Duel';
  @override
  String get tagline => 'Dodge the big move, then strike.';
  @override
  String get howToPlay =>
      'Watch where the attack will land.\nDodge left, right or jump over it.\nStrike while the boss is dizzy!';
  @override
  GameCategory get category => GameCategory.adventure;
  @override
  Sprite get iconSprite => const [
    '................',
    '..7..7..7.......',
    '..7777777.......',
    '..5555555.......',
    '.555555555......',
    '.544555445....4.',
    '.540555045...44.',
    '.555555555..44..',
    '.550000055.44...',
    '.554040455644...',
    '..5555555.66....',
    '...55.55.6.6....',
    '........f.......',
    '.......f........',
    '................',
    '..222222222222..',
  ];
  @override
  List<Sprite> get sprites => BossData.sprites;

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      BossDuelView(config: config, onFinish: onFinish);
}
