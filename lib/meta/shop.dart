import 'package:pocket_pixels/casino/casino_rewards.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/pets.dart';

enum CosmeticKind { theme, frame, pet, cartridge, badge }

class Cosmetic {
  const Cosmetic(this.id, this.kind, this.name, this.price, {this.frameColor, this.preview, this.reward = false});

  final String id;
  final CosmeticKind kind;
  final String name;
  final int price;
  final int? frameColor; // palette index for HUD frames
  final Sprite? preview;

  /// Earned by playing, never sold. Listed only once owned.
  final bool reward;
}

abstract final class Shop {
  /// Given for the epilogue of the eight campaigns.
  static const goldenCartridge = 'cartridge_golden';

  /// Badge of a game, given for its first rank.
  static String badgeId(String gameId) => 'badge_$gameId';

  static final items = <Cosmetic>[
    const Cosmetic('standard', CosmeticKind.theme, 'Pocket', 0),
    const Cosmetic('dusk', CosmeticKind.theme, 'Dusk', 150),
    const Cosmetic('moss', CosmeticKind.theme, 'Moss', 150),
    const Cosmetic('classic', CosmeticKind.frame, 'Classic', 0, frameColor: 2),
    const Cosmetic('gold', CosmeticKind.frame, 'Gold', 80, frameColor: 7),
    const Cosmetic('mint', CosmeticKind.frame, 'Mint', 80, frameColor: 10),
    const Cosmetic('rose', CosmeticKind.frame, 'Rose', 80, frameColor: 13),
    for (final f in CasinoRewards.frames)
      Cosmetic(f.id, CosmeticKind.frame, f.name, 0, frameColor: f.color, reward: true),
    const Cosmetic('cartridge_grey', CosmeticKind.cartridge, 'Grey', 0),
    const Cosmetic(goldenCartridge, CosmeticKind.cartridge, 'Golden', 0, reward: true),
    for (final pet in Pets.all) Cosmetic(pet.id, CosmeticKind.pet, pet.name, pet.price, preview: pet.frames.first),
    for (final g in gameRegistry)
      if (g.hasWorlds)
        Cosmetic(badgeId(g.id), CosmeticKind.badge, '${g.title} badge', 0, preview: g.iconSprite, reward: true),
  ];

  static Cosmetic? byId(String id) {
    for (final c in items) {
      if (c.id == id) return c;
    }
    return null;
  }

  static int frameColor(String id) => byId(id)?.frameColor ?? 2;
}
