import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Games with a Daily Challenge drawn from their generator.
List<MiniGame> dailyGames(List<MiniGame> games) => [
  for (final g in games)
    if (g.hasWorlds) g,
];

/// Whether [game] has its own endless level. The other games get theirs as a
/// chain of generated levels.
bool hasOwnEndless(MiniGame game) => game.hasEndlessMode && game.category != GameCategory.calm;

/// An Endless run: round after round, a little harder each time, until three
/// weak rounds have used up the hearts.
class EndlessRun {
  EndlessRun(this.seed);

  static const startHearts = 3;

  /// A round with fewer stars than this costs a heart.
  static const starsToKeep = 2;

  final int seed;
  int hearts = startHearts;

  /// Rounds cleared so far, the score of the run.
  int cleared = 0;
  int score = 0;

  /// Number of the round being played, from 0.
  int round = 0;

  bool get over => hearts <= 0;

  void finishRound(LevelResult r) {
    if (over) return;
    if (r.cleared) {
      cleared++;
      score += r.score;
    }
    if (!r.cleared || r.stars < starsToKeep) hearts--;
    if (!over) round++;
  }
}

/// Five levels in a row from games of one category, the same all week.
class GauntletPlan {
  const GauntletPlan(this.week, this.category, this.games);

  factory GauntletPlan.forWeek(int week, List<MiniGame> games) {
    final rng = SeededRng(SeededRng.keySeed('gauntlet', '$week'));
    final open = [
      for (final c in GameCategory.values)
        if (games.any((g) => g.hasWorlds && g.category == c)) c,
    ];
    final category = rng.pick(open);
    final pool = [
      for (final g in games)
        if (g.hasWorlds && g.category == category) g,
    ];
    return GauntletPlan(week, category, [for (var i = 0; i < rounds; i++) pool.removeAt(rng.nextInt(pool.length))]);
  }

  static const rounds = 5;

  /// The most points one round can give.
  static const maxPoints = 1000;

  final int week; // ISO week, yyyyww
  final GameCategory category;
  final List<MiniGame> games;

  /// What a round adds to the run: stars first, the score of the game as a
  /// tie-breaker, as every game counts on a scale of its own.
  static int points(LevelResult r) => r.cleared ? r.stars * 300 + math.min(maxPoints ~/ 10, r.score ~/ 10) : 0;
}
