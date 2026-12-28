import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_foes.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_map.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_rules.dart';

/// What every foe has learned for the Master Quest, on top of what it could.
const Map<String, Move> kMasterMoves = {
  'Crumbler': Move('Crumble Up', trick: Trick.shell),
  'Thistlet': Move('Wait for It', element: Element.leaf, power: 1.1, trick: Trick.feint),
  'Bumblebrum': Move('Buzz Buzz Buzz', power: 0.5, times: 3, trick: Trick.hurry),
  'Mudpup': Move('Mud Mask', trick: Trick.shell),
  'Reedling': Move('Sip', element: Element.leaf, power: 0.8, trick: Trick.sap),
  'Croaker': Move('Pretend Hop', power: 1.1, trick: Trick.feint),
  'Cinderling': Move('Crackle', element: Element.fire, power: 0.5, times: 3, trick: Trick.hurry),
  'Slagshell': Move('Double Lid', trick: Trick.shell),
  'Sootwing': Move('Fake Swoop', power: 1.1, trick: Trick.feint),
  'Fizzbit': Move('Drain Battery', element: Element.spark, power: 0.8, trick: Trick.sap),
  'Moor Ram': Move('Short Run-up', power: 0.55, times: 3, trick: Trick.hurry),
  'Tin Tot': Move('Bolt the Door', trick: Trick.shell),
  'Glass Crab': Move('Sideways', power: 1.1, trick: Trick.feint),
  'Brinelet': Move('Change of Tide', trick: Trick.tide),
  'Lantern Eel': Move('Borrow Light', element: Element.spark, power: 0.8, trick: Trick.sap),
  'Mumble': Move('Mmh', power: 1.1, trick: Trick.hush),
  'Shushling': Move('Shhhh', power: 1.1, trick: Trick.hush),
  'Blank': Move('Think Twice', trick: Trick.tide),
};

/// The new trick of every boss, used in both phases.
const List<Move> kMasterTricks = [
  Move('Lance, Almost', power: 1.2, trick: Trick.feint),
  Move('Sticky Kiss', power: 0.9, trick: Trick.sap),
  Move('Crust Avalanche', power: 0.55, times: 3, all: true, trick: Trick.hurry),
  Move('Riveted Shut', trick: Trick.shell),
  Move('Turn of the Tide', trick: Trick.tide),
  Move('Rest, Two, Three', power: 1.2, all: true, trick: Trick.hush),
];

/// The same foe, quicker, stronger and with one more move.
FoeKind masterKind(FoeKind k, Move extra, {bool first = false}) => FoeKind(
  k.name,
  weak: k.weak,
  strong: k.strong,
  hp: k.hp * 1.15,
  atk: k.atk * 1.4,
  def: k.def,
  spd: k.spd + 1,
  moves: [if (first) extra, ...k.moves, if (!first) extra],
);

final List<List<FoeKind>> kMasterFoes = [
  for (final world in kFoes) [for (final k in world) masterKind(k, kMasterMoves[k.name]!)],
];

final List<SagaBoss> kMasterBosses = [
  for (final (i, b) in kSagaBosses.indexed)
    SagaBoss(
      b.name,
      masterKind(b.first, kMasterTricks[i]),
      masterKind(b.second, kMasterTricks[i], first: true),
      shout: b.shout,
      hp: b.hp,
    ),
];

/// Nobody enters the Master Quest with less than this.
const int kMasterFloor = 20;

/// Foes of a Master stage are made for a party that has just seen the ending,
/// and keep up with one that has gone on since.
int masterLevel(int stage, List<HeroState> heroes) {
  final party = heroes.fold(0, (a, h) => a + h.level) ~/ heroes.length;
  return math.max(kMasterFloor + 1 + stage ~/ 5, math.min(party, 36));
}

/// Strikes of foes come sooner in the Master Quest.
int masterRing(int steps, {required bool boss}) => math.max(24, (steps * (boss ? 0.75 : 0.85)).round());

/// Finds room for more trouble on the map of a Master stage: one more group of
/// foes, and brambles. Only tiles with open ground on all sides are used, and
/// no two next to each other, so that there is always a way around.
({(int, int) band, Set<(int, int)> brambles}) masterSpots(SagaMap map, int stage) {
  final rng = SeededRng(stage * 53 + 19);
  final things = [
    map.start,
    ...map.foes,
    ...map.fires,
    ...map.folk,
    ...map.chests,
    ...map.secrets,
    ?map.guardian,
    ?map.boss,
    ?map.key,
    ?map.exit,
    ?map.inn,
    ?map.shop,
  ];
  int far((int, int) a, (int, int) b) => math.max((a.$1 - b.$1).abs(), (a.$2 - b.$2).abs());
  bool open(int x, int y) {
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (map.solid(x + dx, y + dy)) return false;
      }
    }
    return true;
  }

  final free = [
    for (var y = 1; y < map.high - 1; y++)
      for (var x = 1; x < map.wide - 1; x++)
        if (open(x, y) && things.every((t) => far(t, (x, y)) > 1)) (x, y),
  ];
  final wide = free.where((p) => things.every((t) => far(t, p) > 3)).toList();
  final band = (wide.isEmpty ? free : wide).removeAt(rng.nextInt(wide.isEmpty ? free.length : wide.length));
  final brambles = <(int, int)>{};
  for (var left = 6 + stage ~/ 5; left > 0 && free.isNotEmpty;) {
    final p = free.removeAt(rng.nextInt(free.length));
    if (far(p, band) < 3 || brambles.any((b) => far(b, p) < 3)) continue;
    brambles.add(p);
    left--;
  }
  return (band: band, brambles: brambles);
}

/// Seconds for gold: the bot of the tests with the party that a new player has
/// when the stage opens, plus a little. It meets every ring and does not shop.
const List<double> kSagaGold = [
  52, 78, 51, 63.5, 52, //
  49.5, 41.5, 56.5, 72.5, 79,
  42.5, 71, 62.5, 69.5, 98.5,
  55.5, 65, 55.5, 86, 102.5,
  73.5, 68.5, 57.5, 59, 87.5,
  97.5, 71.5, 68, 103.5, 82.5,
];

/// Options: `fight` is a single battle with the group of that number (-1 is
/// the guardian or the boss), `solo` the only friend who is awake; `level`,
/// `gear`, `buns`, `teas` and `bells` change the party. `from` 1 is the fire
/// before the way out, with the key.
const List<ChallengeRoom> kSagaRooms = [
  ChallengeRoom(
    name: 'Empty pockets',
    text: 'One battle, and nothing from the bag.',
    stage: 0,
    rule: StageRule(most: {'items': 0}),
    fast: 22,
    options: {'fight': 0},
  ),
  ChallengeRoom(
    name: 'Meet every ring',
    text: 'The guardian of the silent mill. Do not miss a single ring.',
    stage: 1,
    rule: StageRule(maxHits: 0),
    fast: 14,
    options: {'fight': -1},
  ),
  ChallengeRoom(
    name: 'Plain blows',
    text: 'No skills. Just a wrench, a kite and a ladle.',
    stage: 2,
    rule: StageRule(most: {'skills': 0}),
    fast: 20,
    options: {'fight': -1},
  ),
  ChallengeRoom(
    name: 'Tea with Sir Thistle',
    text: 'Beat Sir Thistle without the bag.',
    stage: 4,
    rule: StageRule(most: {'items': 0}),
    fast: 52,
    options: {'fight': -1},
  ),
  ChallengeRoom(
    name: 'Shortest way',
    text: 'From the fire to the gate in 40 seconds.',
    stage: 3,
    rule: StageRule(seconds: 40),
    fast: 32,
    from: 1,
  ),
  ChallengeRoom(
    name: 'Ducks in a row',
    text: 'A very young party, and four rings to dodge to the step.',
    stage: 5,
    rule: StageRule(least: {'perfects': 4}),
    fast: 30,
    options: {'fight': -1, 'level': 3, 'gear': 0},
  ),
  ChallengeRoom(
    name: 'On tiptoe',
    text: 'The whole stage with only two battles.',
    stage: 6,
    rule: StageRule(most: {'battles': 2}),
    fast: 46,
  ),
  ChallengeRoom(
    name: 'Olli cooks alone',
    text: 'The others are asleep, and there is no bell.',
    stage: 7,
    rule: StageRule(maxFalls: 0),
    fast: 22,
    options: {'fight': 0, 'solo': 2, 'bells': 0, 'level': 7},
  ),
  ChallengeRoom(
    name: 'Lullaby for a newt',
    text: 'Mother Newt, with four skills and no more.',
    stage: 9,
    rule: StageRule(most: {'skills': 4}),
    fast: 80,
    options: {'fight': -1},
  ),
  ChallengeRoom(
    name: 'Every last note',
    text: 'Find all three notes in one go, without falling.',
    stage: 10,
    rule: StageRule(maxFalls: 0, allSecrets: true),
    fast: 75,
  ),
  ChallengeRoom(
    name: 'Hot soup, quickly',
    text: 'Cinderjaw is hungry. 90 seconds.',
    stage: 14,
    rule: StageRule(seconds: 90),
    fast: 75,
    options: {'fight': -1},
  ),
  ChallengeRoom(
    name: 'The moor, mirrored',
    text: 'From the fire to the gate, the other way round.',
    stage: 16,
    rule: StageRule(most: {'items': 0}, maxFalls: 0),
    fast: 45,
    from: 1,
    mirrored: true,
  ),
  ChallengeRoom(
    name: 'Kite solo',
    text: 'Only Lark is awake, and she is quick.',
    stage: 17,
    rule: StageRule(maxFalls: 0),
    fast: 30,
    options: {'fight': -1, 'solo': 1, 'bells': 0, 'level': 15},
  ),
  ChallengeRoom(
    name: 'Nobody ducks',
    text: 'Beat the guardian in eight turns, without anybody on guard.',
    stage: 18,
    rule: StageRule(most: {'guards': 0, 'turns': 8}),
    fast: 26,
    options: {'fight': -1},
  ),
  ChallengeRoom(
    name: 'Riveted shut',
    text: 'Old Dynamo closes its shell now. Nothing from the bag.',
    stage: 19,
    rule: StageRule(most: {'items': 0}),
    fast: 110,
    master: true,
    options: {'fight': -1},
  ),
  ChallengeRoom(
    name: 'Tam and the wrench',
    text: 'Only Tam is awake. No bell, no friends, big wrench.',
    stage: 22,
    rule: StageRule(maxFalls: 0),
    fast: 24,
    options: {'fight': 0, 'solo': 0, 'bells': 0, 'level': 20},
  ),
  ChallengeRoom(
    name: 'The queen, untouched',
    text: 'Queen Brine, and only one ring may be missed.',
    stage: 24,
    rule: StageRule(maxHits: 1),
    fast: 80,
    options: {'fight': -1},
  ),
  ChallengeRoom(
    name: 'Against the tide',
    text: 'The queen turns the tide. So do you.',
    stage: 24,
    rule: StageRule(maxFalls: 0),
    fast: 105,
    master: true,
    mirrored: true,
    options: {'fight': -1},
  ),
  ChallengeRoom(
    name: 'Up in the clouds',
    text: 'From the fire to the gate among tougher foes.',
    stage: 27,
    rule: StageRule(maxFalls: 0),
    fast: 50,
    from: 1,
    master: true,
  ),
  ChallengeRoom(
    name: 'Rest, two, three',
    text: 'The Hush hides its ring. Count along, no items.',
    stage: 29,
    rule: StageRule(most: {'items': 0}),
    fast: 115,
    master: true,
    options: {'fight': -1},
  ),
];
