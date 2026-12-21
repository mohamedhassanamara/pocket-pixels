import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';

enum UnitKind {
  hero('Hero'),

  /// Turtle with a soup pot for a helmet. Sturdy, slow.
  moss('Moss'),

  /// Owl with a slingshot. Flies over rocks and mud.
  zuzu('Zuzu'),

  /// A sock that never found its pair. Fast and cross about it.
  sock('Odd Sock'),

  /// Pine cone that throws smaller pine cones.
  conker('Conehead'),

  /// Sleepy pillow. Soft, and still somehow hits hard.
  pillow('Pillowpuff'),

  /// The boss of the breakfast table.
  kettle('Big Kettle');

  UnitKind(this.label);

  final String label;

  bool get foe => index >= sock.index;
}

/// Fighting numbers of one unit.
class UnitStats {
  const UnitStats({
    required this.hp,
    required this.atk,
    required this.block,
    required this.move,
    required this.range,
    this.flies = false,
  });

  /// Points above the starter range count half, so gear helps without
  /// deciding the battle alone.
  factory UnitStats.forHero(HeroStats s, HeroClass cls) => UnitStats(
    hp: _soft(s.hp, 14),
    atk: _soft(s.atk, 6),
    block: _soft(s.def, 4) ~/ 2,
    move: s.spd >= 5 ? 4 : 3,
    range: switch (cls) {
      HeroClass.knight => 1,
      HeroClass.ranger => 3,
      HeroClass.mage => 2,
    },
  );

  factory UnitStats.fromHero(HeroContext hero) => UnitStats.forHero(hero.stats, hero.cls);

  /// Companions and foes grow with the level's difficulty [d], never with the
  /// hero, so a new hero is always in good company.
  factory UnitStats.of(UnitKind kind, double d) {
    int g(int base, double extra) => base + (d * extra).round();
    return switch (kind) {
      UnitKind.moss => UnitStats(hp: g(13, 7), atk: g(4, 2), block: 2, move: 3, range: 1),
      UnitKind.zuzu => UnitStats(hp: g(8, 5), atk: g(3, 3), block: g(0, 1), move: 3, range: 3, flies: true),
      UnitKind.sock => UnitStats(hp: g(6, 4), atk: g(3, 2), block: 0, move: 3, range: 1),
      UnitKind.conker => UnitStats(hp: g(5, 3), atk: g(2, 2), block: 0, move: 2, range: 3),
      UnitKind.pillow => UnitStats(hp: g(9, 5), atk: g(4, 2), block: 1, move: 2, range: 1),
      UnitKind.kettle => UnitStats(hp: g(12, 8), atk: g(4, 3), block: 1, move: 2, range: 2),
      UnitKind.hero => throw ArgumentError('hero stats come from the hero'),
    };
  }

  final int hp;
  final int atk;
  final int block;
  final int move;
  final int range;
  final bool flies;

  static int _soft(int v, int knee) => v <= knee ? v : knee + (v - knee + 1) ~/ 2;
}

class Unit {
  Unit(this.id, this.kind, this.stats, this.cell) : hp = stats.hp;

  final int id;
  final UnitKind kind;
  final UnitStats stats;
  int cell;
  int hp;
  bool moved = false;
  bool acted = false;

  bool get foe => kind.foe;
  bool get up => hp > 0;
}
