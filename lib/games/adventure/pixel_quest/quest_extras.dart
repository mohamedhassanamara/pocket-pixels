import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_boss.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_map.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sim.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';

// --- Master Quest ------------------------------------------------------------

/// What becomes of a creature in the Master Quest.
class FoeUpgrade {
  const FoeUpgrade(this.kind, {this.pace = 1, this.haste = 1});

  final FoeKind kind;

  /// Speed compared with the campaign.
  final double pace;

  /// Share of its pauses and warnings that is left.
  final double haste;
}

const Map<FoeKind, FoeUpgrade> kMasterFoes = {
  // Walkers have learned to rush.
  FoeKind.walk: FoeUpgrade(FoeKind.roll, pace: 0.8),
  FoeKind.hop: FoeUpgrade(FoeKind.hop, pace: 1.2, haste: 0.6),
  FoeKind.fly: FoeUpgrade(FoeKind.fly, pace: 1.5),
  FoeKind.drop: FoeUpgrade(FoeKind.drop, haste: 0.7),
  FoeKind.roll: FoeUpgrade(FoeKind.roll, pace: 1.2, haste: 0.8),
  FoeKind.shoot: FoeUpgrade(FoeKind.shoot, haste: 0.7),
  FoeKind.ghost: FoeUpgrade(FoeKind.ghost, pace: 1.5),
  FoeKind.pop: FoeUpgrade(FoeKind.pop, haste: 0.5),
};

/// Share of a boss's warning that is left.
const double kMasterTell = 0.75;

/// The extra attack of every boss.
const List<QuestAttack> kMasterMoves = [
  QuestAttack.rebound,
  QuestAttack.pincer,
  QuestAttack.march,
  QuestAttack.curtain,
  QuestAttack.feathers,
  QuestAttack.cross,
];

/// The usual plan with the extra attack in both halves of the fight.
BossPlan masterPlan(int world) {
  final p = kBossPlans[world];
  final extra = kMasterMoves[world];
  return BossPlan([...p.first, extra], [p.second.first, extra, ...p.second.skip(1)], hp: p.hp, flies: p.flies);
}

/// More to look out for: spikes on long flat ground, and old planks among the
/// floors in the air. Always the same ones for a stage.
void addMasterHazards(QuestMap map, StageSpec stage) {
  final rng = SeededRng(stage.index * 97 + 5);
  const ground = QuestMap.height - 2;
  final wide = stage.world < 3 ? 1 : 2;
  final end = stage.isBoss ? map.find('C').last.$1 : map.width - 18;

  /// Flat, firm and open: room for a run-up and a landing.
  bool free(int x) {
    for (var c = x - 4; c < x + wide + 4; c++) {
      if (!const ['#', 'i'].contains(map.at(c, ground)) || map.at(c, ground - 1) != '.') return false;
      for (var y = ground - 5; y < ground - 1; y++) {
        if (!const ['.', 'o'].contains(map.at(c, y))) return false;
      }
    }
    return true;
  }

  for (var x = 14; x < end - 6; x++) {
    if (!free(x) || rng.nextInt(3) == 0) continue;
    for (var i = 0; i < wide; i++) {
      map.set(x + i, ground - 1, '^');
    }
    x += 14;
  }
  for (var y = 0; y < ground; y++) {
    for (var x = 0; x < end; x++) {
      var n = 0;
      while (map.at(x + n, y) == '=') {
        n++;
      }
      if (n > 2 && rng.nextInt(3) == 0) {
        for (var i = 0; i < n; i++) {
          map.set(x + i, y, 'c');
        }
      }
      x += n;
    }
  }
}

final List<Scene> questMasterEnding = [
  Scene(
    SceneArt(
      sky: 1,
      ground: 9,
      glow: 13,
      horizon: 0.7,
      stars: true,
      pieces: [
        ArtPiece(QuestSprites.tree, 26, 136, scale: 4),
        const ArtPiece(QuestSprites.bell, 92, 112, scale: 4),
        const ArtPiece(QuestSprites.dot, 44, 166, scale: 4, bob: 3),
        ArtPiece(QuestSprites.blot, 136, 170, scale: 2, bob: 3),
      ],
    ),
    const [
      Line('', 'So Dot rang all six bells once more, from right to left.'),
      Line('The Blot', 'Backwards! They sound like a lullaby backwards.'),
      Line('Dot', 'That was the plan. Well, it is the plan now.'),
      Line('', 'The Blot was asleep before the last bell had finished.'),
    ],
  ),
];

// --- time trials ---------------------------------------------------------------

/// Seconds. The bot of the tests is eight per cent faster, ten where a boss
/// waits at the end.
const List<double> questGold = [
  51.1, 52.7, 54.4, 55.8, 46.7, //
  51.7, 52.8, 54.9, 52.5, 59.3, //
  47.7, 54, 50.7, 52.2, 55.3, //
  50.9, 51.1, 52.4, 53.6, 53.9, //
  50.8, 51.6, 51.1, 53.4, 67.6, //
  53.9, 53.3, 57.1, 57.7, 72.9, //
];

// --- challenge rooms -------------------------------------------------------------

/// Options of this game: `skip` and `take` cut a few chunks out of the stage,
/// `hearts`, `power` (1 big, 2 sparks), `wind` in pixels per second, `dark` for
/// a night, `hp` for the strength of the boss.
const List<ChallengeRoom> questRooms = [
  ChallengeRoom(
    name: 'Pocket Money',
    text: 'Ring the bell with 12 coins or more.',
    stage: 0,
    from: 2,
    rule: StageRule(least: {'coins': 12}),
    fast: 25,
  ),
  ChallengeRoom(
    name: 'Light Feet',
    text: 'Ring the bell with 7 jumps or fewer.',
    stage: 0,
    options: {'take': 5},
    rule: StageRule(most: {'jumps': 7}),
    fast: 25,
  ),
  ChallengeRoom(
    name: 'Spark Practice',
    text: 'The jump button is asleep. You have sparks on B.',
    stage: 0,
    options: {'skip': 11, 'take': 4, 'power': 2},
    rule: StageRule(banned: 1),
    fast: 25,
  ),
  ChallengeRoom(
    name: 'Dry Paws',
    text: 'One heart, and no way back to a checkpoint.',
    stage: 2,
    options: {'take': 6, 'hearts': 1},
    rule: StageRule(maxFalls: 0),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Polite Boar',
    text: 'Win against Sir Bramblesnout without being hit.',
    stage: 4,
    from: 1,
    rule: StageRule(maxHits: 0),
    fast: 50,
  ),
  ChallengeRoom(
    name: 'Lights Out',
    text: 'It is night in the caves. Bring your own glow.',
    stage: 5,
    options: {'take': 6, 'dark': 1},
    rule: StageRule(maxFalls: 0),
    fast: 35,
  ),
  ChallengeRoom(
    name: 'Hop Till You Drop',
    text: 'Pop 5 creatures on the way to the bell.',
    stage: 6,
    from: 2,
    rule: StageRule(least: {'pops': 5}),
    fast: 40,
  ),
  ChallengeRoom(
    name: 'Fox Trot',
    text: 'Ring the bell within 22 seconds.',
    stage: 7,
    from: 2,
    rule: StageRule(seconds: 22),
    fast: 20,
  ),
  ChallengeRoom(
    name: 'Headwind',
    text: 'A stiff breeze blows from the front. Lean into it.',
    stage: 10,
    options: {'skip': 1, 'take': 6, 'wind': -26},
    rule: StageRule(maxFalls: 0),
    fast: 40,
  ),
  ChallengeRoom(
    name: 'Crystal Clear',
    text: 'Win against Duchess Prisma without being hit.',
    stage: 9,
    from: 1,
    rule: StageRule(maxHits: 0),
    fast: 60,
  ),
  ChallengeRoom(
    name: 'Star Shopping',
    text: 'All three star coins in one run.',
    stage: 11,
    rule: StageRule(allSecrets: true),
    fast: 90,
  ),
  ChallengeRoom(
    name: 'Wrong Way Round',
    text: 'The dunes are mirrored. Three hits and it is over.',
    stage: 12,
    from: 2,
    mirrored: true,
    rule: StageRule(maxHits: 2),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Tailwind',
    text: 'Ice below, wind behind. Do not get hit.',
    stage: 15,
    options: {'take': 7, 'wind': 26},
    rule: StageRule(maxHits: 0),
    fast: 25,
  ),
  ChallengeRoom(
    name: 'No Nap for Rollo',
    text: 'Win against the Master Quest scarab, two hits at most.',
    stage: 14,
    from: 1,
    master: true,
    rule: StageRule(maxHits: 2),
    fast: 60,
  ),
  ChallengeRoom(
    name: 'Save Your Legs',
    text: 'Up here, 14 jumps have to be enough.',
    stage: 20,
    from: 2,
    rule: StageRule(most: {'jumps': 14}),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Now or Never',
    text: 'Master Quest, one heart, no checkpoint.',
    stage: 17,
    from: 2,
    master: true,
    options: {'hearts': 1},
    rule: StageRule(maxHits: 0),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Night Flight',
    text: 'Dark and mirrored. Three hits and it is over.',
    stage: 22,
    options: {'take': 6, 'dark': 1},
    mirrored: true,
    rule: StageRule(maxHits: 2),
    fast: 35,
  ),
  ChallengeRoom(
    name: 'Ink Runner',
    text: 'Reach the bell of the Master Quest without being hit.',
    stage: 26,
    from: 2,
    master: true,
    rule: StageRule(maxHits: 0),
    fast: 30,
  ),
  ChallengeRoom(
    name: 'Smooth Landing',
    text: 'Win against the Master Quest condor without being hit.',
    stage: 24,
    from: 1,
    master: true,
    rule: StageRule(maxHits: 0),
    fast: 70,
  ),
  ChallengeRoom(
    name: 'Blot on Your Shoes',
    text: 'The Blot, Master Quest, mirrored. Two hits at most.',
    stage: 29,
    from: 1,
    master: true,
    mirrored: true,
    rule: StageRule(maxHits: 2),
    fast: 90,
  ),
];
