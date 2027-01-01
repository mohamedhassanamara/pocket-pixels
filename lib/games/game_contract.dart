import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/difficulty.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/depth/level_modifier.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/progress/level_key.dart';

export 'package:pocket_pixels/core/difficulty.dart';
export 'package:pocket_pixels/games/depth/level_modifier.dart';
export 'package:pocket_pixels/games/depth/worlds.dart' show BonusWorld;
export 'package:pocket_pixels/progress/level_key.dart';

enum GameCategory {
  calm('Calm', 'Relieve stress', P.teal),
  focus('Focus', 'Train attention', P.orange),
  memory('Memory', 'Train memory', P.lilac),
  play('Play', 'Fun & logic', P.green),
  adventure('Adventure', 'Quests & heroes', P.blue),
  casino('Casino', 'Play chips only', P.pink);

  GameCategory(this.label, this.goal, this.accentIndex);

  final String label;
  final String goal;
  final int accentIndex;

  Color get accent => pc(accentIndex);
}

class LevelConfig {
  const LevelConfig({
    required this.levelIndex,
    required this.seed,
    required this.difficulty,
    this.mode = LevelMode.normal,
    this.modifiers = const [],
    this.series = '',
  });

  /// A plain ramp over [levelCount] levels. Campaigns and tables use it, and
  /// tests that sweep a generator from its easiest to its hardest level.
  factory LevelConfig.forLevel(String gameId, int levelIndex, {int levelCount = 30}) => LevelConfig(
    levelIndex: levelIndex,
    seed: SeededRng.levelSeed(gameId, levelIndex),
    difficulty: levelCount <= 1 ? 0 : (levelIndex / (levelCount - 1)).clamp(0.0, 1.0),
    series: gameId,
  );

  /// Level [levelIndex] of the Worlds of [game], in Hard Mode if [hard].
  factory LevelConfig.world(MiniGame game, int levelIndex, {bool hard = false}) {
    final mode = hard ? LevelMode.hard : LevelMode.normal;
    final seed = hard
        ? SeededRng.keySeed(game.id, LevelKey.of(mode, levelIndex).value)
        : SeededRng.levelSeed(game.id, levelIndex);
    return LevelConfig(
      levelIndex: levelIndex,
      seed: seed,
      difficulty: hard ? hardDifficultyFor(levelIndex) : difficultyFor(levelIndex),
      mode: mode,
      modifiers: hard
          ? ModifierPicker.draw(game.modifiers, seed, 2)
          : ModifierPicker.forLevel(game.modifiers, levelIndex, seed),
      series: hard ? '${game.id} ${mode.code}' : game.id,
    );
  }

  /// Hand-made level [index] of the bonus World of a game.
  factory LevelConfig.classic(String gameId, int index) => LevelConfig(
    levelIndex: index,
    seed: SeededRng.levelSeed(gameId, index),
    difficulty: (index / 29).clamp(0.0, 1.0),
    mode: LevelMode.classic,
    series: gameId,
  );

  /// The level of the day of [game]: one for everybody, with one fixed twist.
  factory LevelConfig.daily(MiniGame game, int dateKey) {
    final seed = SeededRng.keySeed(game.id, LevelKey.of(LevelMode.daily, dateKey).value);
    return LevelConfig(
      levelIndex: dateKey,
      seed: seed,
      difficulty: 0.3 + SeededRng(seed).nextInt(8) * 0.05,
      mode: LevelMode.daily,
      modifiers: ModifierPicker.draw(game.modifiers, seed, 1),
      series: '${game.id} ${LevelMode.daily.code}',
    );
  }

  /// Round [stage] of an Endless run that began with [runSeed].
  factory LevelConfig.endlessStage(MiniGame game, int runSeed, int stage) {
    final seed = SeededRng.keySeed(game.id, '${LevelMode.endless.code}$runSeed-$stage');
    return LevelConfig(
      levelIndex: stage,
      seed: seed,
      difficulty: endlessDifficultyFor(stage),
      mode: LevelMode.endless,
      modifiers: ModifierPicker.draw(game.modifiers, seed, stage < 6 || stage.isEven ? 0 : (stage < 20 ? 1 : 2)),
      series: '${game.id} ${LevelMode.endless.code}$runSeed',
    );
  }

  /// Round [round] (0-based) of the gauntlet of week [week].
  factory LevelConfig.gauntlet(MiniGame game, int week, int round) {
    final seed = SeededRng.keySeed(game.id, '${LevelMode.gauntlet.code}$week-$round');
    return LevelConfig(
      levelIndex: round,
      seed: seed,
      difficulty: 0.25 + round * 0.12,
      mode: LevelMode.gauntlet,
      modifiers: ModifierPicker.draw(game.modifiers, seed, round < 2 ? 0 : 1),
      series: '${game.id} ${LevelMode.gauntlet.code}$week',
    );
  }

  /// An endless / zen run outside the level track.
  factory LevelConfig.endless({int? seed}) => LevelConfig(
    levelIndex: endlessIndex,
    seed: seed ?? DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
    difficulty: 0.5,
    mode: LevelMode.endless,
  );

  static const endlessIndex = -1;

  final int levelIndex; // 0-based, or -1 for endless
  final int seed;
  final double difficulty; // 0..1, up to 1.25 in Hard Mode and Endless
  final LevelMode mode;
  final List<LevelModifier> modifiers;

  /// The run of levels this one belongs to. Levels of one series share the
  /// rota of [vary], so neighbours never get the same style.
  final String series;

  /// The one of [options] whose turn it is at this level. Every style comes up
  /// once before any comes back, in a new order each round, and never twice in
  /// a row. Use another [salt] for a second, independent choice.
  T vary<T>(List<T> options, {int salt = 0}) {
    final n = options.length;
    if (n == 1) return options.first;
    // A free run has no neighbours, so its seed decides.
    if (isEndless) return options[SeededRng(seed ^ (salt * 7919 + 0x2B)).nextInt(n)];
    final start = SeededRng.keySeed(series, 'style$salt');
    if (n == 2) return options[(levelIndex + start) % 2];
    List<int> round(int k) {
      final order = [for (var i = 0; i < n; i++) i];
      SeededRng(SeededRng.keySeed(series, 'style$salt-$k')).shuffle(order);
      return order;
    }

    final k = levelIndex ~/ n;
    final order = round(k);
    // The first two may trade places; the last one never moves.
    if (k > 0 && round(k - 1).last == order.first) {
      order
        ..[0] = order[1]
        ..[1] = round(k - 1).last;
    }
    return options[order[levelIndex % n]];
  }

  /// The first level of the Worlds that reaches [tier]: where something new
  /// turns up.
  static int firstAt(int tier) =>
      Iterable<int>.generate(kDepthLevels).firstWhere((i) => (difficultyFor(i) * 29).round() >= tier);

  bool get isEndless => levelIndex == endlessIndex;
  bool has(LevelModifier m) => modifiers.contains(m);
  bool get isGate => (mode == LevelMode.normal || mode == LevelMode.hard) && isGateLevel(levelIndex);

  /// The difficulty on a scale of 0..29, reaching 36 past the last level.
  int get tier => (difficulty * 29).round();

  /// Factor for time to look or answer, and for extra rounds.
  double get pace => has(LevelModifier.swift) ? 0.82 : 1;
  bool get longer => has(LevelModifier.marathon);

  /// Factor on the limits for 2 and 3 stars: 1 up to World 4, then falling to
  /// `1 - most` at the hardest.
  double tight(double most) => 1 - most * ((difficulty - 0.35) / 0.65).clamp(0.0, 1.0);

  /// Linear interpolation between [a] and [b] by difficulty; goes on beyond [b].
  double lerp(double a, double b) => a + (b - a) * difficulty;

  /// Rounded interpolation between [a] and [b] by difficulty.
  int lerpInt(int a, int b) => (a + (b - a) * difficulty).round();
}

class LevelResult {
  const LevelResult({
    required this.completed,
    required this.stars,
    required this.score,
    required this.time,
    this.stats = const {},
  }) : assert(stars >= 0 && stars <= 3, 'stars must be 0..3');

  final bool completed;
  final int stars;
  final int score;
  final Duration time;
  final Map<String, num> stats;

  /// A level is cleared when completed with at least one star.
  bool get cleared => completed && stars >= 1;
}

/// Applies the result modifiers of [config] to what the game reported.
LevelResult adjustResult(LevelConfig config, LevelResult r) {
  if (config.modifiers.isEmpty || !r.cleared) return r;
  final speedBonus = config.has(LevelModifier.bonus) ? (180 - r.time.inSeconds).clamp(0, 180) * 2 : 0;
  return LevelResult(
    completed: r.completed,
    stars: config.has(LevelModifier.sharp) && r.stars == 2 ? 1 : r.stars,
    score: r.score + speedBonus,
    time: r.time,
    stats: r.stats,
  );
}

typedef FinishCallback = void Function(LevelResult result);

abstract class MiniGame {
  const MiniGame();

  String get id;
  String get title;
  String get tagline;
  String get howToPlay;
  GameCategory get category;
  Sprite get iconSprite;
  int get levelCount => hasWorlds ? kDepthLevels : 30;

  /// Calm, Focus, Memory and Play games: 200 generated levels in ten Worlds.
  bool get hasWorlds => switch (category) {
    GameCategory.calm || GameCategory.focus || GameCategory.memory || GameCategory.play => true,
    GameCategory.adventure || GameCategory.casino => false,
  };

  /// The twists its levels may get from World 4 on.
  List<LevelModifier> get modifiers => category == GameCategory.calm ? LevelModifier.gentle : const [];

  /// What modifier [m] does in this game, for the card before a level.
  String modifierText(LevelModifier m) => m.text;

  /// Hand-made levels next to the Worlds.
  BonusWorld? get bonusWorld => null;
  bool get hasEndlessMode => false;

  /// Real-time games show an elapsed timer in the HUD; calm games don't.
  bool get showTimer => category != GameCategory.calm && category != GameCategory.casino;

  /// Extra sprites to render into the atlas at startup.
  List<Sprite> get sprites => const [];

  /// Background sound while the game is open. Calm games without one use the
  /// shared pad, other games play in silence.
  Track? get track => null;

  /// The sound for one level; by default [track] for all of them.
  Track? trackFor(LevelConfig config) => track;

  /// Short level name for the HUD, or null for the usual "LV 3".
  String? levelLabel(LevelConfig config) => null;

  /// A short explainer shown before a level starts (e.g. N-Back rules).
  String? preLevelNote(LevelConfig config) => null;

  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish);
}

/// Helper for star thresholds where lower is better (time, moves, mistakes).
int starsLowerBetter(num value, num three, num two) {
  if (value <= three) return 3;
  if (value <= two) return 2;
  return 1;
}

/// Helper for star thresholds where higher is better (accuracy, score).
int starsHigherBetter(num value, num three, num two, [num one = double.negativeInfinity]) {
  if (value >= three) return 3;
  if (value >= two) return 2;
  if (value >= one) return 1;
  return 0;
}
