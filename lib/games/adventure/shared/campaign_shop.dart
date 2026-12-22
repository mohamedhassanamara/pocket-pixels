import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_state.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

/// Something to wear or to ride: only for the eye.
class ShopItem {
  const ShopItem({required this.slot, required this.id, required this.name, required this.price, required this.sprite});

  /// Where it goes; one item per slot is in use. Also its key in the save.
  final String slot;
  final String id;
  final String name;

  /// 0 for what everybody has from the start.
  final int price;
  final Sprite sprite;

  String get key => '$slot:$id';
}

/// Cosmetics on the map of a campaign, paid with what is found in its stages.
/// This money exists only inside the campaign.
class CampaignShop {
  const CampaignShop({required this.title, required this.currency, required this.coin, required this.items});

  final String title;

  /// Key of the money in the campaign's save data, also its name.
  final String currency;
  final Sprite coin;
  final List<ShopItem> items;

  int money(CampaignState? c) => ((c?.data[currency] as num?) ?? 0).toInt();

  bool owns(CampaignState? c, ShopItem i) =>
      i.price == 0 || ((c?.data['owned'] as List<dynamic>?)?.contains(i.key) ?? false);

  bool uses(CampaignState? c, ShopItem i) {
    final now = c?.data[i.slot] as String?;
    return now == null ? i.price == 0 : now == i.id;
  }

  /// Puts an item on, buying it first if needed. False without enough money.
  bool take(CampaignState c, ShopItem i) {
    if (!owns(c, i)) {
      if (money(c) < i.price) return false;
      c.data[currency] = money(c) - i.price;
      c.data['owned'] = [...(c.data['owned'] as List<dynamic>? ?? const <dynamic>[]), i.key];
    }
    c.data[i.slot] = i.id;
    return true;
  }
}

/// The shop as a grid of cards on the map screen.
class ShopPanel extends ConsumerWidget {
  const ShopPanel({required this.gameId, required this.shop, super.key});

  final String gameId;
  final CampaignShop shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(progressProvider).peekCampaign(gameId);
    final money = shop.money(c);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SpriteView(shop.coin, cell: 2),
            const SizedBox(width: 8),
            Expanded(child: PixelText('$money ${shop.currency}', size: 9, color: pc(P.yellow))),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in shop.items)
                SizedBox(
                  width: (box.maxWidth - 16) / 3,
                  child: _Card(
                    item: i,
                    owned: shop.owns(c, i),
                    used: shop.uses(c, i),
                    affordable: money >= i.price,
                    onTap: () => ref.read(progressProvider.notifier).update((p) => shop.take(p.campaign(gameId), i)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.item,
    required this.owned,
    required this.used,
    required this.affordable,
    required this.onTap,
  });

  final ShopItem item;
  final bool owned;
  final bool used;
  final bool affordable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final state = used ? 'IN USE' : (owned ? 'USE' : '${item.price}');
    return PixelButton(
      color: pc(used ? P.forest : P.ink),
      semanticLabel: '${item.name}, ${used || owned ? state : 'costs $state'}',
      onPressed: !used && (owned || affordable) ? onTap : null,
      child: Column(
        children: [
          SizedBox(height: 44, child: Center(child: SpriteView(item.sprite, cell: 2))),
          const SizedBox(height: 6),
          PixelText(item.name, size: 6, align: TextAlign.center, maxLines: 2),
          const SizedBox(height: 6),
          PixelText(state, size: 7, color: used || owned || affordable ? pc(P.yellow) : pc(P.grey)),
        ],
      ),
    );
  }
}
