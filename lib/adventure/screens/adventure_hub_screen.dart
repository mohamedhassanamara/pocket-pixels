import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/adventure/screens/hero_widgets.dart';
import 'package:pocket_pixels/adventure/story/story_progress.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/game_cards.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

class AdventureHubScreen extends ConsumerWidget {
  const AdventureHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final accent = GameCategory.adventure.accent;
    if (!p.hero.chosen) {
      return PixelScaffold(title: 'ADVENTURE', accent: accent, body: const ClassPicker());
    }
    final current = StoryProgress.current(p.story);
    return PixelScaffold(
      title: 'ADVENTURE',
      accent: accent,
      actions: const [GoldLabel()],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelButton(
            color: pc(P.forest),
            semanticLabel: 'Story Mode',
            onPressed: () => context.push('/story'),
            child: Row(
              children: [
                const SpriteView(AdventureIcons.map, cell: 4),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PixelText('STORY MODE', size: 12, color: pc(P.yellow)),
                      const SizedBox(height: 6),
                      PixelText(
                        current == null
                            ? 'The End. Replay any time!'
                            : 'Chapter ${current.chapter.number}: ${current.chapter.name}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          HeroCard(hero: p.hero, animate: !p.settings.reduceMotion),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  label: 'HERO',
                  icon: Sprites.person,
                  expand: true,
                  onPressed: () => context.push('/hero'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PixelButton(
                  label: 'CAMP SHOP',
                  icon: AdventureIcons.tent,
                  color: pc(P.brown),
                  expand: true,
                  onPressed: () => context.push('/camp'),
                ),
              ),
            ],
          ),
          const SectionTitle('GAMES'),
          const GameCardGrid(category: GameCategory.adventure),
        ],
      ),
    );
  }
}

class HeroCard extends StatelessWidget {
  const HeroCard({required this.hero, required this.animate, super.key});

  final HeroState hero;
  final bool animate;

  @override
  Widget build(BuildContext context) => PixelPanel(
    child: Row(
      children: [
        HeroPortrait(look: HeroLook.of(hero), animate: animate),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PixelText(hero.name.toUpperCase(), size: 12, color: pc(P.yellow), maxLines: 1),
              const SizedBox(height: 4),
              PixelText('LV ${hero.level} ${hero.cls.label}', color: pc(P.white)),
              const SizedBox(height: 6),
              PixelBar(value: HeroMath.levelProgress(hero.xp), color: pc(P.teal), height: 10),
              const SizedBox(height: 8),
              StatLine(hero.stats),
            ],
          ),
        ),
      ],
    ),
  );
}
