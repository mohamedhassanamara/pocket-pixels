import 'dart:math' as math;

enum Element { none, fire, leaf, water, spark }

/// What a hero can learn.
class Skill {
  const Skill(
    this.name,
    this.level,
    this.cost, {
    required this.text,
    this.element = Element.none,
    this.power = 0,
    this.heal = 0,
    this.all = false,
    this.effect = Effect.none,
  });

  final String name;
  final int level;
  final int cost;
  final Element element;
  final double power;

  /// Part of the full HP that comes back.
  final double heal;
  final bool all;
  final Effect effect;
  final String text;

  bool get onFriends => heal > 0 || effect == Effect.wall || effect == Effect.power;
}

enum Effect { none, wall, power, weaken }

/// One of the three classes.
class HeroClass {
  const HeroClass(
    this.name,
    this.job, {
    required this.hp,
    required this.mp,
    required this.atk,
    required this.mag,
    required this.def,
    required this.spd,
    required this.weapon,
    required this.armour,
    required this.skills,
  });

  final String name;
  final String job;

  /// Value at level 0 and growth per level.
  final (double, double) hp;
  final (double, double) mp;
  final (double, double) atk;
  final (double, double) mag;
  final (double, double) def;
  final int spd;
  final String weapon;
  final String armour;
  final List<Skill> skills;
}

const List<HeroClass> kHeroes = [
  HeroClass(
    'Tam',
    'Tinker',
    hp: (34, 7),
    mp: (9, 1.6),
    atk: (9, 2),
    mag: (7, 1.6),
    def: (8, 1.6),
    spd: 7,
    weapon: 'Larkch',
    armour: 'Apron',
    skills: [
      Skill('Jolt', 1, 3, element: Element.spark, power: 1.7, text: 'Spark on one foe'),
      Skill('Bulwark', 4, 4, all: true, effect: Effect.wall, text: 'Half damage for all'),
      Skill('Chain Jolt', 9, 7, element: Element.spark, power: 1.25, all: true, text: 'Spark on every foe'),
      Skill('Overclock', 14, 8, all: true, effect: Effect.power, text: 'All hit much harder'),
    ],
  ),
  HeroClass(
    'Lark',
    'Kite rider',
    hp: (27, 5.6),
    mp: (10, 1.8),
    atk: (10, 2.2),
    mag: (9, 2),
    def: (5, 1.2),
    spd: 12,
    weapon: 'Kite',
    armour: 'Scarf',
    skills: [
      Skill('Seed Shot', 1, 3, element: Element.leaf, power: 1.7, text: 'Leaf on one foe'),
      Skill('Lullaby', 4, 4, all: true, effect: Effect.weaken, text: 'Foes hit softer'),
      Skill('Leaf Storm', 9, 7, element: Element.leaf, power: 1.25, all: true, text: 'Leaf on every foe'),
      Skill('Rain Dive', 14, 9, element: Element.water, power: 2.6, text: 'Much water on one foe'),
    ],
  ),
  HeroClass(
    'Olli',
    'Baker',
    hp: (30, 6.2),
    mp: (14, 2.4),
    atk: (7, 1.6),
    mag: (11, 2.1),
    def: (6, 1.4),
    spd: 9,
    weapon: 'Ladle',
    armour: 'Hat',
    skills: [
      Skill('Warm Bun', 1, 3, heal: 0.55, text: 'Heals one friend'),
      Skill('Oven Blast', 2, 4, element: Element.fire, power: 1.8, text: 'Fire on one foe'),
      Skill('Soup Wave', 7, 7, element: Element.water, power: 1.25, all: true, text: 'Water on every foe'),
      Skill('Feast', 11, 9, heal: 0.5, all: true, text: 'Heals everybody'),
    ],
  ),
];

/// Things in the bag.
enum Item {
  bun('Jam Bun', 8, 'Heals 60%'),
  tea('Mint Tea', 12, 'Half of the MP'),
  bell('Small Bell', 20, 'Wakes a friend');

  Item(this.title, this.price, this.text);

  final String title;
  final int price;
  final String text;
}

const int kMaxLevel = 40;
const int kMaxItem = 9;
const int kMaxGear = 7;

int xpFor(int level) => 20 + 12 * level;
int weaponPrice(int tier) => 30 * tier;
int armourPrice(int tier) => 25 * tier;

/// The level a foe has in a stage, 0 to 29.
int foeLevel(int stage) => 1 + (stage * 0.7).round();

/// Nobody enters a stage with less than this, so that every open stage can be
/// played, whatever was skipped.
int floorLevel(int stage) => math.max(1, 1 + (stage * 0.6).floor());

class HeroState {
  HeroState(this.kind, {this.level = 1, this.xp = 0, this.weapon = 0, this.armour = 0}) {
    rest();
  }

  final HeroClass kind;
  int level;
  int xp;
  int weapon;
  int armour;
  int hp = 0;
  int mp = 0;

  int _at((double, double) v) => (v.$1 + v.$2 * level).round();
  int get maxHp => _at(kind.hp);
  int get maxMp => _at(kind.mp);
  int get atk => _at(kind.atk) + weapon * 3;
  int get mag => _at(kind.mag) + weapon * 3;
  int get def => _at(kind.def) + armour * 3;
  int get spd => kind.spd;
  bool get awake => hp > 0;
  Iterable<Skill> get skills => kind.skills.where((s) => s.level <= level);

  void rest() {
    hp = maxHp;
    mp = maxMp;
  }

  /// Returns whether a level was gained.
  bool learn(int amount) {
    if (level >= kMaxLevel) return false;
    xp += amount;
    var up = false;
    while (level < kMaxLevel && xp >= xpFor(level)) {
      xp -= xpFor(level);
      level++;
      up = true;
    }
    if (up) rest();
    return up;
  }
}

class Party {
  Party() : heroes = [for (final k in kHeroes) HeroState(k)], bag = {Item.bun: 3, Item.tea: 1, Item.bell: 1};

  factory Party.of(Map<String, dynamic> data) {
    final p = Party();
    final saved = data['party'];
    if (saved is! Map) return p;
    int read(Object? v, int low, int high) => v is num ? v.toInt().clamp(low, high) : low;
    p.coins = read(saved['coins'], 0, 99999);
    final bag = saved['bag'];
    if (bag is List) {
      for (final (i, v) in bag.take(Item.values.length).indexed) {
        p.bag[Item.values[i]] = read(v, 0, kMaxItem);
      }
    }
    final heroes = saved['heroes'];
    if (heroes is List) {
      for (final (i, h) in heroes.take(3).indexed) {
        if (h is! List || h.length < 4) continue;
        p.heroes[i]
          ..level = read(h[0], 1, kMaxLevel)
          ..xp = read(h[1], 0, 99999)
          ..weapon = read(h[2], 0, kMaxGear)
          ..armour = read(h[3], 0, kMaxGear)
          ..rest();
      }
    }
    return p;
  }

  final List<HeroState> heroes;
  final Map<Item, int> bag;
  int coins = 30;

  void save(Map<String, dynamic> data) => data['party'] = {
    'coins': coins,
    'bag': [for (final i in Item.values) bag[i]],
    'heroes': [
      for (final h in heroes) [h.level, h.xp, h.weapon, h.armour],
    ],
  };

  void rest() {
    for (final h in heroes) {
      h.rest();
    }
  }
}

/// How well a press was timed.
enum Timing { none, good, perfect }

/// How strongly an element works on somebody.
double elementFactor(Element e, {Element? weak, Element? strong}) {
  if (e == Element.none) return 1;
  if (e == weak) return 1.6;
  return e == strong ? 0.5 : 1;
}

/// The one formula for every hit. [roll] is 0 to 1.
int damage({
  required int power,
  required int defence,
  double skill = 1,
  double element = 1,
  Timing attack = Timing.none,
  Timing block = Timing.none,
  bool guards = false,
  bool wall = false,
  double boost = 1,
  double roll = 0.5,
}) {
  if (block == Timing.perfect) return 0;
  final base = power * skill * element * boost * 40 / (40 + defence);
  final timed = switch (attack) {
    Timing.none => 1.0,
    Timing.good => 1.25,
    Timing.perfect => 1.5,
  };
  final cut = (block == Timing.good ? 0.5 : 1) * (guards ? 0.5 : 1) * (wall ? 0.55 : 1);
  return math.max(1, (base * timed * cut * (0.92 + roll * 0.16)).round());
}
