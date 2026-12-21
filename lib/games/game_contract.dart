import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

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

/// A story objective laid over a normal level. Games read [params] they know;
/// see `docs/GAME_GUIDE.md` for the keys each game supports.
class StoryMission {
  const StoryMission({required this.objective, this.params = const {}});

  final String objective;
  final Map<String, int> params;

  int? operator [](String key) => params[key];
}

class LevelConfig {
  const LevelConfig({required this.levelIndex, required this.seed, required this.difficulty, this.mission});

  /// Builds the config for [levelIndex] of [gameId] out of [levelCount].
  factory LevelConfig.forLevel(String gameId, int levelIndex, {int levelCount = 30}) => LevelConfig(
    levelIndex: levelIndex,
    seed: SeededRng.levelSeed(gameId, levelIndex),
    difficulty: levelCount <= 1 ? 0 : (levelIndex / (levelCount - 1)).clamp(0.0, 1.0),
  );

  /// An endless / zen run outside the level track.
  factory LevelConfig.endless({int? seed}) => LevelConfig(
    levelIndex: endlessIndex,
    seed: seed ?? DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
    difficulty: 0.5,
  );

  static const endlessIndex = -1;

  final int levelIndex; // 0-based, or -1 for endless
  final int seed;
  final double difficulty; // 0.0..1.0

  /// Set only when played as part of Story Mode.
  final StoryMission? mission;

  bool get isEndless => levelIndex == endlessIndex;

  /// Linear interpolation between [a] and [b] by difficulty.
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

typedef FinishCallback = void Function(LevelResult result);

abstract class MiniGame {
  const MiniGame();

  String get id;
  String get title;
  String get tagline;
  String get howToPlay;
  GameCategory get category;
  Sprite get iconSprite;
  int get levelCount => 30;
  bool get hasEndlessMode => false;

  /// Real-time games show an elapsed timer in the HUD; calm games don't.
  bool get showTimer => category != GameCategory.calm && category != GameCategory.casino;

  /// Extra sprites to render into the atlas at startup.
  List<Sprite> get sprites => const [];

  /// Background sound while the game is open. Calm games without one use the
  /// shared pad, other games play in silence.
  Track? get track => null;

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
