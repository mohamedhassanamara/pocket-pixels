import 'package:pocket_pixels/adventure/hero/gear.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

class HeroSkin {
  const HeroSkin(this.id, this.name, this.hat, this.cape, {this.price = 0});

  final String id;
  final String name;

  /// Palette digits for the hat and cape.
  final String hat;
  final String cape;

  /// Gold price, or 0 when it is a story reward.
  final int price;
}

abstract final class HeroSkins {
  static const all = [
    HeroSkin('plain', 'Plain', '3', '2'),
    HeroSkin('cherry', 'Cherry', '5', 'd', price: 120),
    HeroSkin('midnight', 'Midnight', '2', 'b', price: 120),
    HeroSkin('lemon', 'Lemon', '7', '6', price: 120),
    HeroSkin('mossy', 'Mossy', '8', '9'),
    HeroSkin('tidal', 'Tidal', 'a', 'b'),
    HeroSkin('ember', 'Ember', '6', '5'),
    HeroSkin('frosty', 'Frosty', '4', 'a'),
    HeroSkin('stargazer', 'Stargazer', 'c', '7'),
    HeroSkin('royal', 'Royal', '7', 'c'),
  ];

  static HeroSkin byId(String id) => all.firstWhere((s) => s.id == id, orElse: () => all.first);
}

/// The 16x16 hero frames for one combination of class, skin and gear.
/// Instances are cached so [SpriteAtlas] (which caches by identity) can too.
class HeroLook {
  HeroLook._(this.idle, this.walk) : idleLeft = mirrorSprite(idle), walkLeft = mirrorSprite(walk);

  /// Facing right.
  final Sprite idle;
  final Sprite walk;
  final Sprite idleLeft;
  final Sprite walkLeft;

  List<Sprite> get all => [idle, walk, idleLeft, walkLeft];

  static final Map<String, HeroLook> _cache = {};

  static HeroLook of(HeroState h) => build(
    h.cls,
    skin: HeroSkins.byId(h.skin),
    weapon: Gear.byId(h.equipped[GearSlot.weapon] ?? ''),
    armor: Gear.byId(h.equipped[GearSlot.armor] ?? ''),
  );

  // Returns cached instances, so this cannot be a plain constructor.
  // ignore: prefer_constructors_over_static_methods
  static HeroLook build(HeroClass cls, {HeroSkin? skin, GearItem? weapon, GearItem? armor}) {
    final s = skin ?? HeroSkins.all.first;
    final colors = [s.hat, s.cape, armor?.tint ?? 'b', armor?.shade ?? '2', weapon?.tint ?? 'f'];
    return _cache.putIfAbsent('${cls.name}/${colors.join()}', () {
      Sprite paint(Sprite grid) => [
        for (final row in grid)
          row
              .replaceAll('h', colors[0])
              .replaceAll('k', colors[1])
              .replaceAll('m', colors[2])
              .replaceAll('s', colors[3])
              .replaceAll('w', colors[4])
              .replaceAll('v', 'f'),
      ];
      final body = _bodies[cls]!;
      return HeroLook._(paint([...body, ..._stand]), paint([...body, ..._stride]));
    });
  }

  static const _stand = ['.....ss.ss......', '.....ss.ss......', '.....22.22......'];
  static const _stride = ['....ss...ss.....', '....ss....ss....', '....22....22....'];

  // Placeholders: h hat, k cape, m armour, s shade, w weapon, v handle.
  static const Map<HeroClass, Sprite> _bodies = {
    HeroClass.knight: [
      '................',
      '.....hhhhh......',
      '....hhhhhhh.....',
      '....hheeeee..w..',
      '....hhe1ee1..w..',
      '....hheeeee..w..',
      '.....hhhhh...w..',
      '...kkmmmmm...w..',
      '...kmmmmmmm..w..',
      '...kmsmmmsmewww.',
      '...kmsmmms.e.v..',
      '...k.smmms...v..',
      '......sss.......',
    ],
    HeroClass.ranger: [
      '................',
      '......hhhh......',
      '.....hhhhhh.....',
      '....hhheeee.....',
      '....hhe1ee1.....',
      '....hheeeee..w..',
      '....hhhhhh...4w.',
      '...kkmmmmm...4.w',
      '...kmmmmmmm..4.w',
      '...kmsmmmsmeev.w',
      '...kmsmmms...4.w',
      '...k.smmms...4w.',
      '......sss....w..',
    ],
    HeroClass.mage: [
      '.......hh.......',
      '......hhhh...w..',
      '.....hhhhhh.www.',
      '...hhhhhhhhh.w..',
      '.....e1ee1...v..',
      '.....eeeee...v..',
      '......eee....v..',
      '...kkmmmmm...v..',
      '...kmmmmmmm..v..',
      '...kmsmmmsmeev..',
      '...kmsmmms...v..',
      '...k.smmms...v..',
      '....ssssss...v..',
    ],
  };
}

Sprite mirrorSprite(Sprite s) => [for (final row in s) String.fromCharCodes(row.codeUnits.reversed)];
