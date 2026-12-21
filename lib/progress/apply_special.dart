/// Reward rules for Story Mode and Casino tables, which do not use the normal
/// level track in `apply_result.dart`.
library;

import 'dart:math' as math;

import 'package:pocket_pixels/adventure/hero/gear.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/casino/casino_rewards.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/meta/achievements.dart';
import 'package:pocket_pixels/meta/missions.dart';
import 'package:pocket_pixels/meta/streak.dart';
import 'package:pocket_pixels/progress/apply_result.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/xp.dart';

/// Adds gold, hero XP and optional gear/skin for a cleared Adventure level.
/// Uses `firstClear` and `newStars` already set on [reward].
void grantHeroReward(PlayerProfile p, Reward reward, {String? gearId, String? skinId}) {
  final h = p.hero;
  final before = h.level;
  reward
    ..gold +=
        reward.newStars * HeroMath.goldPerNewStar + (reward.firstClear ? HeroMath.goldFirstClear : HeroMath.goldReplay)
    ..heroXp +=
        reward.newStars * HeroMath.xpPerNewStar + (reward.firstClear ? HeroMath.xpFirstClear : HeroMath.xpReplay);
  h
    ..gold += reward.gold
    ..xp += reward.heroXp;
  if (h.level > before) reward.heroLevel = h.level;
  if (gearId != null && !h.gear.containsKey(gearId)) {
    h.gear[gearId] = 0;
    reward.unlocks.add(Gear.byId(gearId)!.name);
  }
  if (skinId != null && h.skins.add(skinId)) reward.unlocks.add('${HeroSkins.byId(skinId).name} skin');
}

/// The parts of a story node that rewards depend on.
class StoryReward {
  const StoryReward({required this.nodeId, this.gameId, this.gearId, this.skinId});

  final String nodeId;

  /// The game that ran the mission, or null for a dialogue scene.
  final String? gameId;
  final String? gearId;
  final String? skinId;
}

Reward applyStoryResult(
  PlayerProfile p, {
  required StoryReward node,
  required LevelResult result,
  required DateTime now,
  required AchievementContext context,
}) {
  final reward = Reward()..oldLevel = Xp.levelForXp(p.xp);
  ensureMissionsForToday(p, now);
  final gameId = node.gameId;
  if (gameId != null) p.game(gameId).playTimeMs += result.time.inMilliseconds;

  if (result.cleared) {
    final old = p.story.nodes[node.nodeId] ?? 0;
    reward
      ..firstClear = old == 0
      ..newStars = math.max(0, result.stars - old);
    p.story.nodes[node.nodeId] = math.max(old, result.stars);
    if (gameId != null) {
      reward
        ..xp = reward.newStars * Xp.perNewStar + (reward.firstClear ? Xp.firstClear : Xp.replayClear)
        ..coins = reward.newStars * Xp.coinsPerNewStar + (reward.firstClear ? Xp.coinsFirstClear : Xp.coinsReplay);
      grantHeroReward(p, reward, gearId: node.gearId, skinId: node.skinId);
    }
  }

  if (gameId != null) {
    if (result.completed) reward.freezeUsed = StreakLogic.registerPlay(p.streak, now);
    aggregateStats(p, gameId, result.stats);
    payMissions(p, reward, MissionEvent(gameId: gameId, category: GameCategory.adventure, result: result));
  }

  p
    ..xp += reward.xp
    ..coins += reward.coins;
  if (reward.coins > 0) p.addCounter('coinsEarned', reward.coins);
  reward
    ..newLevel = Xp.levelForXp(p.xp)
    ..achievements.addAll(Achievements.check(p, context));
  return reward;
}

/// Flat XP for the first time a casino table is finished.
const casinoTableXp = 15;

/// Casino results stay out of coins, gold, streaks and daily missions. XP is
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
  aggregateStats(p, gameId, result.stats);
  p.xp += reward.xp;
  reward
    ..newLevel = Xp.levelForXp(p.xp)
    ..achievements.addAll(Achievements.check(p, context));
  return reward;
}
