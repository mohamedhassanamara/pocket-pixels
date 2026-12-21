import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_generator.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_sprites.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_view.dart';

class TacticsCampGame extends MiniGame {
  const TacticsCampGame();

  @override
  String get id => 'tactics_camp';
  @override
  String get title => 'Tactics Camp';
  @override
  String get tagline => 'You, a turtle and an owl versus socks.';
  @override
  String get howToPlay =>
      'Tap a friend, then a dotted tile to move.\n'
      'Tap a marked foe to hit it.\n'
      'Bushes soften hits. Mud is slow. Win before the turns run out.';
  @override
  GameCategory get category => GameCategory.adventure;
  @override
  Sprite get iconSprite => const [
    '9999999999999999',
    '9999999779999999',
    '9999997667999989',
    '9899976666799999',
    '9999976226799999',
    '9999766226679999',
    '9999762222679999',
    '9997662222667999',
    '9997622222267999',
    '9976622222266799',
    '9976222222226799',
    '9766222222226679',
    '9777777777777779',
    '99999f9999f99999',
    '989956599f6f9989',
    '9999999999999999',
  ];
  @override
  List<Sprite> get sprites => CampSprites.all;

  static const _notes = {
    1: 'Moss is sturdy and likes to stand in front. Zuzu hits from 3 tiles away and flies over rocks.',
    2: 'New: Conehead.\nThrows things from 3 tiles away. Very rude.',
    3: 'New: mud.\nIt takes 2 steps to enter. Zuzu does not mind.',
    7: 'New: Pillowpuff.\nSlow and soft, but takes a while to fluff out.',
  };

  @override
  String? preLevelNote(LevelConfig config) {
    if (config.mission != null) return null;
    final tier = TacticsGenerator.tierOf(config);
    if (tier % 10 == 9) return 'Big Kettle leads this squad.\nIt is boiling. Keep Zuzu out of reach.';
    return _notes[tier];
  }

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      TacticsCampView(config: config, onFinish: onFinish);
}
