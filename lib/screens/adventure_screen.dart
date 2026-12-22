import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_state.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/shop.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/card_grid.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

/// The shelf of Adventure cartridges.
class AdventureScreen extends ConsumerWidget {
  const AdventureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final games = gamesIn(GameCategory.adventure).whereType<CampaignGame>();
    return PixelScaffold(
      title: 'ADVENTURE',
      accent: GameCategory.adventure.accent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PixelText('Pick a cartridge. Each one is a whole campaign.', align: TextAlign.center),
          const SizedBox(height: 16),
          CardGrid(
            columns: MediaQuery.sizeOf(context).width > 560 ? 3 : 2,
            fixed: 160,
            text: 56,
            children: [
              for (final g in games)
                CartridgeCard(game: g, state: p.peekCampaign(g.id), golden: p.cartridge == Shop.goldenCartridge),
            ],
          ),
          const SizedBox(height: 16),
          PixelButton(
            label: 'TROPHY HALL',
            icon: Sprites.trophy,
            color: pc(P.forest),
            onPressed: () => context.push('/trophies'),
          ),
        ],
      ),
    );
  }
}

class CartridgeCard extends StatelessWidget {
  const CartridgeCard({required this.game, required this.state, super.key, this.golden = false});

  final CampaignGame game;
  final CampaignState? state;
  final bool golden;

  @override
  Widget build(BuildContext context) {
    final done = CampaignRules.completion(state);
    final cleared = state?.endingSeen ?? false;
    final percent = (done * 100).floor();
    return PixelButton(
      color: pc(P.ink),
      semanticLabel: '${game.title}, $percent percent${cleared ? ', cleared' : ''}',
      onPressed: () => context.push('/game/${game.id}'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            child: CartridgeArt(game: game, golden: golden),
          ),
          const SizedBox(height: 8),
          PixelText(
            game.title.toUpperCase(),
            size: 8,
            color: game.category.accent,
            align: TextAlign.center,
            maxLines: 2,
          ),
          const SizedBox(height: 6),
          PixelText(cleared ? '$percent% CLEARED' : '$percent%', size: 6, color: pc(cleared ? P.yellow : P.grey)),
          const SizedBox(height: 6),
          PixelBar(value: done, color: game.category.accent, height: 9),
        ],
      ),
    );
  }
}

/// A game cartridge with the campaign's title art on its label.
class CartridgeArt extends StatelessWidget {
  const CartridgeArt({required this.game, super.key, this.scale = 1.5, this.golden = false});

  final CampaignGame game;
  final double scale;
  final bool golden;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(88, 72) * scale,
    painter: _CartridgePainter(game, scale, golden: golden),
  );
}

class _CartridgePainter extends CustomPainter {
  _CartridgePainter(this.game, this.scale, {required this.golden});

  final CampaignGame game;
  final double scale;
  final bool golden;

  @override
  void paint(Canvas canvas, Size size) {
    final body = pc(golden ? P.yellow : P.slate);
    final dark = pc(golden ? P.orange : P.navy);
    final p = pixelPaint(body);
    canvas
      ..save()
      ..scale(scale)
      ..drawRect(const Rect.fromLTWH(2, 0, 84, 66), p)
      ..drawRect(const Rect.fromLTWH(0, 4, 88, 58), p)
      ..drawRect(const Rect.fromLTWH(14, 66, 60, 6), p);
    p.color = dark;
    for (var x = 18.0; x < 70; x += 8) {
      canvas.drawRect(Rect.fromLTWH(x, 67, 4, 5), p);
    }
    for (final y in const [56.0, 59.0]) {
      canvas.drawRect(Rect.fromLTWH(24, y + 1, 40, 1), p);
    }
    canvas
      ..drawRect(const Rect.fromLTWH(7, 5, 74, 50), p)
      ..translate(8, 6);
    game.spec.cover.paint(canvas, const Size(72, 48));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CartridgePainter old) => old.game != game || old.golden != golden;
}
