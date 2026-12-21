import 'package:pocket_pixels/adventure/hero/gear.dart';

/// The numbers Adventure games read. Always at least 1 each.
class HeroStats {
  const HeroStats({this.hp = 0, this.atk = 0, this.def = 0, this.spd = 0});

  final int hp;
  final int atk;
  final int def;
  final int spd;

  HeroStats operator +(HeroStats o) => HeroStats(hp: hp + o.hp, atk: atk + o.atk, def: def + o.def, spd: spd + o.spd);

  @override
  String toString() => 'HP $hp ATK $atk DEF $def SPD $spd';
}

enum HeroClass {
  knight('Knight', 'Sturdy and stubborn.', HeroStats(hp: 12, atk: 4, def: 3, spd: 3)),
  ranger('Ranger', 'Quick on their feet.', HeroStats(hp: 10, atk: 4, def: 2, spd: 5)),
  mage('Mage', 'Hits hard, reads a lot.', HeroStats(hp: 9, atk: 5, def: 2, spd: 4));

  HeroClass(this.label, this.blurb, this.base);

  final String label;
  final String blurb;
  final HeroStats base;
}

/// The saved hero: one per profile, shared by every Adventure game.
class HeroState {
  HeroState({
    this.cls = HeroClass.knight,
    this.chosen = false,
    this.name = 'Pip',
    this.xp = 0,
    this.gold = 0,
    this.potions = 1,
    Map<String, int>? gear,
    Map<GearSlot, String>? equipped,
    this.skin = 'plain',
    Set<String>? skins,
  }) : gear = gear ?? {for (final id in Gear.starterIds) id: 0},
       equipped = equipped ?? {for (final id in Gear.starterIds) Gear.byId(id)!.slot: id},
       skins = skins ?? {'plain'};

  factory HeroState.fromJson(Map<String, dynamic> j) {
    final gear = (j['gear'] as Map<String, dynamic>?)?.map((k, v) => MapEntry(k, (v as num).toInt()));
    final eq = j['equipped'] as Map<String, dynamic>?;
    return HeroState(
      cls: HeroClass.values.asNameMap()[j['cls']] ?? HeroClass.knight,
      chosen: j['chosen'] as bool? ?? false,
      name: j['name'] as String? ?? 'Pip',
      xp: (j['xp'] as num?)?.toInt() ?? 0,
      gold: (j['gold'] as num?)?.toInt() ?? 0,
      potions: (j['potions'] as num?)?.toInt() ?? 1,
      gear: gear,
      equipped: eq == null
          ? null
          : {
              for (final slot in GearSlot.values)
                if (eq[slot.name] is String) slot: eq[slot.name] as String,
            },
      skin: j['skin'] as String? ?? 'plain',
      skins: j['skins'] == null ? null : {for (final s in j['skins'] as List<dynamic>) s as String},
    );
  }

  static const maxNameLength = 8;
  static const maxPotions = 5;

  HeroClass cls;
  bool chosen;
  String name;
  int xp;
  int gold;
  int potions;

  /// Owned gear id -> upgrade level (0..[Gear.maxUpgrade]).
  final Map<String, int> gear;
  final Map<GearSlot, String> equipped;
  String skin;
  final Set<String> skins;

  int get level => HeroMath.levelForXp(xp);
  HeroStats get stats => HeroMath.statsFor(this);

  Map<String, dynamic> toJson() => {
    'cls': cls.name,
    'chosen': chosen,
    'name': name,
    'xp': xp,
    'gold': gold,
    'potions': potions,
    'gear': gear,
    'equipped': equipped.map((k, v) => MapEntry(k.name, v)),
    'skin': skin,
    'skins': skins.toList()..sort(),
  };
}

/// Hero level curve, stats and reward numbers.
abstract final class HeroMath {
  static const maxLevel = 20;

  static const xpFirstClear = 20;
  static const xpPerNewStar = 5;
  static const xpReplay = 5;
  static const goldFirstClear = 15;
  static const goldPerNewStar = 5;
  static const goldReplay = 4;
  static const potionPrice = 15;

  /// Total hero XP needed to reach [level] (level 1 needs 0).
  static int xpForLevel(int level) => 15 * (level - 1) * level;

  static int levelForXp(int xp) {
    var level = 1;
    while (level < maxLevel && xpForLevel(level + 1) <= xp) {
      level++;
    }
    return level;
  }

  static double levelProgress(int xp) {
    final l = levelForXp(xp);
    if (l >= maxLevel) return 1;
    final lo = xpForLevel(l);
    return (xp - lo) / (xpForLevel(l + 1) - lo);
  }

  static HeroStats growth(int level) =>
      HeroStats(hp: level - 1, atk: (level - 1) ~/ 3, def: (level - 1) ~/ 4, spd: (level - 1) ~/ 5);

  static HeroStats statsFor(HeroState h) {
    var s = h.cls.base + growth(h.level);
    for (final id in h.equipped.values) {
      final g = Gear.byId(id);
      if (g != null) s = s + g.bonusAt(h.gear[id] ?? 0);
    }
    return s;
  }

  static int upgradePrice(int currentUpgrade) => 40 * (currentUpgrade + 1);
}
