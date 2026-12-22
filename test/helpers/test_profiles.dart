import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/progress/gauntlet_result.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// A profile with large numbers everywhere, to catch overflows.
PlayerProfile richProfile() {
  final today = dateKey(DateTime.now());
  final p = PlayerProfile(
    xp: 999999,
    coins: 99999,
    streak: StreakState(current: 365, best: 365, lastDateKey: 20261220),
    adventureGift: 1500,
    badge: 'badge_bubble_pop',
    gauntlets: {for (var w = 202645; w < 202653; w++) w: GauntletResult(points: 5000, stars: 15, runs: 12)},
  );
  for (final g in gameRegistry.where((g) => g.hasWorlds)) {
    p.owned.add('badge_${g.id}');
    final own = p.game(g.id)..endlessBest = 123456;
    for (var i = 0; i < g.levelCount; i++) {
      own.levels[i] = LevelRecord(stars: 3, bestScore: 99999, bestTimeMs: 61000, plays: 9);
    }
    own.mode(LevelMode.endless)[0] = LevelRecord(stars: 1, bestScore: 123);
    own.mode(LevelMode.daily)[today] = LevelRecord(stars: 3, bestScore: 99999);
  }
  return p;
}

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
