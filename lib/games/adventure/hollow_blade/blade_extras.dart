import 'package:pocket_pixels/games/adventure/hollow_blade/blade_boss.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';

/// What a creature turns into in the Master Quest. It keeps its picture.
class BeastUpgrade {
  const BeastUpgrade(this.to, {this.hp = 0, this.speed = 1, this.warn = 1, this.shots = 1});

  final BeastKind to;

  /// Added to its usual strength.
  final int hp;
  final double speed;

  /// Length of its warnings.
  final double warn;

  /// Shots side by side where there used to be one; a mage gets two more.
  final int shots;
}

const Map<BeastKind, BeastUpgrade> kBeastUpgrades = {
  BeastKind.wander: BeastUpgrade(BeastKind.chase, speed: 1.1),
  BeastKind.chase: BeastUpgrade(BeastKind.chase, hp: 1, speed: 1.3),
  BeastKind.spit: BeastUpgrade(BeastKind.spit, hp: 1, warn: 0.75, shots: 3),
  BeastKind.rush: BeastUpgrade(BeastKind.rush, hp: 1, speed: 1.15, warn: 0.8),
  BeastKind.guard: BeastUpgrade(BeastKind.guard, hp: 1, speed: 1.4),
  BeastKind.hop: BeastUpgrade(BeastKind.hop, hp: 1, speed: 1.25),
  BeastKind.mage: BeastUpgrade(BeastKind.mage, hp: 1, warn: 0.8, shots: 3),
  BeastKind.split: BeastUpgrade(BeastKind.split, hp: 1, speed: 1.2),
};

/// Added to the strength of a captain, and of a boss.
const int kMasterCaptain = 3;
const int kMasterBoss = 2;

/// Warnings of a Master boss are this much shorter.
const double kMasterTell = 0.75;

/// The one new trick of every boss, world by world.
const List<BladeAttack> kMasterAttacks = [
  BladeAttack.hedge,
  BladeAttack.slam,
  BladeAttack.tide,
  BladeAttack.shelves,
  BladeAttack.gust,
  BladeAttack.echo,
];

/// The plan of a Master boss: the usual one with the new trick in both phases.
BladePlan masterPlan(int world) {
  final p = kBladePlans[world];
  final extra = kMasterAttacks[world];
  return BladePlan([extra, ...p.first], [...p.second, extra], p.weakTo, hp: p.hp + kMasterBoss);
}

/// Extra spikes per ordinary room of a Master wing.
int masterSpikes(int world) => 2 + world ~/ 2;

/// Gold in the time trials: a scripted run in the real rules, which takes one
/// hit at most, and about a tenth on top.
const List<double> kBladeGold = [
  23.0, 33.5, 25.0, 41.5, 17.0, //
  20.5, 32.0, 51.5, 43.5, 28.0, //
  18.0, 26.0, 29.0, 28.0, 18.0, //
  23.5, 32.0, 38.5, 41.0, 21.5, //
  19.0, 36.5, 27.0, 46.0, 31.0, //
  30.5, 31.5, 43.5, 47.5, 27.0, //
];

const int _sword = 1;
const int _dash = 4;
const int _tool = 8;

/// Settings the rooms use: `hearts` to start with, `tool` for the only tool in
/// the bag, `dark` to put every lamp out.
const List<ChallengeRoom> kBladeRooms = [
  ChallengeRoom(
    name: 'A quick errand',
    text: 'Reach the stairs within 40 seconds.',
    stage: 0,
    rule: StageRule(seconds: 40),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Save your arm',
    text: 'Reach the stairs with 26 swings of the sword or fewer.',
    stage: 1,
    rule: StageRule(most: {'swings': 26}),
    fast: 45,
  ),
  ChallengeRoom(
    name: 'Empty pockets',
    text: 'No tools today. Sword and feet have to do.',
    stage: 2,
    rule: StageRule(banned: _tool),
    fast: 35,
  ),
  ChallengeRoom(
    name: 'No running indoors',
    text: 'Beat Mother Thornroot without a single dash.',
    stage: 4,
    from: 1,
    rule: StageRule(banned: _dash),
    fast: 20,
  ),
  ChallengeRoom(
    name: 'Three in one go',
    text: 'Find all three echo shards and the stairs in one run.',
    stage: 6,
    rule: StageRule(allSecrets: true),
    fast: 80,
  ),
  ChallengeRoom(
    name: 'Bombs only',
    text: 'The sword stays home. Beat Grumm with nothing but bombs.',
    stage: 9,
    from: 1,
    rule: StageRule(banned: _sword),
    options: {'tool': 1},
    fast: 60,
  ),
  ChallengeRoom(
    name: 'Who blew it out?',
    text: 'All lamps are out. Find your way from the shrine to the stairs.',
    stage: 7,
    from: 1,
    rule: StageRule(maxFalls: 0),
    options: {'dark': 1},
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Slippery when wet',
    text: 'Through the cistern without dashing, and without falling.',
    stage: 10,
    rule: StageRule(banned: _dash, maxFalls: 0),
    fast: 35,
  ),
  ChallengeRoom(
    name: 'One heart',
    text: 'One heart, and only one try. From the shrine to the stairs.',
    stage: 11,
    from: 1,
    rule: StageRule(maxFalls: 0),
    options: {'hearts': 1},
    fast: 25,
  ),
  ChallengeRoom(
    name: 'Gate, meet Wren',
    text: 'Beat Gatekeeper Grumm without being hit.',
    stage: 9,
    from: 1,
    rule: StageRule(maxHits: 0),
    fast: 28,
  ),
  ChallengeRoom(
    name: 'Left is right',
    text: 'The library in a mirror. Three hits are one too many.',
    stage: 16,
    mirrored: true,
    rule: StageRule(maxHits: 2),
    fast: 50,
  ),
  ChallengeRoom(
    name: 'Spring cleaning',
    text: 'Beat at least 18 creatures before you take the stairs.',
    stage: 12,
    rule: StageRule(least: {'beaten': 18}),
    fast: 60,
  ),
  ChallengeRoom(
    name: 'By lamplight',
    text: 'No sword. Beat Madame Gloom with the lantern alone.',
    stage: 19,
    from: 1,
    rule: StageRule(banned: _sword),
    options: {'tool': 3},
    fast: 22,
  ),
  ChallengeRoom(
    name: 'Drip dry',
    text: 'Beat The Tidecoil in a mirror without being hit.',
    stage: 14,
    from: 1,
    mirrored: true,
    rule: StageRule(maxHits: 0),
    fast: 22,
  ),
  ChallengeRoom(
    name: 'High and hasty',
    text: 'Down the spire within 45 seconds, hit three times at most.',
    stage: 22,
    rule: StageRule(seconds: 45, maxHits: 3),
    fast: 35,
  ),
  ChallengeRoom(
    name: 'Weather report',
    text: 'Beat Sir Weathervane without being hit. Mind the turning.',
    stage: 24,
    from: 1,
    rule: StageRule(maxHits: 0),
    fast: 40,
  ),
  ChallengeRoom(
    name: 'Shards of the throne',
    text: 'All three shards of this wing in one run, on one set of hearts.',
    stage: 26,
    rule: StageRule(allSecrets: true, maxFalls: 0),
    fast: 95,
  ),
  ChallengeRoom(
    name: 'The hedge is back',
    text: 'Master Thornroot has a new trick. No tools, and not one hit.',
    stage: 4,
    from: 1,
    master: true,
    rule: StageRule(banned: _tool, maxHits: 0),
    fast: 35,
  ),
  ChallengeRoom(
    name: 'Two hearts, one wing',
    text: 'A Master wing with two hearts, from the shrine to the stairs.',
    stage: 21,
    from: 1,
    master: true,
    rule: StageRule(maxFalls: 0),
    options: {'hearts': 2},
    fast: 40,
  ),
  ChallengeRoom(
    name: 'King of echoes',
    text: 'The Master King in a mirror. No tools, no scratches.',
    stage: 29,
    from: 1,
    master: true,
    mirrored: true,
    rule: StageRule(banned: _tool, maxHits: 0),
    fast: 45,
  ),
];
