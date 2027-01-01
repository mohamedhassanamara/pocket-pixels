import 'dart:math' as math;

import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// Your Mix: one game after another for as long as the player likes, with no
/// daily limit. Never Casino.
abstract final class YourMix {
  /// How many games go by before one may come again.
  static const memory = 10;

  /// The kinds the mix changes between, so two alike never follow each other.
  static int? _kind(GameCategory c) => switch (c) {
    GameCategory.calm => 0,
    GameCategory.focus || GameCategory.memory => 1,
    GameCategory.play || GameCategory.adventure => 2,
    GameCategory.casino => null,
  };

  /// Draws a game of another kind than the last one and not among [recent],
  /// the ids drawn before, oldest first.
  static MiniGame draw(List<MiniGame> games, List<String> recent, math.Random random) {
    final last = games.where((g) => g.id == recent.lastOrNull).firstOrNull;
    final byKind = <int, List<MiniGame>>{};
    for (final g in games) {
      final kind = _kind(g.category);
      if (kind == null || recent.contains(g.id) || (last != null && kind == _kind(last.category))) continue;
      byKind.putIfAbsent(kind, () => []).add(g);
    }
    final kinds = byKind.values.toList();
    final pool = kinds[random.nextInt(kinds.length)];
    return pool[random.nextInt(pool.length)];
  }

  /// The level to play of [game]: the next open one. For a campaign, or a game
  /// with nothing left to earn, any level that can already be played.
  static int level(MiniGame game, PlayerProfile p, math.Random random) {
    final g = p.peekGame(game.id) ?? GameProgress();
    final next = game.hasWorlds ? WorldRules.nextLevel(g) : g.nextLevel(game.levelCount);
    if (game.hasWorlds && g.level(next).stars < 3) return next;
    return random.nextInt(next + 1);
  }
}
