import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/meta/shop.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    Widget section(String title, CosmeticKind kind) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(title),
        for (final item in Shop.items.where(
          (i) =>
              i.kind == kind &&
              (!i.reward || (p.owned.contains(i.id) && (kind != CosmeticKind.frame || !p.settings.hideCasino))),
        ))
          _ShopRow(item: item, profile: p),
      ],
    );
    return PixelScaffold(
      title: 'SHOP',
      accent: pc(P.orange),
      actions: [
        const SpriteView(Sprites.coin, cell: 3),
        const SizedBox(width: 6),
        PixelText('${p.coins}', size: 10, color: pc(P.yellow)),
        const SizedBox(width: 8),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelText(
            'Coins come from levels and missions. Cosmetics only - no real money, ever.',
            color: pc(P.grey),
            height: 2,
          ),
          section('THEMES', CosmeticKind.theme),
          section('HUD FRAMES', CosmeticKind.frame),
          section('PETS', CosmeticKind.pet),
          if (p.owned.contains(Shop.goldenCartridge)) section('CARTRIDGES', CosmeticKind.cartridge),
          if (Shop.items.any((i) => i.kind == CosmeticKind.badge && p.owned.contains(i.id)))
            section('BADGES', CosmeticKind.badge),
        ],
      ),
    );
  }
}

class _ShopRow extends ConsumerWidget {
  const _ShopRow({required this.item, required this.profile});

  final Cosmetic item;
  final PlayerProfile profile;

  bool get _equipped => switch (item.kind) {
    CosmeticKind.theme => profile.theme == item.id,
    CosmeticKind.frame => profile.hudFrame == item.id,
    CosmeticKind.pet => profile.pet == item.id,
    CosmeticKind.cartridge => profile.cartridge == item.id,
    CosmeticKind.badge => profile.badge == item.id,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = item.kind == CosmeticKind.cartridge || profile.owned.contains(item.id);
    final ctrl = ref.read(progressProvider.notifier);
    final preview = switch (item.kind) {
      CosmeticKind.pet => SpriteView(item.preview!, cell: 3),
      CosmeticKind.badge => SpriteView(item.preview!, cell: 2),
      CosmeticKind.cartridge => Container(
        width: 36,
        height: 30,
        color: pc(item.id == Shop.goldenCartridge ? P.yellow : P.slate),
        padding: const EdgeInsets.all(6),
        child: ColoredBox(color: pc(P.ink)),
      ),
      CosmeticKind.frame => Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: pc(P.ink),
          border: Border.all(color: pc(item.frameColor!), width: kPx * 2),
        ),
      ),
      CosmeticKind.theme => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final i in [0, 5, 7, 10, 12])
            Container(width: 9, height: 36, color: (Palette.all[item.id] ?? Palette.standard)[i]),
        ],
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: PixelPanel(
        padding: const EdgeInsets.all(8),
        border: _equipped ? pc(P.yellow) : null,
        child: Row(
          children: [
            SizedBox(width: 48, child: Center(child: preview)),
            const SizedBox(width: 12),
            Expanded(child: PixelText(item.name.toUpperCase(), size: 8)),
            if (_equipped && item.kind == CosmeticKind.badge)
              PixelButton(label: 'TAKE OFF', onPressed: () => ctrl.equip(item.id), color: pc(P.slate))
            else if (_equipped)
              PixelText('EQUIPPED', color: pc(P.yellow), size: 7)
            else if (owned)
              PixelButton(label: 'USE', onPressed: () => ctrl.equip(item.id), color: pc(P.blue))
            else
              PixelButton(
                label: '${item.price}',
                icon: Sprites.coin,
                color: pc(P.orange),
                sfx: null,
                onPressed: profile.coins >= item.price
                    ? () {
                        if (ctrl.buy(item.id)) ref.read(audioServiceProvider).play(Sfx.success);
                      }
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}
