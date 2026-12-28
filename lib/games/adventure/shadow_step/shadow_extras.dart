import 'package:pocket_pixels/games/adventure/shadow_step/shadow_boss.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_guard.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';

/// What a guard has learned for the Master Quest.
const Map<GuardKind, GuardSkill> kMasterGuards = {
  // Looks half a tile further, walks a little faster and is quicker to be sure.
  GuardKind.watch: GuardSkill(range: 1.1, eye: 1.3, beat: 28),
  // Hears even more, walks faster, and is no longer half blind.
  GuardKind.hound: GuardSkill(range: 1.35, ears: 1.25, eye: 1.3, beat: 26),
  // Shines further. It turns as slowly as ever: a lock takes its time.
  GuardKind.lamp: GuardSkill(range: 1.1, eye: 1.3),
};

/// One doorway in this many gets a light barrier in the Master Quest.
const int kMasterGates = 3;

/// Warnings of a Master boss are this much shorter.
const double kMasterTell = 0.75;

/// The one new sense of every owner, house by house.
const List<Sense> kMasterSenses = [Sense.fidget, Sense.curtain, Sense.flare, Sense.fidget, Sense.curtain, Sense.flare];

/// The plan of a Master boss: the usual one with the new sense in both phases.
HeistPlan masterHeist(int world) {
  final p = kHeists[world];
  final extra = kMasterSenses[world];
  return HeistPlan(p.name, [extra, ...p.first], [...p.second, extra]);
}

/// Gold in the time trials: a scripted run in the real rules and about a tenth
/// on top.
const List<double> kShadowGold = [
  23.5, 25.0, 23.0, 33.5, 20.0, //
  24.0, 23.5, 27.5, 26.0, 19.0, //
  23.0, 24.0, 29.5, 24.0, 21.0, //
  25.5, 30.0, 27.5, 25.0, 26.0, //
  26.0, 31.0, 26.0, 38.0, 43.5, //
  26.5, 29.5, 25.0, 39.5, 27.0, //
];

const int _run = 2;

/// Settings the rooms use: `pebbles` in the pocket, `hearts` to start with, and
/// `hounds` to put a hound in the place of every watchman.
const List<ChallengeRoom> kShadowRooms = [
  ChallengeRoom(
    name: 'On tiptoe',
    text: 'Take the treasure and get out without running.',
    stage: 0,
    rule: StageRule(banned: _run),
    fast: 55,
  ),
  ChallengeRoom(
    name: 'Nobody was here',
    text: 'From the flag to the door, and not one alert.',
    stage: 1,
    from: 1,
    rule: StageRule(most: {'alerts': 0}),
    fast: 40,
  ),
  ChallengeRoom(
    name: 'Empty pockets',
    text: 'No pebbles today, and nobody may catch you.',
    stage: 2,
    rule: StageRule(most: {'caught': 0}),
    options: {'pebbles': 0},
    fast: 60,
  ),
  ChallengeRoom(
    name: 'Goose step',
    text: 'Rob Madam Goose without being caught.',
    stage: 4,
    from: 1,
    rule: StageRule(maxHits: 0),
    fast: 20,
  ),
  ChallengeRoom(
    name: 'All the toys',
    text: 'Find all three toys in one run, without losing all your hearts.',
    stage: 3,
    rule: StageRule(allSecrets: true, maxFalls: 0),
    fast: 85,
  ),
  ChallengeRoom(
    name: 'Express delivery',
    text: 'In and out within 45 seconds. They may shout.',
    stage: 6,
    rule: StageRule(seconds: 45),
    fast: 32,
  ),
  ChallengeRoom(
    name: 'Left-handed heist',
    text: 'The harbour in a mirror. Nobody may catch you.',
    stage: 10,
    mirrored: true,
    rule: StageRule(most: {'caught': 0}),
    fast: 60,
  ),
  ChallengeRoom(
    name: 'Do not touch',
    text: 'The whole museum wing without a single alert.',
    stage: 7,
    rule: StageRule(most: {'alerts': 0}),
    fast: 65,
  ),
  ChallengeRoom(
    name: 'Exam silence',
    text: 'Rob Professor Hoot in a mirror without being caught.',
    stage: 9,
    from: 1,
    mirrored: true,
    rule: StageRule(maxHits: 0),
    fast: 40,
  ),
  ChallengeRoom(
    name: 'Kennel night',
    text: 'Every watchman sent his dog. From the flag, without one alert.',
    stage: 11,
    from: 1,
    rule: StageRule(most: {'alerts': 0}),
    options: {'hounds': 1},
    fast: 34,
  ),
  ChallengeRoom(
    name: 'Quick exit',
    text: 'From the flag to the door within 30 seconds.',
    stage: 12,
    from: 1,
    rule: StageRule(seconds: 30),
    fast: 25,
  ),
  ChallengeRoom(
    name: 'Safe hands',
    text: 'No alert, and no slip at any lock.',
    stage: 16,
    rule: StageRule(most: {'alerts': 0, 'slips': 0}),
    fast: 62,
  ),
  ChallengeRoom(
    name: 'Lighthouse hours',
    text: 'Rob Old Beacon within 40 seconds without being caught.',
    stage: 14,
    from: 1,
    rule: StageRule(maxHits: 0, seconds: 40),
    fast: 20,
  ),
  ChallengeRoom(
    name: 'Church mouse',
    text: 'Nobody in the abbey may hear a thing, or see one.',
    stage: 17,
    rule: StageRule(most: {'heard': 0, 'alerts': 0}),
    fast: 64,
  ),
  ChallengeRoom(
    name: 'One heart',
    text: 'One heart, and once caught it is over.',
    stage: 20,
    rule: StageRule(maxFalls: 0),
    options: {'hearts': 1},
    fast: 60,
  ),
  ChallengeRoom(
    name: 'No running in church',
    text: 'Rob Abbess Bell without running and without being caught.',
    stage: 19,
    from: 1,
    rule: StageRule(banned: _run, maxHits: 0),
    fast: 22,
  ),
  ChallengeRoom(
    name: 'Clean getaway',
    text: 'All three toys, the treasure, and not one alert.',
    stage: 21,
    rule: StageRule(allSecrets: true, most: {'alerts': 0}),
    fast: 90,
  ),
  ChallengeRoom(
    name: 'Behind the curtain',
    text: 'Master Tick has a new trick. Do not be caught.',
    stage: 24,
    from: 1,
    master: true,
    rule: StageRule(maxHits: 0),
    fast: 24,
  ),
  ChallengeRoom(
    name: 'The master thief',
    text: 'A whole Master house without a single alert.',
    stage: 27,
    master: true,
    rule: StageRule(most: {'alerts': 0}),
    fast: 68,
  ),
  ChallengeRoom(
    name: 'The last toy',
    text: 'The Master Collector, in a mirror, without being caught.',
    stage: 29,
    from: 1,
    master: true,
    mirrored: true,
    rule: StageRule(maxHits: 0),
    fast: 32,
  ),
];
