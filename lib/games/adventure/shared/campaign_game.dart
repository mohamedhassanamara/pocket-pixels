import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_page.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_shop.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/fx.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// What a painter may need besides the simulation.
class StageLook {
  const StageLook({required this.time, required this.reduceMotion, required this.shapeMode, required this.fx});

  /// Seconds of play, for idle animation only.
  final double time;
  final bool reduceMotion;
  final bool shapeMode;

  /// Paint this after applying the camera.
  final StageFx fx;
}

/// Draws one stage. The canvas is 180x320; the bottom third lies under the pad.
abstract class StageArtist {
  void paint(Canvas canvas, StageLook look);

  void dispose() {}
}

/// An Adventure game: six worlds of four stages and a boss, a story, a map
/// and a post-game. Subclasses bring data, rules and pictures; the campaign
/// page brings the story, the pad, sound and saving.
abstract class CampaignGame extends MiniGame {
  const CampaignGame();

  CampaignSpec get spec;
  StageSim createSim(StageRun run);
  StageArtist createArtist(StageSim sim);
  PadLayout padFor(StageSpec stage);

  /// People and things named in the credits, besides the bosses.
  List<String> get cast => const [];

  /// Cosmetics sold on the map, if the game has any.
  CampaignShop? get shop => null;

  @override
  GameCategory get category => GameCategory.adventure;

  @override
  Track? trackFor(LevelConfig config) {
    final s = spec.stageAt(config.levelIndex);
    return s.isBoss ? spec.bossMusic : spec.worlds[s.isPost ? s.variant % kWorlds : s.world].music;
  }

  @override
  String levelLabel(LevelConfig config) => spec.stageAt(config.levelIndex).label;

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      CampaignPage(game: this, stage: spec.stageAt(config.levelIndex), onFinish: onFinish);
}
