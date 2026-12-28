import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/adventure/shared/adventure_daily.dart';
import 'package:pocket_pixels/games/depth/level_intro.dart';
import 'package:pocket_pixels/games/depth/play_modes.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/runs.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

/// The Daily tab of Home: the Weekly Gauntlet and the challenge of the day of
/// every game that has one.
class DailyTab extends ConsumerWidget {
  const DailyTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final now = ref.read(clockProvider)();
    final today = dateKey(now);
    final games = dailyGames(gameRegistry);
    final done = games.where((g) => p.peekGame(g.id)?.record(LevelMode.daily, today)?.cleared ?? false).length;
    final week = isoWeekKey(now);
    final plan = GauntletPlan.forWeek(week, gameRegistry);
    final best = p.gauntlets[week];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelButton(
          color: pc(P.ink),
          semanticLabel: 'Weekly Gauntlet',
          onPressed: () => unawaited(context.push('/gauntlet')),
          child: Row(
            children: [
              const SpriteView(Sprites.glove, cell: 4),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PixelText('WEEKLY GAUNTLET', size: 10, color: pc(P.yellow)),
                    const SizedBox(height: 6),
                    PixelText(
                      'Five ${plan.category.label} games in a row${best == null ? '' : '. Best: ${best.points}'}',
                      size: 7,
                    ),
                  ],
                ),
              ),
              if (best != null) const SpriteView(Sprites.check, cell: 2),
            ],
          ),
        ),
        const SectionTitle('DAILY CHALLENGES'),
        Row(
          children: [
            Expanded(
              child: PixelBar(value: games.isEmpty ? 0 : done / games.length, color: pc(P.green), height: 9),
            ),
            const SizedBox(width: 10),
            PixelText('$done/${games.length}', color: pc(done == games.length ? P.green : P.grey)),
          ],
        ),
        for (final c in GameCategory.values)
          if (games.any((g) => g.category == c)) ...[
            SectionTitle(c.label.toUpperCase(), color: c.accent),
            for (final g in games)
              if (g.category == c)
                _DailyRow(game: g, date: today, record: p.peekGame(g.id)?.record(LevelMode.daily, today)),
          ],
        SectionTitle('ADVENTURE', color: GameCategory.adventure.accent),
        _AdventureRow(
          daily: AdventureDaily.of(p, gameRegistry, today),
          date: today,
          done: AdventureDaily.done(p, gameRegistry, today),
        ),
      ],
    );
  }
}

/// The Adventure stage of the day.
class _AdventureRow extends StatelessWidget {
  const _AdventureRow({required this.daily, required this.date, required this.done});

  final AdventureDaily daily;
  final int date;
  final bool done;

  @override
  Widget build(BuildContext context) => PixelButton(
    color: pc(P.ink),
    semanticLabel: 'Adventure daily challenge, ${daily.game.title}${done ? ', done' : ''}',
    onPressed: () => unawaited(context.push(playPath(daily.game.id, date, mode: LevelMode.daily))),
    child: Row(
      children: [
        SpriteView(daily.game.iconSprite, cell: 2),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PixelText('${daily.game.title} ${daily.stage.label}'.toUpperCase(), maxLines: 1),
              const SizedBox(height: 5),
              PixelText(daily.twist.text, size: 6, color: pc(P.grey)),
            ],
          ),
        ),
        if (done) const SpriteView(Sprites.check, cell: 2),
      ],
    ),
  );
}

class _DailyRow extends StatelessWidget {
  const _DailyRow({required this.game, required this.date, required this.record});

  final MiniGame game;
  final int date;
  final LevelRecord? record;

  @override
  Widget build(BuildContext context) {
    final done = record?.cleared ?? false;
    final twists = LevelConfig.daily(game, date).modifiers;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: PixelButton(
        color: pc(P.ink),
        semanticLabel: '${game.title}, daily challenge${done ? ', done' : ''}',
        onPressed: () => unawaited(context.push(playPath(game.id, date, mode: LevelMode.daily))),
        child: Row(
          children: [
            SpriteView(game.iconSprite, cell: 2),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PixelText(game.title.toUpperCase(), maxLines: 1),
                  const SizedBox(height: 5),
                  PixelText(
                    done ? 'BEST ${record!.bestScore}' : [for (final m in twists) m.label].join(', '),
                    size: 6,
                    color: pc(done ? P.green : P.grey),
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (done) ...[
              StarRow(earned: record!.stars, cell: 1.5),
              const SizedBox(width: 8),
              const SpriteView(Sprites.check, cell: 2),
            ] else
              for (final m in twists) ModifierBadge(m, cell: 2),
          ],
        ),
      ),
    );
  }
}
