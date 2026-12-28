import 'dart:math' as math;

/// Worlds in a level game, and levels in a World.
const int kLevelWorlds = 10;
const int kWorldLevels = 20;
const int kDepthLevels = kLevelWorlds * kWorldLevels;

/// The hardest any mode gets: hard, but still fair.
const double kMaxDifficulty = 1.25;

/// What Hard Mode adds.
const double kHardExtra = 0.25;

/// Whether [levelIndex] closes its World.
bool isGateLevel(int levelIndex) => levelIndex % kWorldLevels == kWorldLevels - 1;

/// Whether [levelIndex] is a little easier than its neighbours.
bool isBreatherLevel(int levelIndex) => levelIndex % 10 == 4;

/// Whether [levelIndex] is the spike half way through its World.
bool isSpikeLevel(int levelIndex) => levelIndex % kWorldLevels == 9;

double _gate(int world) => (world + 1) / kLevelWorlds;

/// 0..1 over the 200 levels, rising like the teeth of a saw: every World ends
/// with its Gate, and the next one starts a little below it.
double difficultyFor(int levelIndex) {
  final i = levelIndex.clamp(0, kDepthLevels - 1);
  final world = i ~/ kWorldLevels;
  final place = i % kWorldLevels;
  if (isGateLevel(i)) return _gate(world);
  final start = world == 0 ? 0.0 : _gate(world - 1) - 0.05;
  final climb = (_gate(world) - 0.03 - start) * place / (kWorldLevels - 2);
  if (isBreatherLevel(i)) return start + climb * 0.6;
  return start + climb + (isSpikeLevel(i) ? 0.03 : 0);
}

/// Difficulty of a level in Hard Mode.
double hardDifficultyFor(int levelIndex) => math.min(kMaxDifficulty, difficultyFor(levelIndex) + kHardExtra);

/// Difficulty of round [stage] (0-based) of an Endless run. It passes 1.0 after
/// about twenty rounds and flattens out at [kMaxDifficulty].
double endlessDifficultyFor(int stage) => kMaxDifficulty - (kMaxDifficulty - 0.2) * math.pow(0.93, stage);
