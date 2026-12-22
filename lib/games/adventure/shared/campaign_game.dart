import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/adventure/shared/adventure_daily.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_page.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_shop.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/fx.dart';
import 'package:pocket_pixels/games/adventure/shared/ghost.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// What a painter may need besides the simulation.
class StageLook {
  const StageLook({
    required this.time,
    required this.reduceMotion,
    required this.shapeMode,
    required this.fx,
    this.ghost,
  });

  /// Seconds of play, for idle animation only.
  final double time;
  final bool reduceMotion;
  final bool shapeMode;

  /// Paint this after applying the camera.
  final StageFx fx;

  /// The best run of a time trial at this moment, to be drawn see-through.
  final GhostPose? ghost;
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
    final s = _stage(config);
    // Which stage the daily one is depends on the save; any tune will do.
    if (s == null) return spec.worlds[config.levelIndex % kWorlds].music;
    return s.isBoss ? spec.bossMusic : spec.worlds[s.isPost ? s.variant % kWorlds : s.world].music;
  }

  @override
  String levelLabel(LevelConfig config) {
    final label = _stage(config)?.label;
    return switch (PlayKind.of(config.mode)) {
      PlayKind.campaign => label!,
      PlayKind.master => 'M $label',
      PlayKind.trial => 'TIME $label',
      PlayKind.room => 'ROOM ${config.levelIndex + 1}',
      PlayKind.daily => 'DAILY',
    };
  }

  /// The stage behind [config]; null for the daily one.
  StageSpec? _stage(LevelConfig config) => switch (PlayKind.of(config.mode)) {
    PlayKind.campaign => spec.stageAt(config.levelIndex),
    PlayKind.master || PlayKind.trial => spec.stages[config.levelIndex % kCampaignStages],
    PlayKind.room => spec.stages[spec.rooms[config.levelIndex % spec.rooms.length].stage],
    PlayKind.daily => null,
  };

  @override
  String? preLevelNote(LevelConfig config) {
    switch (PlayKind.of(config.mode)) {
      case PlayKind.campaign || PlayKind.master:
        return null;
      case PlayKind.trial:
        final t = spec.trial(config.levelIndex);
        return 'Gold ${formatExact((t.gold * 1000).round())}\n'
            'Silver ${formatExact((t.silver * 1000).round())}\n'
            'Bronze ${formatExact((t.bronze * 1000).round())}'
            '${spec.trialNote.isEmpty ? '' : '\n${spec.trialNote}'}';
      case PlayKind.room:
        final r = spec.rooms[config.levelIndex % spec.rooms.length];
        return '${r.name.toUpperCase()}\n${r.text}\nThree stars: ${formatDuration(Duration(seconds: r.fast))}';
      case PlayKind.daily:
        final t = AdventureDaily.twistOf(config.levelIndex);
        return '${t.label.toUpperCase()}\n${t.text}';
    }
  }

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      CampaignPage(game: this, config: config, onFinish: onFinish);
}
