import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// The Adventure stage of a day: one of those the player has reached, under
/// the rule of that day.
class AdventureDaily {
  const AdventureDaily(this.game, this.stage, this.twist);

  factory AdventureDaily.of(PlayerProfile p, List<MiniGame> games, int date) {
    final open = [
      for (final g in games)
        if (g is CampaignGame)
          for (final s in g.spec.stages)
            if (CampaignRules.isUnlocked(p.peekCampaign(g.id), s)) (g, s),
    ];
    // Every stage has a rank of the day, so opening more of them rarely changes
    // the pick.
    int rank((CampaignGame, StageSpec) e) => SeededRng.keySeed(e.$1.id, 'daily$date-${e.$2.index}');
    final (game, stage) = open.reduce((a, b) => rank(a) <= rank(b) ? a : b);
    return AdventureDaily(game, stage, twistOf(date));
  }

  static DailyTwist twistOf(int date) =>
      DailyTwist.values[SeededRng(SeededRng.keySeed('adventure', 'daily$date')).nextInt(DailyTwist.values.length)];

  /// Whether some Adventure stage was cleared as the daily one of [date].
  static bool done(PlayerProfile p, List<MiniGame> games, int date) =>
      games.any((g) => g is CampaignGame && (p.peekGame(g.id)?.record(LevelMode.daily, date)?.cleared ?? false));

  final CampaignGame game;
  final StageSpec stage;
  final DailyTwist twist;
}

/// The rules a day can have. All of them can be kept in any stage.
enum DailyTwist {
  mirror('Mirror day', 'Left is right today. Reach the end.', StageRule.none, mirrored: true),
  careful('Careful day', 'Get hurt no more than three times.', StageRule(maxHits: 3)),
  steady('Steady day', 'Do not go back to a checkpoint.', StageRule(maxFalls: 0)),
  collector("Collector's day", 'Find every secret in one go.', StageRule(allSecrets: true)),
  brisk('Brisk day', 'Finish within twice the usual time.', StageRule.none, pace: 2);

  DailyTwist(this.label, this.text, this.rule, {this.mirrored = false, this.pace = 0});

  final String label;
  final String text;
  final StageRule rule;
  final bool mirrored;

  /// Time limit as a multiple of the target time of the stage.
  final double pace;

  StageRule ruleFor(StageSpec s) => pace == 0 ? rule : StageRule(seconds: (s.targetSeconds * pace).ceil());
}
