import 'package:pocket_pixels/adventure/hero/gear_shapes.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

enum GearSlot {
  weapon('Weapon'),
  armor('Armor'),
  charm('Charm');

  GearSlot(this.label);

  final String label;
}

class GearItem {
  GearItem(this.id, this.name, this.slot, Sprite shape, String colors, this.bonus, {this.price = 0})
    : sprite = tintShape(shape, colors),
      tint = colors[0],
      shade = colors[1];

  final String id;
  final String name;
  final GearSlot slot;
  final HeroStats bonus;

  /// Gold price at the camp shop, or 0 if it is only found.
  final int price;
  final Sprite sprite;

  /// Palette digits used to recolour the hero.
  final String tint;
  final String shade;

  /// Each upgrade adds 1 to the slot's main stat (2 HP for charms).
  HeroStats bonusAt(int upgrade) =>
      bonus +
      switch (slot) {
        GearSlot.weapon => HeroStats(atk: upgrade),
        GearSlot.armor => HeroStats(def: upgrade),
        GearSlot.charm => HeroStats(hp: upgrade * 2),
      };
}

/// Every gear piece and where it is found.
abstract final class Gear {
  static const maxUpgrade = 3;
  static const starterIds = ['twig', 'tunic', 'acorn'];

  static final List<GearItem> all = [
    GearItem('twig', 'Trusty Twig', GearSlot.weapon, GearShapes.spear, 'fe8', const HeroStats(atk: 1)),
    GearItem('copper_sword', 'Copper Sword', GearSlot.weapon, GearShapes.sword, '6f7', const HeroStats(atk: 2)),
    GearItem('reed_bow', 'Reed Bow', GearSlot.weapon, GearShapes.bow, '894', const HeroStats(atk: 2, spd: 1)),
    GearItem('spark_staff', 'Spark Staff', GearSlot.weapon, GearShapes.staff, 'f76', const HeroStats(atk: 3)),
    GearItem('soup_ladle', 'Soup Ladle', GearSlot.weapon, GearShapes.hammer, '324', const HeroStats(hp: 2, atk: 2)),
    GearItem('iron_spear', 'Iron Spear', GearSlot.weapon, GearShapes.spear, '435', const HeroStats(atk: 3)),
    GearItem('moon_quill', 'Moon Quill', GearSlot.weapon, GearShapes.quill, 'c47', const HeroStats(atk: 3, spd: 1)),
    GearItem('comet_bow', 'Comet Bow', GearSlot.weapon, GearShapes.bow, 'b45', const HeroStats(atk: 4)),
    GearItem('blossom_staff', 'Blossom Staff', GearSlot.weapon, GearShapes.staff, '9d4', const HeroStats(atk: 3)),
    GearItem('frost_blade', 'Frost Blade', GearSlot.weapon, GearShapes.sword, 'a4b', const HeroStats(atk: 4)),
    GearItem(
      'thunder_mallet',
      'Thunder Mallet',
      GearSlot.weapon,
      GearShapes.hammer,
      '762',
      const HeroStats(atk: 5),
      price: 300,
    ),
    GearItem('tunic', 'Plain Tunic', GearSlot.armor, GearShapes.tunic, 'b2e', const HeroStats(def: 1)),
    GearItem('patch_vest', 'Patchwork Vest', GearSlot.armor, GearShapes.tunic, 'd57', const HeroStats(hp: 2, def: 1)),
    GearItem('leather', 'Leather Jerkin', GearSlot.armor, GearShapes.tunic, 'fe7', const HeroStats(def: 2)),
    GearItem('ranger_cloak', 'Rain Cloak', GearSlot.armor, GearShapes.cloak, 'a9e', const HeroStats(def: 1, spd: 1)),
    GearItem('moss_cloak', 'Moss Cloak', GearSlot.armor, GearShapes.cloak, '89e', const HeroStats(hp: 1, def: 2)),
    GearItem('bronze_plate', 'Bronze Plate', GearSlot.armor, GearShapes.plate, '6f7', const HeroStats(hp: 2, def: 2)),
    GearItem('tide_robe', 'Tide Robe', GearSlot.armor, GearShapes.cloak, 'ba4', const HeroStats(hp: 3, def: 2)),
    GearItem('ember_mail', 'Ember Mail', GearSlot.armor, GearShapes.plate, '567', const HeroStats(def: 3)),
    GearItem('star_robe', 'Star Robe', GearSlot.armor, GearShapes.cloak, 'c27', const HeroStats(atk: 1, def: 3)),
    GearItem(
      'royal_plate',
      'Royal Plate',
      GearSlot.armor,
      GearShapes.plate,
      '437',
      const HeroStats(hp: 2, def: 4),
      price: 300,
    ),
    GearItem('acorn', 'Lucky Acorn', GearSlot.charm, GearShapes.amulet, 'fef', const HeroStats(hp: 2)),
    GearItem('copper_ring', 'Copper Ring', GearSlot.charm, GearShapes.ring, '6f5', const HeroStats(atk: 1)),
    GearItem('clover', 'Five-Leaf Clover', GearSlot.charm, GearShapes.clover, '899', const HeroStats(hp: 2, spd: 1)),
    GearItem('swift_boots', 'Swift Boots', GearSlot.charm, GearShapes.boots, 'fe4', const HeroStats(spd: 2)),
    GearItem('owl_ring', 'Owl Ring', GearSlot.charm, GearShapes.ring, '32c', const HeroStats(def: 1, spd: 1)),
    GearItem('ruby_amulet', 'Ruby Amulet', GearSlot.charm, GearShapes.amulet, '7f5', const HeroStats(hp: 4)),
    GearItem('ember_ring', 'Ember Ring', GearSlot.charm, GearShapes.ring, '567', const HeroStats(atk: 2)),
    GearItem('frost_boots', 'Frost Boots', GearSlot.charm, GearShapes.boots, 'ab4', const HeroStats(def: 1, spd: 2)),
    GearItem('sun_amulet', 'Sun Amulet', GearSlot.charm, GearShapes.amulet, '677', const HeroStats(hp: 4, atk: 1)),
    GearItem(
      'crown_ring',
      'Tiny Crown',
      GearSlot.charm,
      GearShapes.crown,
      '76d',
      const HeroStats(hp: 2, atk: 1, def: 1, spd: 1),
    ),
  ];

  static final Map<String, GearItem> _byId = {for (final g in all) g.id: g};

  static GearItem? byId(String id) => _byId[id];

  /// First clears of the ten Boss Duel bosses, in order.
  static const _bossDrops = [
    'copper_sword', 'patch_vest', 'copper_ring', 'leather', 'soup_ladle', //
    'clover', 'moss_cloak', 'iron_spear', 'ember_ring', 'comet_bow',
  ];

  /// First clears of level 10 and level 20 of the other games.
  static const _gameDrops = {
    'dungeon_dash': ['reed_bow', 'bronze_plate'],
    'sky_ruins': ['swift_boots', 'frost_boots'],
    'tactics_camp': ['ranger_cloak', 'owl_ring'],
    'arrow_ranger': ['moon_quill', 'ruby_amulet'],
    'rune_gate': ['spark_staff', 'sun_amulet'],
  };

  /// The gear found by first clearing [levelIndex] of [gameId], if any.
  static String? dropFor(String gameId, int levelIndex) {
    if (gameId == 'boss_duel') {
      return levelIndex >= 0 && levelIndex < _bossDrops.length ? _bossDrops[levelIndex] : null;
    }
    final drops = _gameDrops[gameId];
    if (drops == null) return null;
    return switch (levelIndex) {
      9 => drops[0],
      19 => drops[1],
      _ => null,
    };
  }

  static Iterable<String> get allDrops => [..._bossDrops, for (final d in _gameDrops.values) ...d];
}
