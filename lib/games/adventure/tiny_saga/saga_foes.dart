import 'package:pocket_pixels/games/adventure/tiny_saga/saga_rules.dart';

/// What makes a move of the Master Quest special.
enum Trick {
  none,

  /// The ring stops on its way, then closes.
  feint,

  /// Who is hit loses MP as well.
  sap,

  /// Every ring of the row closes sooner than the one before.
  hurry,

  /// For a while only its weakness hurts it in full.
  shell,

  /// It fears something else from now on.
  tide,

  /// The ring cannot be seen at the end, but it can be counted.
  hush,
}

/// Something a foe does on its turn.
class Move {
  const Move(
    this.name, {
    this.power = 1,
    this.element = Element.none,
    this.all = false,
    this.times = 1,
    this.heal = 0,
    this.gather = false,
    this.slow = false,
    this.trick = Trick.none,
  });

  final String name;
  final double power;
  final Element element;
  final bool all;

  /// Strikes in a row, each with its own ring.
  final int times;
  final double heal;

  /// Only gathers strength: the next move hits hard.
  final bool gather;

  /// The ring closes at another pace.
  final bool slow;
  final Trick trick;

  /// Whether there is a ring to meet.
  bool get strikes => !gather && heal == 0 && trick != Trick.shell && trick != Trick.tide;
}

class FoeKind {
  const FoeKind(
    this.name, {
    required this.weak,
    required this.moves,
    this.strong,
    this.hp = 1,
    this.atk = 1,
    this.def = 1,
    this.spd = 8,
  });

  final String name;
  final Element weak;
  final Element? strong;
  final double hp;
  final double atk;
  final double def;
  final int spd;
  final List<Move> moves;
}

/// Three foes for each world.
const List<List<FoeKind>> kFoes = [
  [
    FoeKind('Crumbler', weak: Element.water, moves: [Move('Nibble'), Move('Crumbs', power: 0.6, all: true)]),
    FoeKind(
      'Thistlet',
      weak: Element.fire,
      strong: Element.leaf,
      hp: 0.8,
      spd: 10,
      moves: [
        Move('Prick', element: Element.leaf),
        Move('Two Pricks', power: 0.6, times: 2),
      ],
    ),
    FoeKind(
      'Bumblebrum',
      weak: Element.spark,
      hp: 0.7,
      atk: 1.1,
      spd: 13,
      moves: [Move('Bump'), Move('Buzz', slow: true, power: 1.2)],
    ),
  ],
  [
    FoeKind(
      'Mudpup',
      weak: Element.leaf,
      strong: Element.water,
      hp: 1.2,
      spd: 5,
      moves: [
        Move('Splat', element: Element.water),
        Move('Mud Wave', element: Element.water, power: 0.6, all: true),
      ],
    ),
    FoeKind(
      'Reedling',
      weak: Element.fire,
      strong: Element.leaf,
      moves: [
        Move('Whip', element: Element.leaf, times: 2, power: 0.6),
        Move('Drink', heal: 0.25),
      ],
    ),
    FoeKind(
      'Croaker',
      weak: Element.spark,
      strong: Element.water,
      atk: 1.1,
      moves: [Move('Hop On', slow: true, power: 1.2), Move('Croak', power: 0.6, all: true)],
    ),
  ],
  [
    FoeKind(
      'Cinderling',
      weak: Element.water,
      strong: Element.fire,
      hp: 0.8,
      atk: 1.15,
      spd: 11,
      moves: [
        Move('Singe', element: Element.fire),
        Move('Spit', element: Element.fire, power: 0.55, times: 3),
      ],
    ),
    FoeKind(
      'Slagshell',
      weak: Element.water,
      strong: Element.spark,
      hp: 1.3,
      def: 1.6,
      spd: 4,
      moves: [Move('Roll Over', slow: true, power: 1.25), Move('Pull In', gather: true)],
    ),
    FoeKind(
      'Sootwing',
      weak: Element.spark,
      strong: Element.fire,
      hp: 0.8,
      spd: 14,
      moves: [Move('Swoop'), Move('Soot Cloud', power: 0.6, all: true)],
    ),
  ],
  [
    FoeKind(
      'Fizzbit',
      weak: Element.leaf,
      strong: Element.spark,
      hp: 0.7,
      atk: 1.2,
      spd: 15,
      moves: [
        Move('Zap', element: Element.spark),
        Move('Zip Zap', element: Element.spark, power: 0.6, times: 2),
      ],
    ),
    FoeKind(
      'Moor Ram',
      weak: Element.fire,
      hp: 1.3,
      spd: 6,
      moves: [Move('Paw the Ground', gather: true), Move('Butt', slow: true, power: 1.2)],
    ),
    FoeKind(
      'Tin Tot',
      weak: Element.water,
      strong: Element.leaf,
      def: 1.5,
      moves: [Move('Clank'), Move('Tighten', heal: 0.25), Move('Rattle', power: 0.6, all: true)],
    ),
  ],
  [
    FoeKind(
      'Glass Crab',
      weak: Element.spark,
      strong: Element.water,
      def: 1.6,
      spd: 6,
      moves: [Move('Pinch', times: 2, power: 0.65), Move('Glint', gather: true)],
    ),
    FoeKind(
      'Brinelet',
      weak: Element.leaf,
      strong: Element.water,
      hp: 0.9,
      spd: 10,
      moves: [
        Move('Splash', element: Element.water),
        Move('High Tide', element: Element.water, power: 0.65, all: true),
      ],
    ),
    FoeKind(
      'Lantern Eel',
      weak: Element.fire,
      strong: Element.spark,
      atk: 1.15,
      spd: 12,
      moves: [
        Move('Flicker', element: Element.spark, times: 3, power: 0.5),
        Move('Slow Glow', element: Element.spark, slow: true, power: 1.25),
      ],
    ),
  ],
  [
    FoeKind(
      'Mumble',
      weak: Element.spark,
      hp: 1.1,
      moves: [Move('Hum', slow: true, power: 1.2), Move('Swallow Sound', heal: 0.25)],
    ),
    FoeKind(
      'Shushling',
      weak: Element.fire,
      strong: Element.water,
      hp: 0.8,
      atk: 1.2,
      spd: 14,
      moves: [Move('Shh'), Move('Shh Shh Shh', power: 0.5, times: 3)],
    ),
    FoeKind(
      'Blank',
      weak: Element.leaf,
      strong: Element.spark,
      def: 1.5,
      spd: 6,
      moves: [Move('Stare', gather: true), Move('White Out', power: 0.65, all: true), Move('Push')],
    ),
  ],
];

/// A boss: two phases with an own weakness and own moves, used in turn.
class SagaBoss {
  const SagaBoss(this.name, this.first, this.second, {required this.shout, this.hp = 1});

  final String name;
  final FoeKind first;
  final FoeKind second;

  /// Said when the second phase begins.
  final String shout;
  final double hp;
}

const List<SagaBoss> kSagaBosses = [
  SagaBoss(
    'Sir Thistle',
    FoeKind(
      'Sir Thistle',
      weak: Element.fire,
      strong: Element.leaf,
      moves: [
        Move('Lance'),
        Move('Burrs', element: Element.leaf, power: 0.6, all: true),
        Move('Slow Bow', slow: true, power: 1.25),
      ],
    ),
    FoeKind(
      'Sir Thistle',
      weak: Element.spark,
      strong: Element.leaf,
      moves: [
        Move('Three Stabs', power: 0.55, times: 3),
        Move('Deep Breath', gather: true),
        Move('Burrs', element: Element.leaf, power: 0.7, all: true),
        Move('Slow Bow', slow: true, power: 1.3),
      ],
    ),
    shout: 'In full bloom!',
  ),
  SagaBoss(
    'Mother Newt',
    FoeKind(
      'Mother Newt',
      weak: Element.leaf,
      strong: Element.water,
      moves: [
        Move('Tongue', times: 2, power: 0.65),
        Move('Bog Wave', element: Element.water, power: 0.65, all: true),
        Move('Mud Bath', heal: 0.06),
      ],
    ),
    FoeKind(
      'Mother Newt',
      weak: Element.spark,
      strong: Element.water,
      moves: [
        Move('Long Tongue', slow: true, power: 1.35),
        Move('Bog Wave', element: Element.water, power: 0.75, all: true),
        Move('Swell Up', gather: true),
        Move('Tongue', times: 3, power: 0.55),
      ],
    ),
    shout: 'Children, cover your ears!',
    hp: 1.05,
  ),
  SagaBoss(
    'Cinderjaw',
    FoeKind(
      'Cinderjaw',
      weak: Element.water,
      strong: Element.fire,
      moves: [
        Move('Bite', power: 1.1),
        Move('Hot Breath', element: Element.fire, power: 0.65, all: true),
        Move('Stoke', gather: true),
      ],
    ),
    FoeKind(
      'Cinderjaw',
      weak: Element.leaf,
      strong: Element.fire,
      moves: [
        Move('Chomp Chomp', times: 2, power: 0.75),
        Move('Lava Spit', element: Element.fire, times: 3, power: 0.55),
        Move('Hot Breath', element: Element.fire, power: 0.75, all: true),
        Move('Slow Stomp', slow: true, power: 1.4),
      ],
    ),
    shout: 'The crust cracks open!',
    hp: 1.05,
  ),
  SagaBoss(
    'Old Dynamo',
    FoeKind(
      'Old Dynamo',
      weak: Element.water,
      strong: Element.spark,
      def: 1.2,
      moves: [
        Move('Piston', slow: true, power: 1.25),
        Move('Short Circuit', element: Element.spark, power: 0.65, all: true),
        Move('Wind Up', gather: true),
      ],
    ),
    FoeKind(
      'Old Dynamo',
      weak: Element.leaf,
      strong: Element.spark,
      moves: [
        Move('Rapid Piston', times: 4, power: 0.45),
        Move('Short Circuit', element: Element.spark, power: 0.75, all: true),
        Move('Oil Up', heal: 0.05),
        Move('Piston', slow: true, power: 1.4),
      ],
    ),
    shout: 'Safety valve: OFF!',
    hp: 1.05,
  ),
  SagaBoss(
    'Queen Brine',
    FoeKind(
      'Queen Brine',
      weak: Element.spark,
      strong: Element.water,
      moves: [
        Move('Pearl Throw', times: 2, power: 0.7),
        Move('Salt Rain', element: Element.water, power: 0.7, all: true),
        Move('Curtsey', slow: true, power: 1.3),
      ],
    ),
    FoeKind(
      'Queen Brine',
      weak: Element.fire,
      strong: Element.water,
      moves: [
        Move('Undertow', gather: true),
        Move('Salt Rain', element: Element.water, power: 0.8, all: true),
        Move('Pearl Throw', times: 4, power: 0.45),
        Move('Royal Bath', heal: 0.05),
        Move('Curtsey', slow: true, power: 1.4),
      ],
    ),
    shout: 'The tide is MINE!',
    hp: 1.1,
  ),
  SagaBoss(
    'The Hush',
    FoeKind(
      'The Hush',
      weak: Element.fire,
      moves: [
        Move('Finger to Lips', slow: true, power: 1.3),
        Move('Silence', power: 0.7, all: true),
        Move('Cut Short', times: 3, power: 0.5),
        Move('Listen', gather: true),
      ],
    ),
    FoeKind(
      'The Hush',
      weak: Element.spark,
      strong: Element.water,
      moves: [
        Move('Not a Word', power: 0.85, all: true),
        Move('Stolen Song', times: 4, power: 0.45),
        Move('Hold Breath', gather: true),
        Move('Finger to Lips', slow: true, power: 1.45),
        Move('Swallow Song', heal: 0.05),
      ],
    ),
    shout: 'QUIET. ALL OF YOU.',
    hp: 1.15,
  ),
];

/// Waits at the bottom of the well, after the ending.
const SagaBoss kFirstEcho = SagaBoss(
  'The First Echo',
  FoeKind(
    'The First Echo',
    weak: Element.leaf,
    moves: [
      Move('Hello', slow: true, power: 1.3),
      Move('ello ello', times: 2, power: 0.75),
      Move('Roll of Thunder', element: Element.spark, power: 0.75, all: true),
      Move('Inhale', gather: true),
    ],
  ),
  FoeKind(
    'The First Echo',
    weak: Element.water,
    strong: Element.fire,
    moves: [
      Move('lo lo lo lo', times: 4, power: 0.5),
      Move('Roll of Thunder', element: Element.spark, power: 0.85, all: true),
      Move('Wildfire Word', element: Element.fire, power: 0.85, all: true),
      Move('Inhale', gather: true),
      Move('Hello', slow: true, power: 1.5),
    ],
  ),
  shout: 'HELLO Hello hello...',
  hp: 1.7,
);
