import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/depth/rank_medal.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/runs.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/card_grid.dart';

/// Cards for every game in [category].
class GameCardGrid extends ConsumerWidget {
  const GameCardGrid({required this.category, super.key});

  final GameCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    return CardGrid(
      columns: MediaQuery.sizeOf(context).width > 560 ? 3 : 2,
      fixed: 140,
      text: 100,
      children: [for (final g in gamesIn(category)) GameCard(game: g, progress: p.peekGame(g.id) ?? GameProgress())],
    );
  }
}

class GameCard extends StatelessWidget {
  const GameCard({required this.game, required this.progress, super.key});

  final MiniGame game;
  final GameProgress progress;

  /// Best Endless run: rounds, or points where the game has its own.
  int get _run => hasOwnEndless(game)
      ? progress.endlessBest
      : game.hasWorlds
      ? progress.record(LevelMode.endless, 0)?.bestScore ?? 0
      : 0;

  @override
  Widget build(BuildContext context) {
    final stars = progress.totals.total;
    final rank = game.hasWorlds ? Mastery.forStars(stars) : Mastery.none;
    return PixelButton(
      color: pc(P.ink),
      semanticLabel: game.title,
      onPressed: () => context.push('/game/${game.id}'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SpriteView(game.iconSprite, cell: 4),
          const SizedBox(height: 8),
          PixelText(
            game.title.toUpperCase(),
            size: 8,
            color: game.category.accent,
            align: TextAlign.center,
            maxLines: 2,
          ),
          const SizedBox(height: 6),
          PixelText(game.tagline, size: 6, color: pc(P.grey), align: TextAlign.center, maxLines: 3),
          const SizedBox(height: 8),
          PixelBar(value: progress.clearedCount / game.levelCount, color: game.category.accent, height: 9),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (rank != Mastery.none) ...[RankMedal(rank, cell: 1.5), const SizedBox(width: 6)],
              const SpriteView(Sprites.star, cell: 1.5),
              const SizedBox(width: 4),
              PixelText('$stars/${game.levelCount * 3}', size: 6),
            ],
          ),
          if (_run > 0) ...[
            const SizedBox(height: 6),
            PixelText('BEST RUN $_run', size: 6, color: pc(P.sand), maxLines: 1),
          ],
        ],
      ),
    );
  }
}
