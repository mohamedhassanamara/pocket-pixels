import 'dart:math' as math;

import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/meta/achievements.dart';
import 'package:pocket_pixels/meta/missions.dart';
import 'package:pocket_pixels/meta/shop.dart';
import 'package:pocket_pixels/meta/streak.dart';
import 'package:pocket_pixels/progress/apply_special.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/xp.dart';

/// What a finished level earned, for the results screen.
class Reward {
  int xp = 0;
  int coins = 0;
  int newStars = 0;
  bool firstClear = false;
  bool newBest = false;
  int previousBest = 0;
  int oldLevel = 1;
  int newLevel = 1;
  bool freezeUsed = false;

  /// Set when the result earned a new rank in the game.
  Mastery? rank;

  /// Names of cosmetics unlocked by this result.
  final List<String> unlocks = [];
  final List<Achievement> achievements = [];
  final List<MissionProgress> missions = [];

  bool get leveledUp => newLevel > oldLevel;
}

/// Replaces today's missions when the local date has changed.
void ensureMissionsForToday(PlayerProfile p, DateTime now) {
  final key = dateKey(now);
  if (p.missionDateKey == key && p.missions.isNotEmpty) return;
  p
    ..missionDateKey = key
    ..missions.clear()
    ..missions.addAll(Missions.forDate(key));
}

/// Folds game-reported stats into lifetime counters.
void aggregateStats(PlayerProfile p, String gameId, Map<String, num> stats) {
  stats.forEach((key, v) {
    switch (key) {
      case 'reactionMs':
        if (v > 0) p.minCounter('bestReactionMs', v);
      case 'sequence':
        p.maxCounter('longestEcho', v);
      case 'popped':
        p.addCounter('bubblesPopped', v);
      case 'cycles':
        p.addCounter('breathCycles', v);
      case 'lines':
        p.addCounter('linesCleared', v);
      case 'bricks':
        p.addCounter('bricksBroken', v);
      case 'derbyOutsider':
        p.addCounter('derbyOutsider', v);
      case 'nbackPerfect3':
        p.addCounter('nback3Perfect', v);
      case 'accuracy' when gameId == 'n_back_blocks':
        p.nbackTrend.add(v.round());
        if (p.nbackTrend.length > 20) p.nbackTrend.removeAt(0);
    }
  });
}

/// Advances today's missions and adds coins to [reward] for finished ones.
void payMissions(PlayerProfile p, Reward reward, MissionEvent event) {
  for (final m in Missions.apply(p.missions, event)) {
    if (m.rewarded) continue;
    m.rewarded = true;
    reward.coins += Xp.coinsMission;
    p.addCounter('missionsDone', 1);
    reward.missions.add(m);
  }
}

/// Days of Daily Challenge results that are kept.
const dailyHistoryDays = 90;

void _keepRecentDailies(GameProgress g, DateTime now) {
  final oldest = dateKey(DateTime(now.year, now.month, now.day - dailyHistoryDays));
  final daily = g.mode(LevelMode.daily);
  daily.keys.where((d) => d < oldest).toList().forEach(daily.remove);
}

/// Applies [result] for level [levelIndex] of [gameId] to [p] in place.
Reward applyResult(
  PlayerProfile p, {
  required String gameId,
  required GameCategory category,
  required int levelIndex,
  required LevelResult result,
  required DateTime now,
  required AchievementContext context,
  LevelMode mode = LevelMode.normal,
}) {
  if (category == GameCategory.casino) {
    return applyCasinoResult(p, gameId: gameId, table: levelIndex, result: result, context: context);
  }
  final reward = Reward()..oldLevel = Xp.levelForXp(p.xp);
  ensureMissionsForToday(p, now);
  final g = p.game(gameId)..playTimeMs += result.time.inMilliseconds;
  final oldRank = Mastery.forStars(g.totals.total);

  if (mode == LevelMode.gauntlet || mode == LevelMode.endless && levelIndex >= 0) {
    // The run keeps the score; a round only pays a little.
    if (result.cleared) {
      reward
        ..xp = Xp.replayClear
        ..coins = Xp.coinsReplay;
    }
  } else if (mode == LevelMode.normal && levelIndex >= (context.levelCounts[gameId] ?? 30)) {
    // Post-game stages keep their own records in the campaign.
    reward
      ..previousBest = (result.stats['previousBest'] ?? 0).toInt()
      ..newBest = result.cleared && (result.stats['newBest'] ?? 0) > 0;
    if (result.cleared) {
      reward
        ..xp = Xp.replayClear
        ..coins = Xp.coinsReplay;
    }
  } else if (levelIndex < 0) {
    reward
      ..previousBest = g.endlessBest
      ..newBest = result.score > g.endlessBest;
    g.endlessBest = math.max(g.endlessBest, result.score);
  } else {
    final rec = g.records.putIfAbsent(LevelKey.of(mode, levelIndex).value, LevelRecord.new)..plays += 1;
    reward
      ..previousBest = rec.bestScore
      ..newBest = result.cleared && result.score > rec.bestScore;
    if (result.cleared) {
      reward
        ..firstClear = !rec.cleared
        ..newStars = math.max(0, result.stars - rec.stars);
      reward
        ..xp = reward.newStars * Xp.perNewStar + (reward.firstClear ? Xp.firstClear : Xp.replayClear)
        ..coins = reward.newStars * Xp.coinsPerNewStar + (reward.firstClear ? Xp.coinsFirstClear : Xp.coinsReplay);
      rec
        ..stars = math.max(rec.stars, result.stars)
        ..bestScore = math.max(rec.bestScore, result.score);
      final t = result.time.inMilliseconds;
      if (rec.bestTimeMs == null || t < rec.bestTimeMs!) rec.bestTimeMs = t;
    }
  }

  if (mode == LevelMode.daily) {
    if (reward.firstClear) p.addCounter('dailiesDone', 1);
    _keepRecentDailies(g, now);
  }
  g.refreshTotals();
  if (context.hasWorlds(gameId)) {
    final rank = Mastery.forStars(g.totals.total);
    if (rank.index > oldRank.index) reward.rank = rank;
    final badge = Shop.badgeId(gameId);
    if (rank != Mastery.none && p.owned.add(badge)) reward.unlocks.add(Shop.byId(badge)?.name ?? 'a badge');
  }

  if (result.completed) reward.freezeUsed = StreakLogic.registerPlay(p.streak, now);
  aggregateStats(p, gameId, result.stats);

  payMissions(p, reward, MissionEvent(gameId: gameId, category: category, result: result));

  p
    ..xp += reward.xp
    ..coins += reward.coins;
  p.addCounter('coinsEarned', reward.coins);
  reward
    ..newLevel = Xp.levelForXp(p.xp)
    ..achievements.addAll(Achievements.check(p, context));
  return reward;
}
