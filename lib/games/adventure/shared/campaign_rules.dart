import 'dart:math' as math;

import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_state.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

/// What a cleared stage changes in the save.
abstract final class CampaignRules {
  /// Star bits of one finished run together with secrets found earlier.
  static int goalsOf(StageSim sim, {required int found}) {
    if (!sim.won) return 0;
    final s = sim.stage;
    final all = (found | sim.secrets) & s.allSecrets == s.allSecrets;
    final swift = sim.hits == 0 || sim.time <= s.targetSeconds;
    return Goal.clear | (all ? Goal.secrets : 0) | (swift ? Goal.swift : 0);
  }

  static int scoreOf(StageSim sim) {
    if (!sim.won) return 0;
    if (sim.stage.isPost) return sim.score;
    final spare = math.max(0, sim.stage.targetSeconds - sim.time.round());
    return 300 + Goal.count(sim.secrets) * 150 + spare * 5 + (sim.hits == 0 ? 200 : 0) + sim.score;
  }

  /// Writes a won stage into [c]; returns all star bits earned so far.
  static int record(CampaignState c, StageSim sim) {
    final s = sim.stage;
    if (!sim.won) return c.goal(s.index);
    if (s.isPost) {
      final mode = s.mode!;
      final key = mode.recordKey(s.variant);
      final value = mode.record == RecordKind.time ? (sim.time * 1000).round() : sim.score;
      final old = c.records[key];
      final better = old == null || (mode.record == RecordKind.time ? value < old : value > old);
      if (better) c.records[key] = value;
    } else {
      c.goals[s.index] = c.goal(s.index) | goalsOf(sim, found: c.secret(s.index));
      c.secrets[s.index] = c.secret(s.index) | sim.secrets;
    }
    c.data
      ..clear()
      ..addAll(sim.run.data);
    return s.isPost ? Goal.all : c.goal(s.index);
  }

  /// Writes a won Master stage into [c]; returns its star bits so far.
  static int recordMaster(CampaignState c, StageSim sim) {
    final i = sim.stage.index;
    if (sim.won) {
      c.masterGoals[i] = (c.masterGoals[i] ?? 0) | goalsOf(sim, found: c.masterSecrets[i] ?? 0);
      c.masterSecrets[i] = (c.masterSecrets[i] ?? 0) | sim.secrets;
    }
    return c.masterGoals[i] ?? 0;
  }

  /// Puts a time on the board of its stage; returns its place, 1 being the
  /// best, or 0 when it is too slow for the board.
  static int recordTrial(CampaignState c, int stage, int ms) {
    final board = c.boards.putIfAbsent(stage, () => []);
    final place = board.where((t) => t <= ms).length;
    board.insert(place, ms);
    if (board.length > TrialTimes.boardSize) board.removeLast();
    return place < TrialTimes.boardSize ? place + 1 : 0;
  }

  static int roomStars(ChallengeRoom r, StageSim sim) => !sim.won
      ? 0
      : sim.time <= r.fast
      ? 3
      : sim.time <= r.fast * 4 / 3
      ? 2
      : 1;

  static int dailyStars(StageSim sim) =>
      !sim.won ? 0 : 1 + (sim.falls == 0 ? 1 : 0) + (sim.time <= sim.stage.targetSeconds ? 1 : 0);

  /// The Master Quest opens with the ending; its stages follow one another.
  static bool isMasterUnlocked(CampaignState? c, StageSpec s) =>
      c != null && c.endingSeen && !s.isPost && (s.index == 0 || (c.masterGoals[s.index - 1] ?? 0) & Goal.clear != 0);

  static bool isCleared(CampaignState? c, int stage) => (c?.goal(stage) ?? 0) & Goal.clear != 0;

  /// Share of all 90 stars.
  static double completion(CampaignState? c) {
    if (c == null) return 0;
    var n = 0;
    for (var i = 0; i < kCampaignStages; i++) {
      n += Goal.count(c.goal(i));
    }
    return n / (kCampaignStages * 3);
  }

  static int stagesCleared(CampaignState? c) => c == null ? 0 : c.goals.values.where((g) => g & Goal.clear != 0).length;

  static bool bossBeaten(CampaignState? c, int world) =>
      (c?.goal(world * kStagesPerWorld + kStagesPerWorld - 1) ?? 0) & Goal.clear != 0;

  static int bossesBeaten(CampaignState? c) => [
    for (var w = 0; w < kWorlds; w++)
      if (bossBeaten(c, w)) w,
  ].length;

  static int secretsFound(CampaignState? c) => c == null ? 0 : c.secrets.values.fold(0, (a, m) => a + _bits(m));

  static int secretsTotal(CampaignSpec s) => s.stages.fold(0, (a, x) => a + x.secrets);

  static bool isUnlocked(CampaignState? c, StageSpec s) =>
      s.isPost ? c?.endingSeen ?? false : s.index == 0 || (c?.goal(s.index - 1) ?? 0) & Goal.clear != 0;

  static int _bits(int m) {
    var n = 0;
    for (var v = m; v > 0; v >>= 1) {
      n += v & 1;
    }
    return n;
  }
}
