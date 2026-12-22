import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_boss.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_extras.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sprites.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_waves.dart';

const _juno = 'Juno';
const _memo = 'Memo';
const _null = 'The Undeliverer';

final List<SceneArt> _places = [
  const SceneArt(
    sky: 11,
    ground: 4,
    glow: 10,
    horizon: 0.78,
    pieces: [ArtPiece(StarSprites.cloud, 40, 70, scale: 4), ArtPiece(StarSprites.cloud, 146, 46, scale: 3)],
  ),
  SceneArt(
    sky: 0,
    ground: 15,
    glow: 1,
    horizon: 0.8,
    stars: true,
    pieces: [ArtPiece(StarSprites.asteroid, 30, 70, scale: 3), ArtPiece(StarSprites.asteroid, 156, 50, scale: 2)],
  ),
  SceneArt(
    sky: 1,
    ground: 12,
    glow: 13,
    horizon: 0.76,
    stars: true,
    pieces: [ArtPiece(StarSprites.coral, 24, 146, scale: 5), ArtPiece(StarSprites.coral, 160, 146, scale: 4)],
  ),
  SceneArt(
    sky: 0,
    ground: 11,
    glow: 10,
    horizon: 0.78,
    stars: true,
    pieces: [ArtPiece(StarSprites.floe, 28, 154, scale: 4), ArtPiece(StarSprites.planet, 146, 60, scale: 4)],
  ),
  SceneArt(
    sky: 1,
    ground: 2,
    glow: 6,
    horizon: 0.78,
    pieces: [ArtPiece(StarSprites.gear, 28, 70, scale: 5), ArtPiece(StarSprites.gear, 158, 54, scale: 4)],
  ),
  SceneArt(
    sky: 0,
    ground: 1,
    glow: 2,
    horizon: 0.78,
    stars: true,
    pieces: [ArtPiece(StarSprites.office, 28, 148, scale: 5), const ArtPiece(StarSprites.letter, 150, 54, scale: 3)],
  ),
];

/// A route comes down at a fixed pace, so the target is its length plus the
/// time a good shot needs for the captain or the boss.
int _target(String route) {
  final rows = [for (final c in route.split('')) (StarWaves.all[c]?.length ?? 1)].fold(0, (a, b) => a + b);
  return (rows * 20 / 36).round() + (route.contains('Z') ? 85 : 30);
}

final CampaignSpec starSpec = CampaignSpec(
  hero: StarSprites.juno,
  heroName: _juno,
  secretName: 'lost parcels',
  stageSecrets: (3, 1),
  targets: [for (final r in StarWaves.routes) _target(r)],
  bossMusic: tune('star_boss', seed: 77, mood: Mood.brave, bpm: 160, root: 52),
  cover: SceneArt(
    sky: 0,
    ground: 11,
    glow: 12,
    horizon: 0.86,
    stars: true,
    pieces: [
      ArtPiece(StarSprites.planet, 58, 20),
      ArtPiece(StarSprites.ship, 32, 42, scale: 2),
      const ArtPiece(StarSprites.parcel, 58, 40),
    ],
  ),
  intro: [
    Scene(_places[0].plus([ArtPiece(StarSprites.ship, 92, 120, scale: 5, bob: 3)]), const [
      Line('', 'Number 9 of the Star Courier line has never been late.'),
      Line('', 'Until the morning when every parcel on board was gone.'),
    ]),
    Scene(
      _places[0].plus([
        ArtPiece(StarSprites.juno, 56, 170, scale: 4, bob: 2),
        ArtPiece(StarSprites.memo, 126, 170, scale: 4, bob: 2),
      ]),
      const [
        Line(_memo, 'Letters missing: all of them. Shall I make a form?'),
        Line(_juno, 'No form, Memo. Start the engine.'),
        Line(_memo, 'There is a form for starting the engine.'),
      ],
    ),
    Scene(_places[5].plus([ArtPiece(StarSprites.undeliverer, 96, 140, scale: 4, bob: 3)]), const [
      Line('', 'Far out, behind six sectors, something had opened its flap.'),
      Line(_null, 'Mine. Mine. Oh, a postcard! MINE.'),
    ]),
  ],
  ending: [
    Scene(
      _places[5].plus([
        ArtPiece(StarSprites.undeliverer, 118, 150, scale: 3, bob: 1),
        ArtPiece(StarSprites.juno, 36, 172, scale: 4),
      ]),
      const [
        Line(_null, "Nobody ever wrote to me. So I kept everyone else's."),
        Line(_juno, 'Hold on. This one was stuck at the bottom of the bag.'),
        Line(_null, 'It says... "To whoever finds this: have a nice day."'),
        Line(_null, 'I AM whoever finds this!'),
      ],
    ),
    Scene(
      _places[0].plus([
        ArtPiece(StarSprites.juno, 40, 170, scale: 4, bob: 3),
        ArtPiece(StarSprites.memo, 88, 170, scale: 3, bob: 2),
        const ArtPiece(StarSprites.letter, 140, 120, scale: 4, bob: 4),
      ]),
      const [
        Line('', 'Every letter arrived. Some were four hundred years late.'),
        Line(_memo, 'We have a new sorter. It is very large and very happy.'),
        Line(_juno, 'Good. Same round again tomorrow, only faster?'),
      ],
    ),
  ],
  modes: const [
    PostMode(
      id: 'score',
      name: 'Score Attack',
      short: 'SCORE',
      text: 'Three minutes, one set of hearts, all sectors',
      record: RecordKind.score,
    ),
    PostMode(
      id: 'loop',
      name: 'Hard Loop',
      short: 'LOOP',
      text: 'Fast shots, and creatures shoot back when beaten',
      record: RecordKind.score,
      variants: [
        'Hard Loop: Sector 1',
        'Hard Loop: Sector 2',
        'Hard Loop: Sector 3',
        'Hard Loop: Sector 4',
        'Hard Loop: Sector 5',
        'Hard Loop: Sector 6',
      ],
    ),
  ],
  trialGold: starTrialGold,
  trialSpread: (1.06, 1.15),
  rooms: starRooms,
  masterEnding: starMasterEnding,
  worlds: [
    WorldSpec(
      name: 'Cloud Harbour',
      stages: const ['First Round', 'Kite Weather', 'Balloon Lane', 'Storm Gate', "The Admiral's Flag"],
      boss: BossSpec(
        name: StarBoss.names[0],
        sprite: StarSprites.gullwing,
        lines: const [
          Line('Admiral Gullwing', 'This is a no-fly zone! For everyone who is not a gull!'),
          Line(_juno, 'I have a parcel for you. It smells of fish.'),
          Line('Admiral Gullwing', 'Then I shall take it BY FORCE!'),
        ],
      ),
      look: const MapLook(
        ground: 11,
        patch: 10,
        path: 4,
        decor: [StarSprites.cloud, StarSprites.cloud, StarSprites.cloud],
      ),
      music: tune('star_1', seed: 12, mood: Mood.bright, bpm: 138, root: 60),
      scene: _places[0],
    ),
    WorldSpec(
      name: 'Rubble Belt',
      stages: const ['Falling Rocks', 'Drill Season', 'Narrow Load', 'The Crusher', "Pinch's Pantry"],
      boss: BossSpec(
        name: StarBoss.names[1],
        sprite: StarSprites.pinch,
        lines: const [
          Line('Big Pinch', 'I collect round things. Your ship has a round window.'),
          Line(_memo, 'It is an oval window.'),
          Line('Big Pinch', 'EVEN BETTER.'),
        ],
      ),
      look: MapLook(
        ground: 1,
        patch: 15,
        path: 14,
        decor: [StarSprites.asteroid, StarSprites.planet, StarSprites.asteroid],
      ),
      music: tune('star_2', seed: 23, mood: Mood.brave, bpm: 142, root: 55),
      scene: _places[1],
    ),
    WorldSpec(
      name: 'Coral Nebula',
      stages: const ['Pink Current', 'Lantern Fish', 'Pearl Mines', 'The Deep Glow', 'The Bell Hall'],
      boss: BossSpec(
        name: StarBoss.names[2],
        sprite: StarSprites.bell,
        lines: const [
          Line('The Humming Bell', 'Hmmm hmm hmmm. I am rehearsing.'),
          Line(_juno, 'May we pass under you? Quietly?'),
          Line('The Humming Bell', 'Only in the rests, dear. There are no rests.'),
        ],
      ),
      look: MapLook(ground: 12, patch: 1, path: 13, decor: [StarSprites.coral, StarSprites.coral, StarSprites.planet]),
      music: tune('star_3', seed: 31, mood: Mood.calm, bpm: 124, root: 62),
      scene: _places[2],
    ),
    WorldSpec(
      name: 'Frost Rings',
      stages: const ['Thin Ice', 'Icicle Row', 'Walrus Watch', 'The White Gap', 'Under the Ice'],
      boss: BossSpec(
        name: StarBoss.names[3],
        sprite: StarSprites.icebelly,
        lines: const [
          Line('Old Icebelly', 'I have been asleep for nine hundred years.'),
          Line(_juno, 'Good morning! Please sign here.'),
          Line('Old Icebelly', 'NINE HUNDRED. And ONE MORNING.'),
        ],
      ),
      look: MapLook(ground: 4, patch: 10, path: 11, decor: [StarSprites.floe, StarSprites.floe, StarSprites.planet]),
      music: tune('star_4', seed: 48, mood: Mood.icy, bpm: 130, root: 59),
      scene: _places[3],
    ),
    WorldSpec(
      name: 'Stamp Works',
      stages: const ['Conveyor', 'Loose Springs', 'Night Shift', 'Quality Control', 'The Big Press'],
      boss: BossSpec(
        name: StarBoss.names[4],
        sprite: StarSprites.stamper,
        lines: const [
          Line('The Stamper', 'FORM INCOMPLETE. YOU WILL BE STAMPED.'),
          Line(_memo, 'Finally. Somebody with standards.'),
          Line(_juno, 'Memo!'),
        ],
      ),
      look: MapLook(ground: 2, patch: 1, path: 6, decor: [StarSprites.gear, StarSprites.gear, StarSprites.gear]),
      music: tune('star_5', seed: 59, mood: Mood.sneaky, bpm: 148, root: 53),
      scene: _places[4],
    ),
    WorldSpec(
      name: 'Dead Letter Office',
      stages: const ['Unopened', 'Return to Sender', 'Wrong Address', 'The Last Drawer', 'Undeliverable'],
      boss: BossSpec(
        name: StarBoss.names[5],
        sprite: StarSprites.undeliverer,
        lines: const [
          Line(_null, 'This office is closed. It was always closed.'),
          Line(_juno, 'There is a birthday card in there from a grandmother.'),
          Line(_null, 'I KNOW. I read it every night.'),
          Line(_juno, 'Then you know it has to arrive.'),
        ],
      ),
      look: MapLook(ground: 1, patch: 2, path: 14, decor: [StarSprites.letter, StarSprites.office, StarSprites.letter]),
      music: tune('star_6', seed: 66, mood: Mood.dark, bpm: 140, root: 50),
      scene: _places[5],
    ),
  ],
);
