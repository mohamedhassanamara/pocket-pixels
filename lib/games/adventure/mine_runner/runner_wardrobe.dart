import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_shop.dart';
import 'package:pocket_pixels/games/adventure/shared/sprite_tools.dart';

/// Colours of an outfit: helmet, jacket, trousers.
const Map<String, String> _outfits = {
  'red': '75b',
  'moss': '892',
  'berry': 'dc1',
  'frost': '4ab',
  'night': '321',
  'gold': '774',
};

Sprite dressed(Sprite s, String outfit) => recolored(s, '75b', _outfits[outfit] ?? '75b');

final Map<String, Sprite> kCarts = {
  'wood': RunnerSprites.cart,
  'tub': RunnerSprites.tub,
  'melon': RunnerSprites.melon,
  'dragon': RunnerSprites.dragon,
  'gold': RunnerSprites.gold,
};

ShopItem _outfit(String id, String name, int price) =>
    ShopItem(slot: 'outfit', id: id, name: name, price: price, sprite: dressed(RunnerSprites.tilly, id));
ShopItem _cart(String id, String name, int price) =>
    ShopItem(slot: 'cart', id: id, name: name, price: price, sprite: kCarts[id]!);

/// Looks only: nothing here makes a stage easier.
final CampaignShop kOutfitter = CampaignShop(
  title: 'OUTFITTER',
  currency: 'gems',
  coin: RunnerSprites.gem,
  items: [
    _outfit('red', 'Work clothes', 0),
    _outfit('moss', 'Moss jacket', 150),
    _outfit('berry', 'Berry jacket', 300),
    _outfit('frost', 'Frost jacket', 600),
    _outfit('night', 'Night shift', 1000),
    _outfit('gold', 'Gold rush', 2500),
    _cart('wood', 'Wooden cart', 0),
    _cart('tub', 'Bath tub', 250),
    _cart('melon', 'Melon', 500),
    _cart('dragon', 'Dragon', 1200),
    _cart('gold', 'Golden cart', 2500),
  ],
);
