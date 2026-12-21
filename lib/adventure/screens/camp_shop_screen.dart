import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/gear.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/adventure/screens/hero_screen.dart';
import 'package:pocket_pixels/adventure/screens/hero_widgets.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

/// Spends adventure gold on potions, upgrades, a little gear and skins.
class CampShopScreen extends ConsumerWidget {
  const CampShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hero = ref.watch(progressProvider).hero;
    final service = ref.read(heroServiceProvider);

    Widget price(int gold, bool Function() buy, {bool allowed = true}) => PixelButton(
      label: '$gold',
      icon: AdventureIcons.gold,
      color: pc(P.brown),
      sfx: null,
      onPressed: allowed && hero.gold >= gold
          ? () {
              if (buy()) ref.read(audioServiceProvider).play(Sfx.success);
            }
          : null,
    );

    return PixelScaffold(
      title: 'CAMP SHOP',
      accent: pc(P.orange),
      actions: const [GoldLabel()],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelText('Gold comes from Adventure games and the story.', color: pc(P.grey), height: 1.7),
          const SectionTitle('SUPPLIES'),
          PixelPanel(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                const SpriteView(AdventureIcons.potion, cell: 4),
                const SizedBox(width: 12),
                Expanded(child: PixelText('Berry Potion\n${hero.potions}/${HeroState.maxPotions}', height: 2)),
                price(HeroMath.potionPrice, service.buyPotion, allowed: hero.potions < HeroState.maxPotions),
              ],
            ),
          ),
          const SectionTitle('UPGRADES'),
          for (final g in Gear.all.where((g) => hero.gear.containsKey(g.id)))
            GearRow(
              item: g,
              upgrade: hero.gear[g.id]!,
              highlight: hero.equipped[g.slot] == g.id,
              trailing: hero.gear[g.id]! >= Gear.maxUpgrade
                  ? PixelText('MAX', color: pc(P.green))
                  : price(HeroMath.upgradePrice(hero.gear[g.id]!), () => service.upgrade(g.id)),
            ),
          if (Gear.all.any((g) => g.price > 0 && !hero.gear.containsKey(g.id))) ...[
            const SectionTitle('GEAR'),
            for (final g in Gear.all.where((g) => g.price > 0 && !hero.gear.containsKey(g.id)))
              GearRow(item: g, upgrade: 0, trailing: price(g.price, () => service.buyGear(g.id))),
          ],
          if (HeroSkins.all.any((s) => s.price > 0 && !hero.skins.contains(s.id))) ...[
            const SectionTitle('SKINS'),
            for (final s in HeroSkins.all.where((s) => s.price > 0 && !hero.skins.contains(s.id)))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: PixelPanel(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      SpriteView(HeroLook.build(hero.cls, skin: s).idle, cell: 3),
                      const SizedBox(width: 12),
                      Expanded(child: PixelText(s.name)),
                      price(s.price, () => service.buySkin(s.id)),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
