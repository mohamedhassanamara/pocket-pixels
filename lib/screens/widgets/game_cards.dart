import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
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
      fixed: 134,
      text: 92,
      children: [
        for (final g in gamesIn(category))
          GameCard(game: g, stars: p.peekGame(g.id)?.totalStars ?? 0, cleared: p.peekGame(g.id)?.clearedCount ?? 0),
      ],
    );
  }
}

class GameCard extends StatelessWidget {
  const GameCard({required this.game, required this.stars, required this.cleared, super.key});

  final MiniGame game;
  final int stars;
  final int cleared;

  @override
  Widget build(BuildContext context) {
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
          PixelBar(value: cleared / game.levelCount, color: game.category.accent, height: 9),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SpriteView(Sprites.star, cell: 1.5),
              const SizedBox(width: 4),
              PixelText('$stars/${game.levelCount * 3}', size: 6),
            ],
          ),
        ],
      ),
    );
  }
}
