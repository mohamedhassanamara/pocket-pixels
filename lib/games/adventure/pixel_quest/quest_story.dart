import 'package:pocket_pixels/games/adventure/pixel_quest/quest_extras.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';

const _dot = 'Dot';
const _moth = 'Mayor Moth';

final List<SceneArt> _places = [
  SceneArt(
    sky: 11,
    ground: 9,
    glow: 4,
    horizon: 0.7,
    pieces: [
      ArtPiece(QuestSprites.tree, 26, 136, scale: 4),
      ArtPiece(QuestSprites.tree, 160, 134, scale: 3),
      const ArtPiece(QuestSprites.flower, 92, 178, scale: 2),
      const ArtPiece(QuestSprites.cloud, 60, 40, scale: 3),
    ],
  ),
  const SceneArt(
    sky: 0,
    ground: 2,
    glow: 12,
    horizon: 0.72,
    stars: true,
    pieces: [ArtPiece(QuestSprites.gem, 24, 140, scale: 5), ArtPiece(QuestSprites.gem, 158, 138, scale: 4)],
  ),
  SceneArt(
    sky: 6,
    ground: 14,
    glow: 7,
    horizon: 0.7,
    pieces: [ArtPiece(QuestSprites.pyramid, 130, 134, scale: 6), ArtPiece(QuestSprites.palm, 26, 138, scale: 4)],
  ),
  SceneArt(
    sky: 11,
    ground: 4,
    glow: 12,
    horizon: 0.7,
    stars: true,
    pieces: [ArtPiece(QuestSprites.pine, 24, 138, scale: 5), ArtPiece(QuestSprites.pine, 158, 134, scale: 4)],
  ),
  SceneArt(
    sky: 13,
    ground: 3,
    glow: 14,
    horizon: 0.76,
    pieces: [
      const ArtPiece(QuestSprites.cloud, 40, 60, scale: 4),
      const ArtPiece(QuestSprites.cloud, 140, 40, scale: 3),
      ArtPiece(QuestSprites.gear, 92, 120, scale: 4),
    ],
  ),
  SceneArt(
    sky: 0,
    ground: 1,
    glow: 5,
    horizon: 0.74,
    stars: true,
    pieces: [ArtPiece(QuestSprites.tower, 24, 144, scale: 6), ArtPiece(QuestSprites.tower, 158, 142, scale: 5)],
  ),
];

MapLook _map(int ground, int patch, int path, List<List<String>> decor) =>
    MapLook(ground: ground, patch: patch, path: path, decor: decor);

final CampaignSpec questSpec = CampaignSpec(
  hero: QuestSprites.dot,
  heroName: _dot,
  secretName: 'star coins',
  stageSecrets: (3, 1),
  targets: const [
    95, 100, 105, 115, 85, //
    105, 110, 115, 120, 90,
    100, 110, 120, 120, 95,
    105, 115, 120, 120, 95,
    110, 120, 125, 130, 100,
    120, 125, 130, 135, 115,
  ],
  trialGold: questGold,
  rooms: questRooms,
  masterEnding: questMasterEnding,
  bossMusic: tune('quest_boss', seed: 77, mood: Mood.dark, bpm: 156, root: 52),
  cover: SceneArt(
    sky: 11,
    ground: 9,
    glow: 4,
    horizon: 0.72,
    pieces: [
      const ArtPiece(QuestSprites.cloud, 16, 14),
      const ArtPiece(QuestSprites.bell, 57, 22),
      ArtPiece(QuestSprites.tree, 10, 37, scale: 2),
      const ArtPiece(QuestSprites.dot, 34, 38, scale: 2),
      const ArtPiece(QuestSprites.coin, 52, 38),
      const ArtPiece(QuestSprites.coin, 61, 38),
    ],
  ),
  intro: [
    Scene(_places[0].plus(const [ArtPiece(QuestSprites.bell, 92, 130, scale: 4)]), const [
      Line('', 'Six bells keep the colours of the world awake.'),
      Line('', 'Every morning they ring, and the fields turn green.'),
    ]),
    Scene(
      SceneArt(
        sky: 1,
        ground: 2,
        glow: 3,
        horizon: 0.7,
        pieces: [
          ArtPiece(QuestSprites.tree, 26, 136, scale: 4),
          ArtPiece(QuestSprites.blot, 100, 120, scale: 3, bob: 3),
        ],
      ),
      const [
        Line('', 'One night a great drop of ink fell from the sky.'),
        Line('The Blot', 'Colours! So loud! I will have some peace and grey.'),
        Line('', 'It tied up the bells, and the world went pale.'),
      ],
    ),
    Scene(
      _places[0].plus([
        const ArtPiece(QuestSprites.dot, 60, 166, scale: 4, bob: 2),
        ArtPiece(QuestSprites.foes[0][1].left, 130, 130, scale: 3, bob: 4),
      ]),
      const [
        Line(_moth, 'Dot! You are the fastest fox we have.'),
        Line(_dot, 'I am the only fox you have.'),
        Line(_moth, 'Even better. Run, and ring every bell!'),
      ],
    ),
  ],
  ending: [
    Scene(
      _places[5].plus([
        ArtPiece(QuestSprites.blot, 124, 168, scale: 2),
        const ArtPiece(QuestSprites.dot, 52, 166, scale: 4),
      ]),
      const [
        Line('The Blot', 'Go on, then. Ring it. Make it all loud again.'),
        Line(_dot, 'You know, ink is a colour too.'),
        Line('The Blot', '...It is?'),
      ],
    ),
    Scene(
      _places[0].plus([
        const ArtPiece(QuestSprites.bell, 92, 110, scale: 4),
        const ArtPiece(QuestSprites.dot, 44, 166, scale: 4, bob: 3),
        ArtPiece(QuestSprites.blot, 136, 170, scale: 2, bob: 3),
      ]),
      const [
        Line('', 'The last bell rang, and the colours came home.'),
        Line('', 'The Blot stayed to paint the night sky, very quietly.'),
        Line(_moth, 'Dot, there is one more page. It is still blank...'),
      ],
    ),
  ],
  modes: const [
    PostMode(
      id: 'speed',
      name: 'Speedrun',
      short: 'RUN',
      text: 'Four stages of a world without a stop',
      record: RecordKind.time,
      variants: [
        'Speedrun: World 1',
        'Speedrun: World 2',
        'Speedrun: World 3',
        'Speedrun: World 4',
        'Speedrun: World 5',
        'Speedrun: World 6',
      ],
    ),
    PostMode(
      id: 'blank',
      name: 'The Blank Page',
      short: 'W7',
      text: 'The secret seventh world. Very hard.',
      record: RecordKind.time,
      variants: ['7-1 First Line', '7-2 Loose Letters', '7-3 Margin Walk', '7-4 Full Stop'],
    ),
  ],
  worlds: [
    WorldSpec(
      name: 'Clover Fields',
      stages: const ['Morning Dew', 'Up the Old Tree', 'Ferry Hop', 'High Hedges', "Bramblesnout's Pen"],
      boss: BossSpec(
        name: 'Sir Bramblesnout',
        sprite: QuestSprites.boar,
        lines: const [
          Line('Sir Bramblesnout', 'Halt! This bell is mine to nap under.'),
          Line(_dot, 'It is a bell. It is the worst place for a nap.'),
          Line('Sir Bramblesnout', 'Hmph! I charge first and think later!'),
        ],
      ),
      look: _map(8, 9, 14, [QuestSprites.tree, QuestSprites.flower, QuestSprites.tree]),
      music: tune('quest_1', seed: 11, mood: Mood.bright, bpm: 138, root: 60),
      scene: _places[0],
    ),
    WorldSpec(
      name: 'Glimmer Caves',
      stages: const ['Down the Shaft', 'Glow Garden', 'Echo Steps', 'The Deep Dark', "Prisma's Parlour"],
      boss: BossSpec(
        name: 'Duchess Prisma',
        sprite: QuestSprites.crab,
        lines: const [
          Line('Duchess Prisma', 'Mind the carpet, fluffy one. It is all crystal.'),
          Line(_dot, 'I only came to ring your bell.'),
          Line('Duchess Prisma', 'Guests use the door. Guests do not RING things!'),
        ],
      ),
      look: _map(2, 1, 12, const [QuestSprites.gem, QuestSprites.rock, QuestSprites.gem]),
      music: tune('quest_2', seed: 23, mood: Mood.sneaky, bpm: 112),
      scene: _places[1],
    ),
    WorldSpec(
      name: 'Sunbaked Dunes',
      stages: const ['Slow Sand', 'Ruin Runner', 'Long Shadows', 'Heat Haze', "Rollo's Bowl"],
      boss: BossSpec(
        name: 'Old Rollo',
        sprite: QuestSprites.scarab,
        lines: const [
          Line('Old Rollo', 'I have rolled this sand since before there was sand.'),
          Line(_dot, 'Then you must be tired. Have a break?'),
          Line('Old Rollo', 'A break? I will show you a break!'),
        ],
      ),
      look: _map(14, 15, 4, [QuestSprites.palm, QuestSprites.pyramid, QuestSprites.rock]),
      music: tune('quest_3', seed: 31, mood: Mood.dark, bpm: 124, root: 55),
      scene: _places[2],
    ),
    WorldSpec(
      name: 'Frostbell Peaks',
      stages: const ['First Slide', 'Blue Ledges', 'Owl Weather', 'Thin Ice', "Grandpa's Pond"],
      boss: BossSpec(
        name: 'Grandpa Rime',
        sprite: QuestSprites.walrus,
        lines: const [
          Line('Grandpa Rime', 'Eh? Speak up! All I hear is snow.'),
          Line(_dot, 'THE BELL, PLEASE!'),
          Line('Grandpa Rime', 'You want to WRESTLE? Ho ho, gladly!'),
        ],
      ),
      look: _map(4, 3, 11, [QuestSprites.pine, QuestSprites.snowman, QuestSprites.pine]),
      music: tune('quest_4', seed: 48, mood: Mood.icy, bpm: 126, root: 62),
      scene: _places[3],
    ),
    WorldSpec(
      name: 'Cloudwork Tower',
      stages: const ['Rising Air', 'Now You See It', 'Gear Garden', 'Top Floor', "Gale's Perch"],
      boss: BossSpec(
        name: 'Captain Gale',
        sprite: QuestSprites.condor,
        lines: const [
          Line('Captain Gale', 'Unscheduled fox on deck!'),
          Line(_dot, 'I will be quick. One ring and I am gone.'),
          Line('Captain Gale', 'Nobody leaves my sky without a tumble!'),
        ],
      ),
      look: _map(13, 14, 4, [QuestSprites.cloud, QuestSprites.gear, QuestSprites.cloud]),
      music: tune('quest_5', seed: 52, mood: Mood.brave, bpm: 144, root: 58),
      scene: _places[4],
    ),
    WorldSpec(
      name: 'Inkwell Castle',
      stages: const ['Wet Paint', 'The Moat', 'Quiet Halls', 'Up the Inkwell', 'The Last Bell'],
      boss: BossSpec(
        name: 'The Blot',
        sprite: QuestSprites.blot,
        lines: const [
          Line('The Blot', 'Five bells, five headaches. You are very loud.'),
          Line(_dot, 'The world wants its colours back.'),
          Line('The Blot', 'Did anyone ask what I want? Shhh. I will show you.'),
        ],
      ),
      look: _map(1, 0, 12, [QuestSprites.tower, QuestSprites.puddle, QuestSprites.tower]),
      music: tune('quest_6', seed: 66, mood: Mood.dark, bpm: 134, root: 53),
      scene: _places[5],
    ),
  ],
);
