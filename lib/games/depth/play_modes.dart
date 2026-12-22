import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// The level to build for [index] of [mode].
LevelConfig configFor(MiniGame game, LevelMode mode, int index) => switch (mode) {
  _ when index < 0 => LevelConfig.endless(),
  LevelMode.hard when game.hasWorlds => LevelConfig.world(game, index, hard: true),
  LevelMode.daily when game.hasWorlds => LevelConfig.daily(game, index),
  LevelMode.classic => LevelConfig.classic(game.id, index),
  LevelMode.normal when game.hasWorlds => LevelConfig.world(game, index),
  // Master stages, time trials, challenge rooms and daily stages of a campaign.
  LevelMode.master || LevelMode.trial || LevelMode.challenge || LevelMode.daily => LevelConfig(
    levelIndex: index,
    seed: SeededRng.keySeed(game.id, LevelKey.of(mode, index).value),
    difficulty: 1,
    mode: mode,
  ),
  _ => LevelConfig.forLevel(game.id, index, levelCount: game.levelCount),
};

String playPath(String gameId, int index, {LevelMode mode = LevelMode.normal}) =>
    '/play/$gameId/$index${mode == LevelMode.normal ? '' : '?mode=${mode.code}'}';

/// Runs are not opened by address, so only single levels are understood.
LevelMode modeFromCode(String? code) => LevelMode.values.firstWhere(
  (m) => m.code == code && m != LevelMode.endless && m != LevelMode.gauntlet,
  orElse: () => LevelMode.normal,
);

/// What the shell needs to know when a level is one round of a longer run.
class RunHost {
  RunHost({required this.config, required this.onResult, required this.summary});

  final LevelConfig config;
  final void Function(LevelResult result) onResult;

  /// Lines for the results panel: hearts, rounds, points.
  final List<Widget> Function(BuildContext context) summary;

  /// Set by [onResult]: how to go on, or null when the run is over.
  VoidCallback? onNext;
  String nextLabel = 'NEXT ROUND';
}

/// [track] played slower and softer.
Track? hushed(Track? track) =>
    track == null ? null : Track('${track.id}~hush', () => [for (final n in track.notes()) n.stretched(1.35, 0.6)]);
