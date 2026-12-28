/// Reward rules for Casino tables, which do not use the normal level track in
/// `apply_result.dart`.
library;

import 'dart:math' as math;

import 'package:pocket_pixels/casino/casino_rewards.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/meta/achievements.dart';
import 'package:pocket_pixels/progress/apply_result.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/xp.dart';

/// Flat XP for the first time a casino table is finished.
const casinoTableXp = 15;

/// Casino results stay out of coins, streaks and daily missions. XP is
/// flat and never depends on chips.
Reward applyCasinoResult(
  PlayerProfile p, {
  required String gameId,
  required int table,
  required LevelResult result,
  required AchievementContext context,
}) {
  final reward = Reward()..oldLevel = Xp.levelForXp(p.xp);
  final g = p.game(gameId)..playTimeMs += result.time.inMilliseconds;
  final rec = g.levels.putIfAbsent(table, LevelRecord.new)..plays += 1;
  if (result.cleared) {
    reward
      ..firstClear = !rec.cleared
      ..newStars = math.max(0, result.stars - rec.stars);
    rec.stars = math.max(rec.stars, result.stars);
    if (reward.firstClear) {
      reward.xp = casinoTableXp;
      final cosmetic = CasinoRewards.rewardFor(gameId, table);
      if (cosmetic != null && p.owned.add(cosmetic)) reward.unlocks.add(CasinoRewards.nameOf(cosmetic));
    }
  }
  g.refreshTotals();
  aggregateStats(p, gameId, result.stats);
  p.xp += reward.xp;
  reward
    ..newLevel = Xp.levelForXp(p.xp)
    ..achievements.addAll(Achievements.check(p, context));
  return reward;
}
