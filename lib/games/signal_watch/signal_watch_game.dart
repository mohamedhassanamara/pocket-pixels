import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_sprites.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_view.dart';

class SignalWatchGame extends MiniGame {
  const SignalWatchGame();

  @override
  String get id => 'signal_watch';
  @override
  String get title => 'Signal Watch';
  @override
  String get tagline => 'Stay sharp for the rare signal.';
  @override
  String get howToPlay =>
      'A radar shows one blip at a time.\nTap anywhere when you see the double diamond.\nLet every other shape pass.';
  @override
  GameCategory get category => GameCategory.focus;
  @override
  Sprite get iconSprite => SignalSprites.icon;
  @override
  List<Sprite> get sprites => SignalSprites.blips.values.toList();

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      SignalWatchView(config: config, onFinish: onFinish);
}
