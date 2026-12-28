import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/daily_mix.dart';
import 'package:pocket_pixels/meta/missions.dart';
import 'package:pocket_pixels/meta/pets.dart';
import 'package:pocket_pixels/meta/shop.dart';
import 'package:pocket_pixels/meta/streak.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/progress/xp.dart';
import 'package:pocket_pixels/screens/widgets/card_grid.dart';
import 'package:pocket_pixels/screens/widgets/daily_tab.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.daily = false});

  /// Opens on the Daily tab.
  final bool daily;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late bool _daily = widget.daily;

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(progressProvider);
    final reduce = p.settings.reduceMotion;
    final badge = Shop.byId(p.badge)?.preview;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              key: ValueKey(_daily),
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(child: PixelText('POCKET PIXELS', size: 14, color: pc(P.yellow), shadow: true)),
                    if (badge != null) ...[_WornBadge(profile: p, sprite: badge), const SizedBox(width: 8)],
                    AnimatedSprite(frames: Pets.byId(p.pet).frames, cell: 4, frameMs: 400, animate: !reduce),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    for (final (daily, label, icon) in [
                      (false, 'GAMES', Sprites.home),
                      (true, 'DAILY', Sprites.calendar),
                    ]) ...[
                      if (daily) const SizedBox(width: 8),
                      Expanded(
                        child: PixelButton(
                          label: label,
                          icon: icon,
                          expand: true,
                          color: pc(_daily == daily ? P.blue : P.ink),
                          onPressed: () => setState(() => _daily = daily),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                if (_daily) const DailyTab() else ..._games(p),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _games(PlayerProfile p) => [
    if (p.adventureGift > 0) ...[_RebuiltNotice(coins: p.adventureGift), const SizedBox(height: 12)],
    _PlayerCard(profile: p),
    const SizedBox(height: 12),
    _DailyMixButton(profile: p),
    const SectionTitle("TODAY'S MISSIONS"),
    for (final m in p.missions) _MissionTile(templateId: m.templateId, progress: m.progress, target: m.target),
    const SectionTitle('GAMES'),
    CardGrid(
      columns: MediaQuery.sizeOf(context).width > 560 ? 3 : 2,
      fixed: 110,
      text: 68,
      children: [
        for (final c in GameCategory.values)
          if (c != GameCategory.casino || !p.settings.hideCasino) _CategoryTile(category: c, profile: p),
      ],
    ),
    const SizedBox(height: 16),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        PixelButton(label: 'STATS', icon: Sprites.person, onPressed: () => context.push('/stats')),
        PixelButton(label: 'SHOP', icon: Sprites.cart, color: pc(P.orange), onPressed: () => context.push('/shop')),
        PixelButton(
          label: 'AWARDS',
          icon: Sprites.trophy,
          color: pc(P.forest),
          onPressed: () => context.push('/achievements'),
        ),
        PixelIconButton(icon: Sprites.gear, semanticLabel: 'Settings', onPressed: () => context.push('/settings')),
      ],
    ),
  ];
}

/// The badge of a game, framed in the colour of the rank reached there.
class _WornBadge extends StatelessWidget {
  const _WornBadge({required this.profile, required this.sprite});

  final PlayerProfile profile;
  final Sprite sprite;

  @override
  Widget build(BuildContext context) {
    final game = profile.peekGame(profile.badge.replaceFirst(Shop.badgeId(''), ''));
    final rank = Mastery.forStars(game?.totals.total ?? 0);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: pc(P.ink),
        border: Border.all(color: pc(rank.color), width: kPx),
      ),
      child: SpriteView(sprite, cell: 2),
    );
  }
}

/// Shown once to players of the first Adventure.
class _RebuiltNotice extends ConsumerWidget {
  const _RebuiltNotice({required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelPanel(
    border: GameCategory.adventure.accent,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelText('ADVENTURE HAS BEEN REBUILT!', size: 10, color: pc(P.yellow)),
        const SizedBox(height: 8),
        const PixelText('Eight new campaigns take the place of the old games and story.', size: 7),
        const SizedBox(height: 8),
        Row(
          children: [
            const SpriteView(Sprites.coin, cell: 2),
            const SizedBox(width: 6),
            Expanded(child: PixelText('$coins coins for your old gold and stars', size: 7, color: pc(P.sand))),
          ],
        ),
        const SizedBox(height: 10),
        PixelButton(
          label: 'THANKS!',
          color: GameCategory.adventure.accent,
          onPressed: () => ref.read(progressProvider.notifier).update((p) => p.adventureGift = 0),
        ),
      ],
    ),
  );
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    final level = Xp.levelForXp(profile.xp);
    final now = DateTime.now();
    final streak = StreakLogic.displayed(profile.streak, now);
    final today = StreakLogic.playedToday(profile.streak, now);
    return PixelPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PixelText('LV $level', size: 12, color: pc(P.yellow)),
              const SizedBox(width: 8),
              Expanded(child: PixelText(Xp.titleFor(level).toUpperCase(), color: pc(P.white), maxLines: 1)),
              const SpriteView(Sprites.coin, cell: 3),
              const SizedBox(width: 6),
              PixelText('${profile.coins}', size: 10, color: pc(P.yellow)),
            ],
          ),
          const SizedBox(height: 8),
          PixelBar(value: Xp.levelProgress(profile.xp), color: pc(P.green)),
          const SizedBox(height: 8),
          Row(
            children: [
              SpriteView(streak > 0 ? Sprites.flame : Sprites.flameOff, cell: 3),
              const SizedBox(width: 8),
              Expanded(child: PixelText('$streak DAY STREAK', color: streak > 0 ? pc(P.orange) : pc(P.grey))),
              if (!today)
                Expanded(
                  child: PixelText('PLAY TODAY!', align: TextAlign.right, color: pc(P.grey)),
                ),
              if (today) const SpriteView(Sprites.check, cell: 3),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyMixButton extends ConsumerWidget {
  const _DailyMixButton({required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mix = dailyMixFor(dateKey(DateTime.now()), gameRegistry);
    if (mix.isEmpty) return const SizedBox.shrink();
    final step = ref.read(progressProvider.notifier).dailyMixStepToday();
    final done = step >= mix.length;
    final names = mix.map((id) => gameById(id)!.title).join(' + ');
    return PixelButton(
      color: done ? pc(P.slate) : pc(P.pink),
      sfx: Sfx.select,
      onPressed: done
          ? null
          : () {
              final g = gameById(mix[step])!;
              final level = dailyMixLevel(g, profile, dateKey(DateTime.now()));
              unawaited(context.push('/play/${g.id}/$level?mix=1'));
            },
      child: Column(
        children: [
          PixelText(
            done ? 'DAILY MIX DONE!' : 'DAILY MIX  ${step + 1}/${mix.length}',
            size: 12,
            align: TextAlign.center,
          ),
          const SizedBox(height: 6),
          PixelText(names, align: TextAlign.center, color: pc(P.white)),
        ],
      ),
    );
  }
}

class _MissionTile extends StatelessWidget {
  const _MissionTile({required this.templateId, required this.progress, required this.target});

  final String templateId;
  final int progress;
  final int target;

  @override
  Widget build(BuildContext context) {
    final t = Missions.template(templateId);
    final done = progress >= target;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: PixelPanel(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        border: done ? pc(P.green) : null,
        child: Row(
          children: [
            SpriteView(done ? Sprites.check : Sprites.star, cell: 2),
            const SizedBox(width: 10),
            Expanded(child: PixelText(t?.describe(target) ?? templateId, color: done ? pc(P.green) : null)),
            PixelText('$progress/$target', color: pc(P.grey)),
          ],
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category, required this.profile});

  final GameCategory category;
  final PlayerProfile profile;

  static const Map<GameCategory, Sprite> icons = {
    GameCategory.calm: Sprites.calm,
    GameCategory.focus: Sprites.focus,
    GameCategory.memory: Sprites.memory,
    GameCategory.play: Sprites.playCat,
    GameCategory.adventure: Sprites.adventure,
    GameCategory.casino: Sprites.casino,
  };

  Widget _footer(BuildContext context) {
    switch (category) {
      case GameCategory.casino:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SpriteView(chipSprite(profile.bankroll.chipSkin), cell: 1),
            const SizedBox(width: 6),
            PixelText('${profile.bankroll.chips}', size: 7, color: pc(P.sand)),
          ],
        );
      case GameCategory.calm ||
          GameCategory.focus ||
          GameCategory.memory ||
          GameCategory.play ||
          GameCategory.adventure:
        final games = gamesIn(category);
        final stars = games.fold(0, (a, g) => a + (profile.peekGame(g.id)?.totalStars ?? 0));
        final max = games.fold(0, (a, g) => a + g.levelCount * 3);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SpriteView(Sprites.star, cell: 1.5),
            const SizedBox(width: 4),
            PixelText('$stars/$max', size: 6),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PixelButton(
      color: pc(P.ink),
      onPressed: () => context.push('/category/${category.name}'),
      semanticLabel: '${category.label} games',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SpriteView(icons[category]!, cell: 4),
          const SizedBox(height: 8),
          PixelText(category.label.toUpperCase(), size: 10, color: category.accent),
          const SizedBox(height: 4),
          PixelText(gameCountLabel(category), size: 6, color: pc(P.sand)),
          const SizedBox(height: 4),
          PixelText(category.goal, size: 6, color: pc(P.grey), align: TextAlign.center),
          const SizedBox(height: 6),
          _footer(context),
        ],
      ),
    );
  }
}
