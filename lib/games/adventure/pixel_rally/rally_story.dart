import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_champion.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_extras.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';

const _kiki = 'Kiki';
const _gus = 'Grandpa Gus';

SceneArt _place(int sky, int ground, int glow, Sprite decor, {bool stars = false}) => SceneArt(
  sky: sky,
  ground: ground,
  glow: glow,
  horizon: 0.74,
  stars: stars,
  pieces: [ArtPiece(decor, 24, 142, scale: 4), ArtPiece(decor, 158, 142, scale: 3)],
);

final List<SceneArt> _places = [
  _place(11, 8, 10, RallySprites.tree),
  _place(10, 14, 4, RallySprites.parasol),
  _place(6, 15, 7, RallySprites.cactus),
  _place(12, 4, 10, RallySprites.pine),
  _place(0, 2, 13, RallySprites.roof, stars: true),
  _place(11, 4, 12, RallySprites.cloud),
];

/// Seconds a good drive takes, with a little air.
const List<int> kRallyTargets = [
  105, 105, 108, 104, 112, //
  110, 110, 108, 108, 118,
  112, 113, 116, 114, 122,
  118, 118, 112, 116, 120,
  118, 114, 122, 122, 128,
  124, 122, 118, 120, 134,
];

final CampaignSpec rallySpec = CampaignSpec(
  hero: RallySprites.kiki,
  heroName: _kiki,
  secretName: 'postcards',
  stageSecrets: (3, 1),
  targets: kRallyTargets,
  bossMusic: tune('rally_final', seed: 88, mood: Mood.brave, bpm: 176, root: 55),
  cover: SceneArt(
    sky: 11,
    ground: 8,
    glow: 10,
    horizon: 0.62,
    pieces: [
      const ArtPiece(RallySprites.tree, 12, 28),
      const ArtPiece(RallySprites.tree, 60, 27),
      ArtPiece(RallySprites.car, 36, 42, scale: 2),
    ],
  ),
  intro: [
    Scene(
      _places[0].plus([ArtPiece(RallySprites.gus, 60, 172, scale: 4), ArtPiece(RallySprites.car, 126, 178, scale: 4)]),
      const [
        Line('', "Behind Grandpa's garage, under a sheet, stood a small tin car."),
        Line(_gus, 'Biscuit. I drove her until they laughed us off the track.'),
      ],
    ),
    Scene(
      _places[0].plus([
        ArtPiece(RallySprites.kiki, 54, 172, scale: 4, bob: 3),
        ArtPiece(RallySprites.gus, 126, 172, scale: 4),
      ]),
      const [
        Line(_kiki, 'Six cups for the Golden Spanner. Is her engine all right?'),
        Line(_gus, 'It is held together with biscuits.'),
        Line(_kiki, 'Perfect. Then we have snacks.'),
      ],
    ),
  ],
  ending: [
    Scene(
      _places[5].plus([
        ArtPiece(RallySprites.baron, 122, 166, scale: 3),
        ArtPiece(RallySprites.kiki, 40, 172, scale: 4),
      ]),
      const [
        Line('Baron Bolt', 'Beaten. By a biscuit tin.'),
        Line('Baron Bolt', 'I was the one who laughed, you know. All those years ago.'),
        Line(_kiki, 'Grandpa says it was a good joke. He still tells it.'),
        Line('Baron Bolt', 'He... he does? Would he race me again?'),
      ],
    ),
    Scene(
      _places[0].plus([
        ArtPiece(RallySprites.gus, 38, 172, scale: 3, bob: 1),
        ArtPiece(RallySprites.kiki, 90, 172, scale: 3, bob: 3),
        ArtPiece(RallySprites.baron, 144, 168, scale: 2, bob: 1),
        ArtPiece(RallySprites.car, 64, 184),
        ArtPiece(RallySprites.rocket, 122, 184),
      ]),
      const [
        Line('', 'They race every Sunday. Nobody has finished yet:'),
        Line('', 'they always stop halfway, for tea.'),
        Line(_kiki, 'Same time next week. And bring the good biscuits!'),
      ],
    ),
  ],
  modes: const [
    PostMode(
      id: 'trial',
      name: 'Time Trial',
      short: 'TRIAL',
      text: 'Alone against the ghost of your best lap',
      record: RecordKind.time,
      variants: [
        'Time Trial: Meadow',
        'Time Trial: Harbour',
        'Time Trial: Canyon',
        'Time Trial: Frost',
        'Time Trial: Neon',
        'Time Trial: Cloud',
      ],
    ),
    PostMode(
      id: 'mirror',
      name: 'Mirror Cup',
      short: 'MIRROR',
      text: 'The finals again, left and right swapped',
      record: RecordKind.time,
      variants: [
        'Mirror: Farmer Fig',
        'Mirror: Captain Coral',
        'Mirror: Dusty Dill',
        'Mirror: Princess Pine',
        'Mirror: DJ Volt',
        'Mirror: Baron Bolt',
      ],
    ),
  ],
  trialGold: rallyTrialGold,
  rooms: rallyRooms,
  masterEnding: rallyMasterEnding,
  worlds: [
    _cup(
      0,
      'Meadow Cup',
      const ['Duck Pond Loop', 'Hedge Row', 'Picnic Park', 'Windmill Way', 'Harvest Final'],
      const [
        Line('Farmer Fig', 'Slow and steady, my foot! This tractor does ninety!'),
        Line(_kiki, 'Is that a turnip on your exhaust?'),
        Line('Farmer Fig', 'It is an AIR FILTER!'),
      ],
      const MapLook(ground: 8, patch: 9, path: 2, decor: [RallySprites.tree]),
      tune('rally_1', seed: 11, mood: Mood.bright, bpm: 152, root: 60),
    ),
    _cup(
      1,
      'Harbour Cup',
      const ['Boardwalk', 'Low Tide', 'Crab Corner', 'Lighthouse Lap', 'Harbour Final'],
      const [
        Line('Captain Coral', 'Ahoy! My boat has wheels. Do not ask.'),
        Line(_kiki, 'Why does your boat have wheels?'),
        Line('Captain Coral', 'The sea was FULL.'),
      ],
      const MapLook(ground: 14, patch: 11, path: 3, decor: [RallySprites.parasol, RallySprites.shell]),
      tune('rally_2', seed: 24, mood: Mood.calm, bpm: 146),
    ),
    _cup(
      2,
      'Canyon Cup',
      const ['Red Rock Run', 'Dry River', 'Rattle Bend', 'High Noon', 'Canyon Final'],
      const [
        Line('Dusty Dill', "This canyon ain't big enough for two pickles."),
        Line(_kiki, 'I am not a pickle.'),
        Line('Dusty Dill', 'Then this will be over real quick.'),
      ],
      const MapLook(ground: 6, patch: 15, path: 1, decor: [RallySprites.cactus]),
      tune('rally_3', seed: 33, mood: Mood.sneaky, bpm: 154, root: 52),
    ),
    _cup(
      3,
      'Frost Cup',
      const ['Snowball Street', 'Frozen Lake', 'Icing Curve', 'Northern Lap', 'Winter Final'],
      const [
        Line('Princess Pine', 'I shall let you see my rear lights. They are lovely.'),
        Line(_kiki, 'You have no lights. It is a sled.'),
        Line('Princess Pine', 'How DARE you notice!'),
      ],
      const MapLook(ground: 4, patch: 10, path: 11, decor: [RallySprites.pine]),
      tune('rally_4', seed: 42, mood: Mood.icy, bpm: 150, root: 59),
    ),
    _cup(
      4,
      'Neon Cup',
      const ['Midnight Mile', 'Arcade Alley', 'Rooftop Ring', 'Rush Hour', 'Neon Final'],
      const [
        Line('DJ Volt', 'Drop the beat. Drop the bolts. Drop the kid.'),
        Line(_kiki, 'You dropped your headphones.'),
        Line('DJ Volt', 'That was part of the SHOW!'),
      ],
      const MapLook(ground: 1, patch: 2, path: 13, decor: [RallySprites.roof]),
      tune('rally_5', seed: 57, mood: Mood.dark, bpm: 160, root: 50),
    ),
    _cup(
      5,
      'Cloud Cup',
      const ['Above It All', 'Thin Air', 'Silver Lining', 'The Long Drop', 'Golden Spanner'],
      const [
        Line('Baron Bolt', 'I know that car. I laughed at that car.'),
        Line(_kiki, 'She remembers you too.'),
        Line('Baron Bolt', 'My rocket has nine hundred horses.'),
        Line(_kiki, 'Mine has a biscuit. Ready?'),
      ],
      const MapLook(ground: 11, patch: 10, path: 4, decor: [RallySprites.cloud]),
      tune('rally_6', seed: 69, mood: Mood.brave, bpm: 164),
    ),
  ],
);

WorldSpec _cup(int i, String name, List<String> stages, List<Line> lines, MapLook look, Track music) => WorldSpec(
  name: name,
  stages: stages,
  boss: BossSpec(name: kChampions[i].name, sprite: RallySprites.faces[i], lines: lines),
  look: look,
  music: music,
  scene: _places[i],
);
