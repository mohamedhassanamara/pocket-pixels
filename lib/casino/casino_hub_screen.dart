import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/casino_rewards.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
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
          const _BankPanel(),
          const SectionTitle('GAMES'),
          const GameCardGrid(category: GameCategory.casino),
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

class _BankPanel extends ConsumerStatefulWidget {
  const _BankPanel();

  @override
  ConsumerState<_BankPanel> createState() => _BankPanelState();
}

class _BankPanelState extends ConsumerState<_BankPanel> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      // Only the Lucky Refill countdown needs a refresh.
      if (ref.read(bankrollServiceProvider).state.broke) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = ref.watch(progressProvider.select((p) => p.bankroll));
    final bank = ref.read(bankrollServiceProvider);
    final wait = bank.luckyWait;
    return PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SpriteView(chipSprite(b.chipSkin), cell: 3),
              const SizedBox(width: 12),
              Expanded(child: PixelText('${b.chips} CHIPS', size: 12, color: pc(P.sand))),
            ],
          ),
          const SizedBox(height: 10),
          PixelText(
            'Chips are play money. They cannot be bought, sold or swapped for anything.',
            size: 7,
            color: pc(P.grey),
            height: 1.7,
          ),
          if (bank.canDailyRefill) ...[
            const SizedBox(height: 10),
            PixelButton(
              label: 'FREE DAILY REFILL TO ${BankrollRules.start}',
              color: pc(P.green),
              expand: true,
              onPressed: bank.dailyRefill,
            ),
          ] else if (wait != null) ...[
            const SizedBox(height: 10),
            PixelButton(
              label: wait == Duration.zero
                  ? 'FREE LUCKY REFILL +${BankrollRules.luckyAmount}'
                  : 'LUCKY REFILL IN ${formatDuration(wait)}',
              color: pc(P.green),
              expand: true,
              onPressed: wait == Duration.zero ? bank.luckyRefill : null,
            ),
          ],
        ],
      ),
    );
  }
}
