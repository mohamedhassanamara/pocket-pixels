import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/adventure/story/story_progress.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/progress/xp.dart';
import 'package:pocket_pixels/screens/widgets/pixel_bar_chart.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final showCasino = !p.settings.hideCasino;
    // Casino tables have their own section and never count as levels.
    final levelGames = [
      for (final g in gameRegistry)
        if (g.category != GameCategory.casino) g,
    ];
    final categories = [
      for (final c in GameCategory.values)
        if (c != GameCategory.casino || showCasino) c,
    ];
    final level = Xp.levelForXp(p.xp);
    final byCat = {
      for (final c in categories) c: gamesIn(c).fold<int>(0, (a, g) => a + (p.peekGame(g.id)?.playTimeMs ?? 0)),
    };
    final maxCat = byCat.values.fold<int>(1, (a, b) => b > a ? b : a);
    final cleared = levelGames.fold(0, (a, g) => a + (p.peekGame(g.id)?.clearedCount ?? 0));
    final stars = levelGames.fold(0, (a, g) => a + (p.peekGame(g.id)?.totalStars ?? 0));
    final chapters = StoryProgress.chaptersDone(p.story);
    final reaction = p.counters['bestReactionMs'];
    final moods = p.moods.where((m) => m.after != null).toList();
    final recentMoods = moods.length > 10 ? moods.sublist(moods.length - 10) : moods;

    Widget stat(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: PixelText(k, color: pc(P.grey))),
          PixelText(v),
        ],
      ),
    );

    return PixelScaffold(
      title: 'PROFILE',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PixelText('LV $level  ${Xp.titleFor(level).toUpperCase()}', size: 10, color: pc(P.yellow)),
                const SizedBox(height: 8),
                PixelBar(value: Xp.levelProgress(p.xp)),
                const SizedBox(height: 4),
                PixelText('${p.xp} XP  -  next at ${Xp.xpForLevel(level + 1)}', size: 6, color: pc(P.grey)),
                const SizedBox(height: 8),
                stat('LEVELS CLEARED', '$cleared'),
                stat('TOTAL STARS', '$stars'),
                stat('BEST STREAK', '${p.streak.best} days'),
                stat('BEST REACTION', reaction == null ? '-' : '${reaction.round()} ms'),
                stat('LONGEST ECHO', '${p.counter('longestEcho').round()}'),
                stat('BUBBLES POPPED', '${p.counter('bubblesPopped').round()}'),
              ],
            ),
          ),
          const SectionTitle('ADVENTURE'),
          PixelPanel(
            child: Column(
              children: [
                stat('HERO LEVEL', '${p.hero.level}'),
                stat('BOSSES DEFEATED', '${p.counter('bossesDefeated').round()}'),
                stat('CHAPTERS DONE', '$chapters/${StoryData.chapters.length}'),
              ],
            ),
          ),
          if (showCasino) ...[
            const SectionTitle('CASINO'),
            PixelPanel(
              child: Column(
                children: [
                  stat('ROUNDS PLAYED', '${p.bankroll.rounds}'),
                  stat('NET CHIPS', '${p.bankroll.net > 0 ? '+' : ''}${p.bankroll.net}'),
                  stat('TIME PLAYED', formatDuration(Duration(milliseconds: byCat[GameCategory.casino]!))),
                ],
              ),
            ),
          ],
          const SectionTitle('TIME PLAYED'),
          for (final c in categories)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(width: 80, child: PixelText(c.label.toUpperCase(), color: c.accent, size: 7)),
                  Expanded(
                    child: PixelBar(value: byCat[c]! / maxCat, color: c.accent),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 56,
                    child: PixelText(
                      formatDuration(Duration(milliseconds: byCat[c]!)),
                      size: 7,
                      align: TextAlign.right,
                    ),
                  ),
                ],
              ),
            ),
          const SectionTitle('N-BACK ACCURACY'),
          if (p.nbackTrend.isEmpty)
            PixelText('Play N-Back Blocks to see your trend.', color: pc(P.grey))
          else
            PixelPanel(child: PixelBarChart(values: p.nbackTrend, max: 100)),
          if (p.settings.moodCheckIn) ...[
            const SectionTitle('MOOD (BEFORE / AFTER)'),
            if (recentMoods.isEmpty)
              PixelText('Optional check-ins from Calm games show here.', color: pc(P.grey))
            else
              PixelPanel(
                child: PixelBarChart(
                  values: [
                    for (final m in recentMoods) ...[m.before, m.after!],
                  ],
                  max: 5,
                  color: pc(P.teal),
                ),
              ),
          ],
          const SectionTitle('STARS PER GAME'),
          for (final g in [...levelGames, if (showCasino) ...gamesIn(GameCategory.casino)])
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  SpriteView(g.iconSprite, cell: 1.5),
                  const SizedBox(width: 8),
                  Expanded(child: PixelText(g.title, size: 7)),
                  PixelText('${p.peekGame(g.id)?.totalStars ?? 0}/${g.levelCount * 3}', size: 7, color: pc(P.yellow)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
