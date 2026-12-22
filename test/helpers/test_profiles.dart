import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// A profile with large numbers everywhere, to catch overflows.
PlayerProfile richProfile() => PlayerProfile(
  xp: 999999,
  coins: 99999,
  streak: StreakState(current: 365, best: 365, lastDateKey: 20261220),
  adventureGift: 1500,
);

/// Everything done in [games] of the campaigns, with all stars and secrets.
void finishCampaigns(PlayerProfile p, Iterable<CampaignGame> games) {
  for (final g in games) {
    final c = p.campaign(g.id)
      ..introSeen = true
      ..endingSeen = true;
    for (final s in g.spec.stages) {
      c.goals[s.index] = Goal.all;
      c.secrets[s.index] = s.allSecrets;
      p.game(g.id).levels[s.index] = LevelRecord(stars: 3, bestScore: 900, bestTimeMs: 61000, plays: 1);
    }
    for (final s in g.spec.postStages) {
      c.records[s.mode!.recordKey(s.variant)] = 83000;
    }
  }
}
