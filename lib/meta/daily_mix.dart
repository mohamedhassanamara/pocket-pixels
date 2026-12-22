import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// Today's three games: one Calm, one Focus or Memory, one Play or
/// Adventure. Never Casino.
List<String> dailyMixFor(int dateKey, List<MiniGame> games) {
  final rng = SeededRng(dateKey * 31 + 5);
  List<String> ids(bool Function(GameCategory) f) => [
    for (final g in games)
      if (f(g.category)) g.id,
  ];
  final calm = ids((c) => c == GameCategory.calm);
  final brain = ids((c) => c == GameCategory.focus || c == GameCategory.memory);
  final play = ids((c) => c == GameCategory.play || c == GameCategory.adventure);
  return [
    if (calm.isNotEmpty) rng.pick(calm),
    if (brain.isNotEmpty) rng.pick(brain),
    if (play.isNotEmpty) rng.pick(play),
  ];
}

/// The level of [game] in the mix of a day: the next open one, or for a
/// campaign any stage that can already be played, drawn by the date.
int dailyMixLevel(MiniGame game, PlayerProfile p, int dateKey) {
  final g = p.peekGame(game.id) ?? GameProgress();
  if (game.hasWorlds) return WorldRules.nextLevel(g);
  final next = g.nextLevel(game.levelCount);
  return SeededRng(dateKey * 131 + game.id.length).nextInt(next + 1);
}
