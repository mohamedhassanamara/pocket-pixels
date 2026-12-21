import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/boss_duel/boss_art.dart';
import 'package:pocket_pixels/games/boss_duel/boss_sprites_a.dart';
import 'package:pocket_pixels/games/boss_duel/boss_sprites_b.dart';
import 'package:pocket_pixels/games/boss_duel/boss_sprites_c.dart';

/// Everything that makes one boss different from another. Pure data.
///
/// [patterns] has one list per phase (above 66% HP, above 33%, below). Each
/// pattern is a string of attacks followed by an opening:
/// `L` hits left and middle, `R` hits right and middle, `S` rolls along the
/// floor, `D` drops on the middle, `P` hits both sides.
class BossData {
  BossData(
    this.id,
    this.name,
    this.title,
    BossArt art, {
    required this.patterns,
    required this.hp,
    required this.tell,
    this.gap = 0.4,
    this.opening = 1.5,
    this.wall = P.ink,
    this.floor = P.slate,
  }) : sprite = art.idle,
       tellSprite = art.tell,
       prop = art.prop;

  final String id;
  final String name;

  /// One funny line shown while the boss walks in.
  final String title;
  final Sprite sprite;
  final Sprite tellSprite;
  final Sprite prop;

  final List<List<String>> patterns;

  /// Base hit points; tiers multiply them.
  final int hp;

  /// Seconds of warning before a hit at tier 0, phase 1.
  final double tell;

  /// Seconds between attacks of one pattern.
  final double gap;

  /// Seconds the boss is dizzy after a pattern at tier 0.
  final double opening;

  /// Palette colours of the arena.
  final int wall;
  final int floor;

  static const chapterStart = 10;

  static final List<BossData> all = [
    BossData(
      'crumb',
      'Captain Crumb',
      'Crusty outside. Also crusty inside.',
      BossSpritesA.crumb,
      hp: 90,
      tell: 0.9,
      opening: 1.7,
      floor: P.brown,
      patterns: const [
        ['L', 'R', 'LR'],
        ['LR', 'RL', 'S'],
        ['LRL', 'RS', 'RLR'],
      ],
    ),
    BossData(
      'puddle',
      'Puddle Prince',
      'Rules a very small kingdom.',
      BossSpritesA.puddle,
      hp: 96,
      tell: 0.88,
      opening: 1.65,
      floor: P.forest,
      patterns: const [
        ['S', 'SL', 'SR'],
        ['SS', 'LS', 'RS'],
        ['SLS', 'SRS', 'SS'],
      ],
    ),
    BossData(
      'napula',
      'Count Napula',
      'Will fight you after five more minutes.',
      BossSpritesA.napula,
      hp: 102,
      tell: 0.9,
      gap: 0.5,
      patterns: const [
        ['D', 'DL', 'DR'],
        ['DD', 'DS', 'LD'],
        ['DSD', 'RDL', 'LDR'],
      ],
    ),
    BossData(
      'carl',
      'Cactus Carl',
      'Offers free hugs. No takers so far.',
      BossSpritesA.carl,
      hp: 110,
      tell: 0.86,
      floor: P.sand,
      patterns: const [
        ['P', 'PL', 'PR'],
        ['PD', 'LP', 'RP'],
        ['PDP', 'LRP', 'PSP'],
      ],
    ),
    BossData(
      'hoot',
      'Professor Hoot',
      'Marks your homework in red. All of it.',
      BossSpritesA.hoot,
      hp: 114,
      tell: 0.84,
      floor: P.brown,
      patterns: const [
        ['LR', 'DS', 'RL'],
        ['LRL', 'DPD', 'RLR'],
        ['LRLR', 'DPDP', 'SDS'],
      ],
    ),
    BossData(
      'tina',
      'Teapot Tina',
      'Boils over at the slightest thing.',
      BossSpritesB.tina,
      hp: 118,
      tell: 0.82,
      gap: 0.36,
      floor: P.teal,
      patterns: const [
        ['SD', 'LS', 'RS'],
        ['SDS', 'LRS', 'PS'],
        ['SDSD', 'RLRS', 'PSP'],
      ],
    ),
    BossData(
      'gourdon',
      'Big Gourdon',
      'Early for the party. Since May.',
      BossSpritesB.gourdon,
      hp: 126,
      tell: 0.82,
      floor: P.forest,
      patterns: const [
        ['DD', 'LP', 'RP'],
        ['DLD', 'DRD', 'PLP'],
        ['DLDR', 'PRPL', 'DSD'],
      ],
    ),
    BossData(
      'mop',
      'Mop-O-Matic',
      'You are a stain. Nothing personal.',
      BossSpritesB.mop,
      hp: 128,
      tell: 0.78,
      gap: 0.34,
      floor: P.blue,
      patterns: const [
        ['SS', 'LRL', 'RLR'],
        ['SSL', 'SSR', 'LRS'],
        ['LRLRS', 'SPS', 'RLRLS'],
      ],
    ),
    BossData(
      'shroom',
      'Madame Shroom',
      'A fun guy? She has heard that one.',
      BossSpritesB.shroom,
      hp: 132,
      tell: 0.78,
      floor: P.forest,
      patterns: const [
        ['PD', 'DP', 'LD'],
        ['PDS', 'DPL', 'RDP'],
        ['PDPD', 'LDRS', 'RSLP'],
      ],
    ),
    BossData(
      'snail',
      'Turbo Snail',
      'Fastest in the world. For a snail.',
      BossSpritesB.snail,
      hp: 138,
      tell: 0.75,
      gap: 0.32,
      floor: P.sand,
      patterns: const [
        ['LRS', 'RLS', 'SDS'],
        ['LRLS', 'PSD', 'RSLS'],
        ['LSRSL', 'DPSLR', 'RSDPS'],
      ],
    ),
    // Chapter bosses.
    BossData(
      'mosswhisker',
      'Old Mosswhisker',
      'You woke him up. He keeps a list.',
      BossSpritesC.mosswhisker,
      hp: 105,
      tell: 0.88,
      opening: 1.65,
      floor: P.forest,
      patterns: const [
        ['L', 'R', 'D'],
        ['LD', 'RD', 'LR'],
        ['DLR', 'DRL', 'LRD'],
      ],
    ),
    BossData(
      'barnacle',
      'Baron Barnacle',
      'Dressed for dinner. Walks sideways.',
      BossSpritesC.barnacle,
      hp: 114,
      tell: 0.86,
      floor: P.sand,
      patterns: const [
        ['LR', 'P', 'RL'],
        ['LRP', 'PS', 'RLP'],
        ['LRLP', 'PSP', 'RLRP'],
      ],
    ),
    BossData(
      'magmoo',
      'Magmoo',
      'Gives hot chocolate. Very hot.',
      BossSpritesC.magmoo,
      hp: 122,
      tell: 0.83,
      wall: P.navy,
      floor: P.red,
      patterns: const [
        ['DS', 'SD', 'DL'],
        ['DSD', 'SRS', 'DRS'],
        ['DSDL', 'SDSR', 'LDRD'],
      ],
    ),
    BossData(
      'wyrm',
      'Frost Wyrm',
      'A very cold, very long noodle.',
      BossSpritesC.wyrm,
      hp: 130,
      tell: 0.8,
      floor: P.white,
      patterns: const [
        ['SL', 'SR', 'PS'],
        ['SPS', 'LSR', 'RSL'],
        ['SPSD', 'LSRS', 'RSLP'],
      ],
    ),
    BossData(
      'gale',
      'Duchess Gale',
      'One does not simply sneeze near her.',
      BossSpritesC.gale,
      hp: 134,
      tell: 0.78,
      gap: 0.36,
      wall: P.blue,
      floor: P.grey,
      patterns: const [
        ['LRL', 'RLR', 'PD'],
        ['LRPS', 'RLPS', 'DPD'],
        ['LRLRP', 'SPDS', 'RLRLP'],
      ],
    ),
    BossData(
      'umbra',
      'King Umbra',
      'Lord of the dark. Owns a night light.',
      BossSpritesC.umbra,
      hp: 144,
      tell: 0.76,
      gap: 0.34,
      floor: P.lilac,
      patterns: const [
        ['LRD', 'PSL', 'RLS'],
        ['PDPS', 'LRSD', 'RSLP'],
        ['LRSPD', 'DPDSL', 'SRLPS'],
      ],
    ),
  ];

  static List<Sprite> get sprites => [
    for (final b in all) ...[b.sprite, b.tellSprite, b.prop],
  ];
}
