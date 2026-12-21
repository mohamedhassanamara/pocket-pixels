import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/casino_rewards.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/game_cards.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

class CasinoHubScreen extends ConsumerWidget {
  const CasinoHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final accent = GameCategory.casino.accent;
    return PixelScaffold(
      title: 'CASINO',
      accent: accent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BankPanel(bankroll: p.bankroll),
          const SectionTitle('GAMES'),
          if (p.bankroll.empty) const _LockedPanel() else const GameCardGrid(category: GameCategory.casino),
          const SectionTitle('CHIP STYLE'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in CasinoRewards.chips)
                if (c.id == 'chip_classic' || p.owned.contains(c.id))
                  PixelButton(
                    color: p.bankroll.chipSkin == c.id ? pc(P.forest) : pc(P.ink),
                    semanticLabel: '${c.name} chips',
                    onPressed: () => ref.read(bankrollServiceProvider).useChipSkin(c.id),
                    child: SpriteView(chipSprite(c.id), cell: 2),
                  ),
            ],
          ),
          const SizedBox(height: 8),
          PixelText('Finish table 3 of a game to earn its chip style.', size: 7, color: pc(P.grey), height: 1.7),
        ],
      ),
    );
  }
}

class _BankPanel extends StatelessWidget {
  const _BankPanel({required this.bankroll});

  final BankrollState bankroll;

  @override
  Widget build(BuildContext context) => PixelPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SpriteView(chipSprite(bankroll.chipSkin), cell: 3),
            const SizedBox(width: 12),
            Expanded(child: PixelText('${bankroll.chips} CHIPS', size: 12, color: pc(P.sand))),
          ],
        ),
        const SizedBox(height: 10),
        PixelText(
          'Chips are play money. They cannot be bought, sold or swapped for anything.',
          size: 7,
          color: pc(P.grey),
          height: 1.7,
        ),
      ],
    ),
  );
}

/// Takes the place of the games while the balance is 0.
class _LockedPanel extends ConsumerWidget {
  const _LockedPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: SpriteView(Sprites.lock, cell: 4)),
        const SizedBox(height: 12),
        RefillCountdown(
          bank: ref.read(bankrollServiceProvider),
          builder: (context, wait) => PixelText(
            'Out of chips — refill in ${formatRefillWait(wait)}',
            size: 10,
            color: pc(P.yellow),
            align: TextAlign.center,
            height: 1.8,
          ),
        ),
        const SizedBox(height: 12),
        PixelText(
          'The balance goes back to ${BankrollRules.start} seven days after it reached 0. Plenty else to play until then!',
          size: 7,
          color: pc(P.grey),
          align: TextAlign.center,
          height: 1.7,
        ),
        const SizedBox(height: 12),
        PixelButton(label: 'OTHER GAMES', color: pc(P.green), expand: true, onPressed: () => context.go('/')),
      ],
    ),
  );
}
