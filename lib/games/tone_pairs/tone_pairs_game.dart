import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_sprites.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_view.dart';

class TonePairsGame extends MiniGame {
  const TonePairsGame();

  @override
  String get id => 'tone_pairs';
  @override
  String get title => 'Tone Pairs';
  @override
  String get tagline => 'Match bells by ear.';
  @override
  String get howToPlay =>
      'Tap a bell to hear its note.\nFind the bell with the same note.\n'
      'HINTS shows a small pitch bar as well.';
  @override
  GameCategory get category => GameCategory.memory;
  @override
  Sprite get iconSprite => ToneSprites.icon;
  @override
  List<Sprite> get sprites => const [ToneSprites.bell];

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      TonePairsView(config: config, onFinish: onFinish);
}
