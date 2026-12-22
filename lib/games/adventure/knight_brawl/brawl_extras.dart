import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_boss.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';

/// What a rascal turns into in the Master Quest.
class Upgrade {
  const Upgrade(this.kind, this.rules);

  final BruiserKind kind;
  final KindRules rules;
}

/// Hp, speed, reach and steps of warning; compare with [kRules].
const Map<BruiserKind, Upgrade> kUpgrades = {
  // Everybody was given a lance, and the ones who had one got a shield.
  BruiserKind.grunt: Upgrade(BruiserKind.lancer, KindRules(7, 36, 42, 34)),
  BruiserKind.lancer: Upgrade(BruiserKind.guard, KindRules(9, 32, 22, 27)),
  // The rest practised.
  BruiserKind.runner: Upgrade(BruiserKind.runner, KindRules(7, 54, 88, 28)),
  BruiserKind.thrower: Upgrade(BruiserKind.thrower, KindRules(6, 40, 110, 29)),
  BruiserKind.brute: Upgrade(BruiserKind.brute, KindRules(17, 30, 29, 34)),
  BruiserKind.guard: Upgrade(BruiserKind.guard, KindRules(11, 34, 24, 26)),
  BruiserKind.leaper: Upgrade(BruiserKind.leaper, KindRules(7, 46, 70, 25)),
};

/// The new trick of every boss.
const List<BrawlAttack> kMasterTricks = [
  BrawlAttack.rolls,
  BrawlAttack.broadside,
  BrawlAttack.roots,
  BrawlAttack.pincer,
  BrawlAttack.juggle,
  BrawlAttack.sour,
];

final List<BrawlPlan> kMasterPlans = [for (final (i, p) in kBrawlPlans.indexed) BrawlPlan.master(p, kMasterTricks[i])];

/// Adds traps to a Master stage, always at the same places.
///
/// Never on the first screen, on the checkpoint or where the boss waits, and
/// far enough from any other trap that the other lane is free.
void addMasterTraps(BrawlSim s) {
  final rng = SeededRng(s.stage.index * 97 + 11);
  final end = s.bossX < 0 ? s.length : s.bossX;
  final spots = [
    for (var x = kView + 10; x < end - 20; x += 20)
      for (final lane in const [0, 1]) (x, lane),
  ];
  for (var left = s.stage.isBoss ? 2 : 4 + s.world ~/ 2; left > 0 && spots.isNotEmpty; left--) {
    final (x, lane) = spots.removeAt(rng.nextInt(spots.length));
    final taken =
        s.traps.any((t) => (t.x - x).abs() < 70) ||
        s.crates.any((c) => c.lane == lane && (c.x - x).abs() < 30) ||
        s.checkpoints.any((c) => x > c - 30 && x < c + 70);
    if (taken) {
      left++;
    } else {
      s.traps.add(Trap(x, lane));
    }
  }
}

/// Seconds for gold: what the bot of the tests needs from an empty save,
/// plus a little. Captain Kipper is quick for those who throw his
/// own crew at him.
const List<double> kBrawlGold = [
  123.5, 116, 117, 125, 81.5, //
  122.5, 124, 131, 121.5, 62,
  149, 139.5, 144.5, 137, 118,
  152.5, 158.5, 173, 150.5, 139,
  165.5, 157, 154, 167.5, 144,
  232.5, 233.5, 230, 237.5, 167,
];

/// Options: `hearts`, `hero` (1 is Petra), `arm` (index of [Arm]) and `blocks`,
/// the number of screens after which the way out comes. `from` 1 is the
/// checkpoint, 2 the boss.
const List<ChallengeRoom> kBrawlRooms = [
  ChallengeRoom(
    name: 'First helping',
    text: 'Two hearts, five screens. Mind the crumbs.',
    stage: 0,
    rule: StageRule.none,
    fast: 60,
    options: {'hearts': 2, 'blocks': 5},
  ),
  ChallengeRoom(
    name: 'Feet on the ground',
    text: 'Button C is asleep. No jumping.',
    stage: 1,
    rule: StageRule(banned: 4),
    fast: 52,
    options: {'blocks': 5},
  ),
  ChallengeRoom(
    name: 'Heavy hand',
    text: 'Only big blows: button A does nothing.',
    stage: 2,
    rule: StageRule(banned: 1),
    fast: 62,
    options: {'blocks': 3},
  ),
  ChallengeRoom(
    name: 'No crumbs',
    text: 'Beat Baron Bun without being hit once.',
    stage: 4,
    rule: StageRule(maxHits: 0),
    fast: 33,
    from: 2,
  ),
  ChallengeRoom(
    name: 'Lost property',
    text: 'Throw five rascals before the way out.',
    stage: 3,
    rule: StageRule(least: {'throws': 5}),
    fast: 70,
    from: 1,
  ),
  ChallengeRoom(
    name: 'Spring cleaning',
    text: 'Four crates on the way, and none of them may stay whole.',
    stage: 5,
    rule: StageRule(least: {'crates': 4}),
    fast: 65,
    options: {'blocks': 5},
  ),
  ChallengeRoom(
    name: 'Flying lessons',
    text: 'Land on the far side with six flying kicks done.',
    stage: 10,
    rule: StageRule(least: {'kicks': 6}),
    fast: 60,
    options: {'blocks': 4},
  ),
  ChallengeRoom(
    name: 'Dry feet',
    text: 'Half the docks and not a single hit.',
    stage: 6,
    rule: StageRule(maxHits: 0),
    fast: 72,
    from: 1,
  ),
  ChallengeRoom(
    name: 'Captain, hurry',
    text: 'Captain Kipper wants his nap. 70 seconds.',
    stage: 9,
    rule: StageRule(seconds: 70),
    fast: 50,
    from: 2,
  ),
  ChallengeRoom(
    name: 'The whole page',
    text: 'Find the page and beat Mossback without falling.',
    stage: 14,
    rule: StageRule(maxFalls: 0, allSecrets: true),
    fast: 125,
  ),
  ChallengeRoom(
    name: 'Market, reversed',
    text: 'The fish hall is the other way round. Three hearts.',
    stage: 8,
    rule: StageRule(maxFalls: 0),
    fast: 70,
    from: 1,
    mirrored: true,
    options: {'hearts': 3},
  ),
  ChallengeRoom(
    name: 'Petra steps in',
    text: 'Petra fights alone, with three hearts.',
    stage: 12,
    rule: StageRule(maxFalls: 0),
    fast: 50,
    options: {'hero': 1, 'hearts': 3, 'blocks': 4},
  ),
  ChallengeRoom(
    name: 'Lance lesson',
    text: 'You hold a lance. No heavy blows, no throws.',
    stage: 15,
    rule: StageRule(banned: 2, maxFalls: 0),
    fast: 62,
    options: {'arm': 2, 'blocks': 4, 'hearts': 3},
  ),
  ChallengeRoom(
    name: 'All of this is toes',
    text: 'Mossback has a new trick. One hit is allowed.',
    stage: 14,
    rule: StageRule(maxHits: 1),
    fast: 62,
    from: 2,
    master: true,
  ),
  ChallengeRoom(
    name: 'Cold shoulder',
    text: 'Beat Big Frosta without being hit.',
    stage: 19,
    rule: StageRule(maxHits: 0),
    fast: 75,
    from: 2,
  ),
  ChallengeRoom(
    name: 'No grabbing',
    text: 'Hands off the clowns, and three hearts.',
    stage: 21,
    rule: StageRule(most: {'grabs': 0}, maxFalls: 0),
    fast: 65,
    options: {'hearts': 3, 'blocks': 3},
  ),
  ChallengeRoom(
    name: 'One heart',
    text: 'One heart. That is the whole rule.',
    stage: 20,
    rule: StageRule(maxFalls: 0),
    fast: 58,
    options: {'hearts': 1, 'blocks': 3},
  ),
  ChallengeRoom(
    name: "Rondo's encore",
    text: 'A new number in the ring. Two hits are allowed.',
    stage: 24,
    rule: StageRule(maxHits: 2),
    fast: 70,
    from: 2,
    master: true,
  ),
  ChallengeRoom(
    name: 'Sour cellar sprint',
    text: 'Four tough screens in 110 seconds.',
    stage: 27,
    rule: StageRule(seconds: 110),
    fast: 95,
    options: {'blocks': 4},
  ),
  ChallengeRoom(
    name: 'The last dash',
    text: 'The Duke has a new trick, and you three hearts.',
    stage: 29,
    rule: StageRule(maxFalls: 0),
    fast: 75,
    from: 2,
    master: true,
    mirrored: true,
    options: {'hearts': 3},
  ),
];
