import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_shapes.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_sprites.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_view.dart';

class LanternDriftGame extends MiniGame {
  const LanternDriftGame();

  @override
  String get id => 'lantern_drift';
  @override
  String get title => 'Lantern Drift';
  @override
  String get tagline => 'Fill a night sky with paper lanterns.';
  @override
  String get howToPlay =>
      'Tap to let a lantern go.\nBrush the air beside it to nudge it along.\n'
      'Guide one to every star. There is no hurry.';
  @override
  GameCategory get category => GameCategory.calm;
  @override
  bool get hasEndlessMode => true;
  @override
  Sprite get iconSprite => LanternSprites.icon;
  @override
  BonusWorld get bonusWorld => BonusWorld('Old Sky', kSkyShapes.length);
  @override
  List<Sprite> get sprites => LanternSprites.all;

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      LanternDriftView(config: config, onFinish: onFinish);
}
