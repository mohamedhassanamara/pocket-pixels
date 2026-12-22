import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_boss.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_extras.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';

const _miso = 'Miso';
const _pim = 'Pim';

SceneArt _place(int sky, int ground, int glow, Sprite decor, {bool stars = true}) => SceneArt(
  sky: sky,
  ground: ground,
  glow: glow,
  horizon: 0.76,
  stars: stars,
  pieces: [ArtPiece(decor, 24, 148, scale: 4), ArtPiece(decor, 158, 148, scale: 3)],
);

final List<SceneArt> _places = [
  _place(0, 9, 11, ShadowSprites.tree),
  _place(1, 2, 11, ShadowSprites.vase, stars: false),
  _place(0, 15, 10, ShadowSprites.anchor),
  _place(0, 3, 12, ShadowSprites.candle),
  _place(1, 15, 6, ShadowSprites.cog, stars: false),
  _place(0, 2, 5, ShadowSprites.frame, stars: false),
];

/// About twice what a perfect plan needs.
const List<int> kShadowTargets = [
  110, 115, 105, 130, 110, //
  115, 115, 125, 115, 110,
  110, 115, 120, 110, 110,
  120, 120, 120, 125, 115,
  115, 130, 120, 125, 115,
  115, 135, 120, 130, 135,
];

final CampaignSpec shadowSpec = CampaignSpec(
  hero: ShadowSprites.miso,
  heroName: _miso,
  secretName: 'lost toys',
  stageSecrets: (3, 1),
  targets: kShadowTargets,
  bossMusic: tune('shadow_heist', seed: 83, mood: Mood.sneaky, bpm: 150, root: 50),
  cover: SceneArt(
    sky: 0,
    ground: 1,
    glow: 12,
    horizon: 0.8,
    stars: true,
    pieces: [
      const ArtPiece(ShadowSprites.tree, 12, 38, scale: 2),
      ArtPiece(ShadowSprites.miso, 36, 42, scale: 1.5),
      const ArtPiece(ShadowSprites.chest, 59, 40),
    ],
  ),
  intro: [
    Scene(
      _places[0].plus([
        const ArtPiece(ShadowSprites.toy, 62, 160, scale: 3),
        ArtPiece(ShadowSprites.collector, 118, 172, scale: 4),
      ]),
      const [
        Line('', 'On the night of the first frost every toy in town was gone.'),
        Line('The Collector', 'Such sticky fingers they have. With me the toys stay PERFECT.'),
      ],
    ),
    Scene(
      _places[0].plus([
        ArtPiece(ShadowSprites.miso, 56, 172, scale: 4, bob: 2),
        const ArtPiece(ShadowSprites.gosling, 126, 170, scale: 4, bob: 3),
      ]),
      const [
        Line(_pim, 'They all say it was you. Because of the mask.'),
        Line(_miso, 'It is not a mask. It is my FACE.'),
        Line(_miso, 'Come on, Pim. We steal them back. On tiptoe.'),
      ],
    ),
  ],
  ending: [
    Scene(
      _places[5].plus([
        ArtPiece(ShadowSprites.collector, 118, 172, scale: 4),
        ArtPiece(ShadowSprites.miso, 40, 172, scale: 3),
        const ArtPiece(ShadowSprites.toy, 74, 174, scale: 2),
      ]),
      const [
        Line('The Collector', 'This duck was mine. When I was four. I never wound it up.'),
        Line(_miso, 'Never? Not once?'),
        Line('The Collector', 'It might have BROKEN.'),
        Line(_miso, 'It might have quacked. Here. Turn the key.'),
      ],
    ),
    Scene(
      _places[0].plus([
        ArtPiece(ShadowSprites.miso, 40, 172, scale: 3, bob: 3),
        ArtPiece(ShadowSprites.collector, 96, 172, scale: 3, bob: 2),
        const ArtPiece(ShadowSprites.gosling, 142, 172, scale: 3, bob: 4),
        const ArtPiece(ShadowSprites.toy, 68, 182, scale: 2, bob: 2),
      ]),
      const [
        Line('', 'In the morning every toy sat on its own doorstep.'),
        Line('', "The Collector's house is a toy workshop now. Broken ones welcome."),
        Line(_miso, 'And nobody saw who did it. Shame, really.'),
      ],
    ),
  ],
  trialGold: kShadowGold,
  rooms: kShadowRooms,
  masterEnding: [
    Scene(
      _places[5].plus([
        ArtPiece(ShadowSprites.collector, 118, 172, scale: 4),
        ArtPiece(ShadowSprites.miso, 40, 172, scale: 3),
        const ArtPiece(ShadowSprites.toy, 74, 174, scale: 2),
      ]),
      const [
        Line('The Collector', 'You came back. The whole house, back to front. And nothing is MISSING.'),
        Line(_miso, 'Count again. There is one more than before.'),
        Line('The Collector', 'A rubber duck. With a note. It says: please squeeze.'),
      ],
    ),
    Scene(
      _places[0].plus([
        ArtPiece(ShadowSprites.miso, 40, 172, scale: 3, bob: 3),
        ArtPiece(ShadowSprites.collector, 96, 172, scale: 3, bob: 2),
        const ArtPiece(ShadowSprites.gosling, 142, 172, scale: 3, bob: 4),
      ]),
      const [
        Line('', 'Six houses, six new toys on six shelves. And nobody saw a thing.'),
        Line(_pim, 'You broke in everywhere just to GIVE things away?'),
        Line(_miso, 'Do not tell anyone. I have a reputation to ruin.'),
      ],
    ),
  ],
  modes: const [
    PostMode(
      id: 'ghost',
      name: 'Ghost Run',
      short: 'GHOST',
      text: 'No pebbles. Three stars for never being seen',
      record: RecordKind.stars,
      variants: [
        'Ghost Run: Garden',
        'Ghost Run: Museum',
        'Ghost Run: Harbour',
        'Ghost Run: Abbey',
        'Ghost Run: Clock Tower',
        'Ghost Run: The House',
      ],
    ),
    PostMode(
      id: 'master',
      name: 'Master Maps',
      short: 'MASTER',
      text: 'Long houses with somebody in every room',
      record: RecordKind.time,
      variants: ['The Long Night', 'Two of Each', 'Blink', 'Quiet Please', 'Every Lamp Lit', 'Perfect Dark'],
    ),
  ],
  worlds: [
    _house(
      0,
      'Moonlit Garden',
      const ['Over the Hedge', 'Rose Beds', 'The Maze Gate', 'Pond Path', 'Goose Lawn'],
      const [
        Line('Madam Goose', 'HONK! Who tramples my begonias at this hour?'),
        Line(_miso, 'Nobody. The wind. A very small wind.'),
        Line('Madam Goose', 'Goslings! In ROWS!'),
      ],
      const MapLook(ground: 9, patch: 1, path: 14, decor: [ShadowSprites.tree, ShadowSprites.bush]),
      tune('shadow_1', seed: 16, mood: Mood.sneaky, bpm: 112),
    ),
    _house(
      1,
      'Night Museum',
      const ['Side Entrance', 'Hall of Pots', 'Do Not Touch', 'The Long Gallery', 'Reading Room'],
      const [
        Line('Professor Hoot', 'I am a scholar of silence. You breathe through the nose.'),
        Line(_miso, 'Should I stop?'),
        Line('Professor Hoot', 'You just asked OUT LOUD.'),
      ],
      const MapLook(ground: 1, patch: 2, path: 11, decor: [ShadowSprites.vase, ShadowSprites.frame]),
      tune('shadow_2', seed: 27, mood: Mood.calm, bpm: 104, root: 55),
    ),
    _house(
      2,
      'Salt Harbour',
      const ['Fish Crates', 'Rope Store', 'Low Lanterns', 'Warehouse Nine', 'The Old Light'],
      const [
        Line('Old Beacon', 'Forty years I turned my head for ships. None waved.'),
        Line(_miso, 'I could wave.'),
        Line('Old Beacon', 'AHA! So you ARE there!'),
      ],
      const MapLook(ground: 15, patch: 11, path: 3, decor: [ShadowSprites.anchor, ShadowSprites.crate]),
      tune('shadow_3', seed: 38, mood: Mood.dark, bpm: 116, root: 52),
    ),
    _house(
      3,
      'Snow Abbey',
      const ['Cold Cloister', 'Candle Hall', 'Soft Slippers', 'The Cellar Stair', 'Bell Loft'],
      const [
        Line('Abbess Bell', 'One does not run in the abbey. One does not TICK either.'),
        Line(_pim, 'That was my tummy.'),
        Line('Abbess Bell', 'Then one shall hear the LARGE ring.'),
      ],
      const MapLook(ground: 3, patch: 4, path: 11, decor: [ShadowSprites.candle, ShadowSprites.candle]),
      tune('shadow_4', seed: 45, mood: Mood.icy, bpm: 108, root: 59),
    ),
    _house(
      4,
      'Clock Tower',
      const ['First Gear', 'Spring Room', 'Quarter Past', 'Behind the Dial', 'Midnight'],
      const [
        Line('Madame Tick', 'You are eleven seconds early. I had not set the floor.'),
        Line(_miso, 'I can come back later.'),
        Line('Madame Tick', 'Later is ELEVEN SECONDS from now.'),
      ],
      const MapLook(ground: 1, patch: 15, path: 6, decor: [ShadowSprites.cog, ShadowSprites.cog]),
      tune('shadow_5', seed: 51, mood: Mood.sneaky, bpm: 124, root: 53),
    ),
    _house(
      5,
      'The House',
      const ["Servants' Door", 'Hall of Portraits', 'Glass Corridor', 'The Locked Wing', 'The Collection'],
      const [
        Line('The Collector', 'Nine thousand toys, and not one fingerprint.'),
        Line(_miso, 'They were made for fingerprints.'),
        Line('The Collector', 'Out! Or I put YOU on the shelf!'),
      ],
      const MapLook(ground: 2, patch: 5, path: 7, decor: [ShadowSprites.frame, ShadowSprites.vase]),
      tune('shadow_6', seed: 64, mood: Mood.dark, root: 49),
    ),
  ],
);

WorldSpec _house(int i, String name, List<String> stages, List<Line> lines, MapLook look, Track music) => WorldSpec(
  name: name,
  stages: stages,
  boss: BossSpec(name: kHeists[i].name, sprite: ShadowSprites.bosses[i], lines: lines),
  look: look,
  music: music,
  scene: _places[i],
);
