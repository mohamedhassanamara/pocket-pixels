import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

class LevelSelectScreen extends ConsumerWidget {
  const LevelSelectScreen({required this.game, super.key});

  final MiniGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = this.game;
    final g = ref.watch(progressProvider).peekGame(game.id) ?? GameProgress();
    final accent = game.category.accent;
    return PixelScaffold(
      title: game.title.toUpperCase(),
      accent: accent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelPanel(
            child: Row(
              children: [
                SpriteView(game.iconSprite, cell: 4),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PixelText(game.tagline, color: pc(P.white)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const SpriteView(Sprites.star, cell: 1.5),
                          const SizedBox(width: 4),
                          PixelText('${g.totalStars}/${game.levelCount * 3}', color: pc(P.yellow)),
                          if (game.hasEndlessMode && g.endlessBest > 0) ...[
                            const SizedBox(width: 12),
                            PixelText('BEST ${g.endlessBest}', color: pc(P.grey)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  label: 'HOW TO PLAY',
                  icon: Sprites.question,
                  color: pc(P.slate),
                  expand: true,
                  onPressed: () => showPixelDialog<void>(
                    context,
                    title: 'HOW TO PLAY',
                    body: PixelText(game.howToPlay, height: 2),
                    actions: [PixelButton(label: 'OK', onPressed: () => Navigator.of(context).pop())],
                  ),
                ),
              ),
              if (game.hasEndlessMode) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: PixelButton(
                    label: game.category == GameCategory.calm ? 'ZEN' : 'ENDLESS',
                    icon: Sprites.infinity,
                    color: accent,
                    expand: true,
                    onPressed: () => context.push('/play/${game.id}/-1'),
                  ),
                ),
              ],
            ],
          ),
          if (game is CasinoGame) ...[
            const SizedBox(height: 8),
            PixelButton(
              label: 'ODDS & PAYOUTS',
              icon: Sprites.dice,
              color: pc(P.slate),
              expand: true,
              onPressed: () => showOddsDialog(context, game),
            ),
            const SectionTitle('TABLES'),
            for (var i = 0; i < game.tables.length; i++)
              _TableRow(
                index: i,
                mission: game.tables[i],
                record: g.level(i),
                unlocked: g.isUnlocked(i),
                onTap: () => context.push('/play/${game.id}/$i'),
              ),
          ] else ...[
            const SectionTitle('LEVELS'),
            LayoutBuilder(
              builder: (context, c) {
                final cols = c.maxWidth > 480 ? 6 : 5;
                return GridView.count(
                  crossAxisCount: cols,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 0.8,
                  children: [
                    for (var i = 0; i < game.levelCount; i++)
                      _LevelNode(
                        index: i,
                        record: g.level(i),
                        unlocked: g.isUnlocked(i),
                        current: i == g.nextLevel(game.levelCount) && !g.level(i).cleared,
                        accent: accent,
                        onTap: () => context.push('/play/${game.id}/$i'),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// A casino table with its goal spelled out.
class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.index,
    required this.mission,
    required this.record,
    required this.unlocked,
    required this.onTap,
  });

  final int index;
  final TableMission mission;
  final LevelRecord record;
  final bool unlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: PixelButton(
      color: pc(P.ink),
      onPressed: unlocked ? onTap : null,
      semanticLabel: 'Table ${index + 1}, ${unlocked ? '${record.stars} stars' : 'locked'}',
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: unlocked
                ? PixelText('${index + 1}', size: 12, color: GameCategory.casino.accent)
                : const SpriteView(Sprites.lock, cell: 2),
          ),
          Expanded(child: PixelText(mission.goal, color: unlocked ? null : pc(P.grey))),
          const SizedBox(width: 8),
          StarRow(earned: record.stars),
        ],
      ),
    ),
  );
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.index,
    required this.record,
    required this.unlocked,
    required this.current,
    required this.accent,
    required this.onTap,
  });

  final int index;
  final LevelRecord record;
  final bool unlocked;
  final bool current;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PixelButton(
      color: !unlocked
          ? pc(P.ink)
          : current
          ? accent
          : pc(P.slate),
      onPressed: unlocked ? onTap : null,
      semanticLabel: unlocked ? 'Level ${index + 1}, ${record.stars} stars' : 'Level ${index + 1}, locked',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (unlocked) PixelText('${index + 1}', size: 10) else const SpriteView(Sprites.lock, cell: 2),
          const SizedBox(height: 4),
          if (unlocked) FittedBox(child: StarRow(earned: record.stars, cell: 1)),
        ],
      ),
    );
  }
}
