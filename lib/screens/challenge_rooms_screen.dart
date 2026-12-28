import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/depth/play_modes.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

/// The challenge rooms of a campaign.
class ChallengeRoomsScreen extends ConsumerWidget {
  const ChallengeRoomsScreen({required this.game, super.key});

  final CampaignGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final c = p.peekCampaign(game.id);
    final records = p.peekGame(game.id);
    final rooms = game.spec.rooms;
    int stars(int i) => records?.record(LevelMode.challenge, i)?.stars ?? 0;
    final total = [for (var i = 0; i < rooms.length; i++) stars(i)].fold(0, (a, b) => a + b);
    return PixelScaffold(
      title: 'CHALLENGES',
      accent: game.category.accent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: PixelText(game.title.toUpperCase(), color: pc(P.yellow))),
              const SpriteView(Sprites.star, cell: 1.5),
              const SizedBox(width: 4),
              PixelText('$total/${rooms.length * 3}'),
            ],
          ),
          const SizedBox(height: 8),
          PixelText('A room opens once you have cleared its stage.', size: 7, color: pc(P.grey)),
          const SizedBox(height: 12),
          for (final (i, r) in rooms.indexed)
            if (CampaignRules.isCleared(c, r.stage) case final open)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: PixelButton(
                  color: pc(P.ink),
                  semanticLabel: 'Room ${i + 1}, ${r.name}, ${open ? '${stars(i)} stars' : 'locked'}',
                  onPressed: open
                      ? () => unawaited(context.push(playPath(game.id, i, mode: LevelMode.challenge)))
                      : null,
                  child: Row(
                    children: [
                      SizedBox(width: 26, child: PixelText('${i + 1}', color: pc(P.grey))),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PixelText(r.name.toUpperCase(), color: pc(open ? P.yellow : P.grey)),
                            const SizedBox(height: 5),
                            PixelText(open ? r.text : 'Stage ${game.spec.stages[r.stage].label}', size: 6),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (open) StarRow(earned: stars(i), cell: 1.5) else const SpriteView(Sprites.lock, cell: 2),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
