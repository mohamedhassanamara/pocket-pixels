import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/runs.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

/// The Weekly Gauntlet: its five games, and the best runs of all weeks.
class GauntletScreen extends ConsumerWidget {
  const GauntletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final week = isoWeekKey(ref.read(clockProvider)());
    final plan = GauntletPlan.forWeek(week, gameRegistry);
    final now = p.gauntlets[week];
    final weeks = p.gauntlets.keys.toList()..sort((a, b) => b.compareTo(a));
    final record = p.gauntlets.values.fold(0, (a, g) => g.points > a ? g.points : a);
    return PixelScaffold(
      title: 'GAUNTLET',
      accent: plan.category.accent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelPanel(
            border: plan.category.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PixelText('WEEK ${week % 100}: ${plan.category.label.toUpperCase()}', size: 10, color: pc(P.yellow)),
                const SizedBox(height: 8),
                const PixelText('Five levels in a row, one try each. Play it as often as you like.', size: 7),
                const SizedBox(height: 12),
                for (final (i, g) in plan.games.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        PixelText('${i + 1}', color: pc(P.grey)),
                        const SizedBox(width: 10),
                        SpriteView(g.iconSprite, cell: 2),
                        const SizedBox(width: 10),
                        Expanded(child: PixelText(g.title.toUpperCase(), maxLines: 1)),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                PixelText(
                  now == null ? 'NOT PLAYED YET' : 'BEST THIS WEEK: ${now.points}',
                  color: pc(now == null ? P.grey : P.green),
                  align: TextAlign.center,
                ),
                const SizedBox(height: 10),
                PixelButton(
                  label: 'START',
                  color: pc(P.green),
                  onPressed: () => unawaited(context.push('/run/gauntlet/$week')),
                ),
              ],
            ),
          ),
          const SectionTitle('YOUR WEEKS'),
          if (weeks.isEmpty) PixelText('Finished gauntlets are listed here.', size: 7, color: pc(P.grey)),
          for (final w in weeks)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: PixelPanel(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                border: p.gauntlets[w]!.points == record && record > 0 ? pc(P.yellow) : null,
                child: Row(
                  children: [
                    Expanded(child: PixelText('${w ~/ 100} WEEK ${w % 100}', size: 7, maxLines: 1)),
                    const SpriteView(Sprites.star, cell: 1.5),
                    const SizedBox(width: 4),
                    PixelText('${p.gauntlets[w]!.stars}/${GauntletPlan.rounds * 3}', size: 7),
                    const SizedBox(width: 12),
                    PixelText('${p.gauntlets[w]!.points}', color: pc(P.yellow)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
