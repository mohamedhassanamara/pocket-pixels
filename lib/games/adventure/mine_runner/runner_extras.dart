import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_boss.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';

// --- Master Quest ------------------------------------------------------------

/// What becomes of a creature in the Master Quest; how the quick ones move
/// stands in [kCreatures].
const Map<String, String> kMasterCreatures = {'m': 'M', 'b': 'B', 'o': 'O'};

/// Share of a boss's warning that is left.
const double kMasterTell = 0.75;

/// The extra attack of every boss.
const List<RunnerAttack> kMasterMoves = [
  RunnerAttack.lurch,
  RunnerAttack.stairs,
  RunnerAttack.shards,
  RunnerAttack.flare,
  RunnerAttack.bubbles,
  RunnerAttack.knock,
];

/// The extra attacks as data. Each is thrown twice.
const Map<RunnerAttack, Volley> kMasterVolleys = {
  RunnerAttack.lurch: Volley(110, [Throw(0, 0, 12, 0), Throw(46, 1, 64, 12, wide: 9)]),
  RunnerAttack.stairs: Volley(150, [
    Throw(0, 3, 11, 0, wide: 5),
    Throw(48, 3, 24, 13, wide: 5),
    Throw(80, 3, 40, 29, wide: 5),
  ]),
  RunnerAttack.shards: Volley(130, [Throw(0, 2, 14, 0, wide: 4, fast: 1.2), Throw(52, 2, 14, 0, wide: 4, fast: 1.2)]),
  RunnerAttack.flare: Volley(100, [Throw(0, 5, 10, 0, wide: 18)]),
  RunnerAttack.bubbles: Volley(150, [Throw(0, 6, 12, 0, wave: 12), Throw(76, 6, 12, 0, wave: 44)]),
  RunnerAttack.knock: Volley(200, [
    Throw(0, 4, 10, 0, wide: 9),
    Throw(54, 4, 10, 0, wide: 9),
    Throw(126, 4, 60, 13, wide: 9),
  ]),
};

/// The usual plan with the extra attack in both halves of the fight.
RunnerPlan masterPlan(int world) {
  final p = kRunnerPlans[world];
  final extra = kMasterMoves[world];
  return RunnerPlan([...p.first, extra], [p.second.first, extra, ...p.second.skip(1)], hp: p.hp);
}

/// Quicker creatures, and more spikes, beams and barriers where the way was
/// free for a while. Always the same ones for a stage.
void addMasterDangers(RunnerMap map, StageSpec stage) {
  final rng = SeededRng(stage.index * 131 + 9);
  for (var x = 0; x < map.length; x++) {
    if (!map.alive[x]) continue;
    for (var y = 0; y < kFloor; y++) {
      final up = kMasterCreatures[map.at(x, y)];
      if (up != null) map.set(x, y, up);
    }
  }

  /// Flat ground with nothing on it, and no creature on its way there.
  bool clear(int x) {
    for (var c = x - 7; c <= x + 13; c++) {
      if (map.isRail(c) || map.alive[c]) return false;
      if (c > x + 7) continue;
      if (!map.solid(c, kFloor)) return false;
      for (var y = 5; y < kFloor; y++) {
        if (map.at(c, y) != '.' && map.at(c, y) != '*') return false;
      }
    }
    return map.at(x, kFloor - 1) == '.' && map.at(x, kFloor - 2) == '.';
  }

  bool free(int x) {
    for (var c = x - 6; c <= x + 6; c++) {
      if (!map.isRail(c)) return false;
      for (var r = 0; r < 3; r++) {
        if (map.at(c, r) != '-' && (c == x || map.at(c, r) != '*')) return false;
      }
    }
    return true;
  }

  final end = map.bossAt >= 0 ? map.bossAt - 8 : map.length - 20;
  for (var x = 12; x < end; x++) {
    if (map.checks.any((c) => (c - x).abs() < 7)) continue;
    if (free(x)) {
      map.set(x, rng.nextInt(3), 'x');
      x += 8;
    } else if (clear(x)) {
      if (rng.nextInt(3) == 0) {
        for (var y = 8; y < 11; y++) {
          map.set(x, y, 'v');
        }
      } else {
        map.set(x, kFloor - 1, '^');
      }
      x += 12;
    }
  }
}

final List<Scene> runnerMasterEnding = [
  Scene(
    SceneArt(
      sky: 1,
      ground: 3,
      glow: 7,
      horizon: 0.78,
      pieces: [
        ArtPiece(RunnerSprites.mountain, 116, 158, scale: 4),
        ArtPiece(RunnerSprites.tilly, 34, 172, scale: 3, bob: 2),
        const ArtPiece(RunnerSprites.pip, 62, 120, scale: 2, bob: 3),
      ],
    ),
    const [
      Line('The Mountain', 'You came all the way down again. Backwards!'),
      Line('Tilly', 'We were in a hurry. The buns are still warm.'),
      Line('Pip', 'They were forty when we left. I counted. Please do not count now.'),
      Line('', 'The mountain laughed, and up in Underhill every cup danced on its shelf.'),
    ],
  ),
];

// --- time trials ---------------------------------------------------------------

/// On her own legs Tilly always takes the same time, so against the clock gems
/// make her faster: each one gives [kDashGem], all of it fades by [kDashFades]
/// a step, and at the most she runs [kDash] faster. A bump takes it all away.
const double kDash = 0.2;
const double kDashGem = 0.05;
const double kDashFades = 0.0012;

/// Seconds. The bot of the tests is about six per cent faster, nine
/// where a boss waits at the end.
const List<double> runnerGold = [
  115.1, 127.5, 103.1, 128.4, 68.8, //
  117.1, 121.3, 120.5, 122.9, 67.5, //
  122.7, 129.1, 106.6, 125.8, 72.3, //
  117.7, 124.2, 114, 125.3, 71, //
  116, 121.6, 99.2, 117.4, 67.6, //
  110.3, 115.5, 110, 114.8, 75.3, //
];

// --- challenge rooms -------------------------------------------------------------

/// Options of this game: `skip` and `take` cut a few pieces out of the route
/// (checkpoints do not count), `speed` as a factor, `dash` for gems that make
/// faster, `hearts`, `dark` for a mine without lamps, `hp` for the strength of
/// the boss. A room of plain running takes the same time in every clean run.
const List<ChallengeRoom> runnerRooms = [
  ChallengeRoom(
    name: 'Gem Lover',
    text: 'Pick up 25 gems on a short run.',
    stage: 0,
    options: {'take': 6},
    rule: StageRule(least: {'gems': 25}),
    fast: 25,
  ),
  ChallengeRoom(
    name: 'Belly Down',
    text: 'The jump button is asleep. Slide.',
    stage: 2,
    options: {'skip': 17, 'take': 3},
    rule: StageRule(banned: 1, maxHits: 0),
    fast: 15,
  ),
  ChallengeRoom(
    name: 'Clean Trousers',
    text: 'The slide button is asleep. Three hits and it is over.',
    stage: 4,
    options: {'take': 9},
    rule: StageRule(banned: 2, maxHits: 2),
    fast: 40,
  ),
  ChallengeRoom(
    name: 'Drill Drill',
    text: 'Win against Drillbert without being hit.',
    stage: 4,
    options: {'skip': 11, 'take': 2, 'hp': 6},
    rule: StageRule(maxHits: 0),
    fast: 35,
  ),
  ChallengeRoom(
    name: 'Rail Mail',
    text: 'A cart ride without a scratch.',
    stage: 6,
    options: {'skip': 12, 'take': 5},
    rule: StageRule(maxHits: 0),
    fast: 25,
  ),
  ChallengeRoom(
    name: 'Lazy Legs',
    text: 'Jump 12 times at most.',
    stage: 5,
    options: {'take': 7},
    rule: StageRule(most: {'jumps': 12}, maxHits: 1),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Lamp Trouble',
    text: 'Only the lamp on your helmet works. Two hits at most.',
    stage: 11,
    options: {'take': 7, 'dark': 1},
    rule: StageRule(maxHits: 2),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Bone Collector',
    text: 'Find all three fossils in one run.',
    stage: 10,
    rule: StageRule(allSecrets: true),
    fast: 130,
  ),
  ChallengeRoom(
    name: 'Mole Hill Hop',
    text: 'Bounce on 3 creatures.',
    stage: 7,
    options: {'skip': 18, 'take': 11},
    rule: StageRule(least: {'stomps': 3}),
    fast: 45,
  ),
  ChallengeRoom(
    name: 'Mold Is Gold',
    text: 'Win against Mother Mold without being hit.',
    stage: 9,
    options: {'skip': 11, 'take': 2, 'hp': 7},
    rule: StageRule(maxHits: 0),
    fast: 40,
  ),
  ChallengeRoom(
    name: 'Double Shift',
    text: 'A quarter faster than usual. Two hits at most.',
    stage: 12,
    options: {'take': 8, 'speed': 1.25},
    rule: StageRule(maxHits: 2),
    fast: 25,
  ),
  ChallengeRoom(
    name: 'Gem Rush',
    text: 'Gems make you faster, bumps slow you down. Beat the clock.',
    stage: 15,
    options: {'take': 15, 'dash': 1},
    rule: StageRule(seconds: 44),
    fast: 43,
  ),
  ChallengeRoom(
    name: 'Left Is the New Right',
    text: 'The furnace is mirrored. Do not get hit.',
    stage: 16,
    options: {'skip': 20, 'take': 7},
    mirrored: true,
    rule: StageRule(maxHits: 0),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Prism Again',
    text: 'Old Prism from the Master Quest, two hits at most.',
    stage: 14,
    options: {'skip': 11, 'take': 2, 'hp': 8},
    master: true,
    rule: StageRule(maxHits: 2),
    fast: 40,
  ),
  ChallengeRoom(
    name: 'No Slide Please',
    text: 'The slide button is asleep, and the mine is in a hurry.',
    stage: 18,
    options: {'take': 13, 'speed': 1.15},
    rule: StageRule(banned: 2, maxHits: 2),
    fast: 45,
  ),
  ChallengeRoom(
    name: 'Glass Helmet',
    text: 'One heart, no way back. Master Quest.',
    stage: 21,
    options: {'take': 8, 'hearts': 1},
    master: true,
    rule: StageRule(maxHits: 0),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Blackout',
    text: 'Dark, mirrored and a little faster. Two hits at most.',
    stage: 22,
    options: {'take': 8, 'dark': 1, 'speed': 1.1},
    mirrored: true,
    rule: StageRule(maxHits: 2),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Second Half',
    text: 'From the flag to the end of the Master stage, one hit at most.',
    stage: 26,
    from: 1,
    master: true,
    rule: StageRule(maxHits: 1),
    fast: 70,
  ),
  ChallengeRoom(
    name: 'Gulp Down',
    text: 'Gulp from the Master Quest. Do not get hit.',
    stage: 24,
    options: {'skip': 11, 'take': 2, 'hp': 9},
    master: true,
    rule: StageRule(maxHits: 0),
    fast: 40,
  ),
  ChallengeRoom(
    name: 'Knock Knock',
    text: 'The Mountain, Master Quest, mirrored. Do not get hit.',
    stage: 29,
    options: {'skip': 11, 'take': 2},
    master: true,
    mirrored: true,
    rule: StageRule(maxHits: 0),
    fast: 60,
  ),
];
