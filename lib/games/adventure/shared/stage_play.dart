import 'package:pocket_pixels/progress/level_key.dart';

/// The ways to visit a stage of a campaign.
enum PlayKind {
  campaign,

  /// Remixed replay after the ending: mirrored, harder, with own stars.
  master,

  /// Against the clock, as often as you like.
  trial,

  /// A stage, or a part of one, under a rule.
  room,

  /// The stage of the day.
  daily;

  static PlayKind of(LevelMode mode) => switch (mode) {
    LevelMode.master => master,
    LevelMode.trial => trial,
    LevelMode.challenge => room,
    LevelMode.daily => daily,
    _ => campaign,
  };
}

/// What must or must not happen. Checked by the stage after every step.
class StageRule {
  const StageRule({
    this.banned = 0,
    this.maxHits,
    this.maxFalls,
    this.seconds,
    this.allSecrets = false,
    this.most = const {},
    this.least = const {},
  });

  static const none = StageRule();

  /// Button bits that do nothing.
  final int banned;
  final int? maxHits;
  final int? maxFalls;

  /// The stage is lost after this time.
  final int? seconds;

  /// Every secret has to be found in this very run.
  final bool allSecrets;

  /// Upper limits for the counters of the stage (`StageSim.counts`); going past
  /// one loses.
  final Map<String, int> most;

  /// What the counters must reach by the end.
  final Map<String, int> least;
}

/// A short stage under a rule: one of twenty per campaign.
class ChallengeRoom {
  const ChallengeRoom({
    required this.name,
    required this.text,
    required this.stage,
    required this.rule,
    required this.fast,
    this.master = false,
    this.mirrored = false,
    this.from = 0,
    this.options = const {},
  });

  final String name;

  /// The rule in words, for the card before the start.
  final String text;

  /// Stage 0-29 it is made from. The room opens once that stage is cleared.
  final int stage;
  final StageRule rule;

  /// Seconds for three stars; two stars take a third longer.
  final int fast;
  final bool master;
  final bool mirrored;

  /// Checkpoint to start from, where the game supports it. 0 is the start.
  final int from;

  /// Settings only this game understands.
  final Map<String, num> options;
}

/// Medal times of a stage in time trials.
class TrialTimes {
  const TrialTimes(this.gold, {this.spread = usual});

  /// Silver and bronze as multiples of gold.
  static const (double, double) usual = (1.25, 1.6);

  /// Seconds.
  final double gold;
  final (double, double) spread;

  double get silver => (gold * spread.$1 * 2).ceil() / 2;
  double get bronze => (gold * spread.$2 * 2).ceil() / 2;

  /// 3 for gold, 2 for silver, 1 for bronze, 0 for no medal.
  int medal(double seconds) => seconds <= gold
      ? 3
      : seconds <= silver
      ? 2
      : seconds <= bronze
      ? 1
      : 0;

  static const boardSize = 5;
}

/// `1:05.42`
String formatExact(int ms) =>
    '${ms ~/ 60000}:${(ms ~/ 1000 % 60).toString().padLeft(2, '0')}.${(ms % 1000 ~/ 10).toString().padLeft(2, '0')}';
