import 'package:pocket_pixels/games/adventure/hollow_blade/blade_extras.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';

const _wren = 'Wren';
const _bram = 'Bram';
const _echo = 'The blade';

final List<SceneArt> _places = [
  SceneArt(
    sky: 9,
    ground: 15,
    glow: 8,
    horizon: 0.72,
    pieces: [ArtPiece(BladeSprites.oak, 24, 140, scale: 5), ArtPiece(BladeSprites.oak, 160, 136, scale: 4)],
  ),
  const SceneArt(
    sky: 15,
    ground: 14,
    glow: 6,
    horizon: 0.72,
    pieces: [ArtPiece(BladeSprites.boulder, 26, 144, scale: 5), ArtPiece(BladeSprites.boulder, 154, 140, scale: 4)],
  ),
  const SceneArt(
    sky: 11,
    ground: 10,
    glow: 4,
    horizon: 0.7,
    pieces: [ArtPiece(BladeSprites.reed, 22, 144, scale: 5), ArtPiece(BladeSprites.reed, 160, 138, scale: 4)],
  ),
  const SceneArt(
    sky: 1,
    ground: 2,
    glow: 12,
    horizon: 0.74,
    stars: true,
    pieces: [ArtPiece(BladeSprites.books, 22, 142, scale: 5), ArtPiece(BladeSprites.books, 160, 142, scale: 5)],
  ),
  const SceneArt(
    sky: 12,
    ground: 3,
    glow: 4,
    horizon: 0.74,
    pieces: [ArtPiece(BladeSprites.vaneSmall, 24, 142, scale: 5), ArtPiece(BladeSprites.vaneSmall, 158, 138, scale: 4)],
  ),
  SceneArt(
    sky: 0,
    ground: 1,
    glow: 5,
    horizon: 0.74,
    stars: true,
    pieces: [ArtPiece(BladeSprites.keep, 24, 144, scale: 5), ArtPiece(BladeSprites.keep, 158, 144, scale: 5)],
  ),
];

final CampaignSpec bladeSpec = CampaignSpec(
  hero: BladeSprites.wren,
  heroName: _wren,
  secretName: 'echo shards',
  stageSecrets: (3, 1),
  targets: const [
    110, 120, 125, 130, 110, //
    120, 125, 130, 130, 120,
    130, 130, 135, 140, 120,
    130, 135, 140, 145, 130,
    135, 140, 145, 150, 130,
    140, 145, 150, 155, 150,
  ],
  bossMusic: tune('blade_boss', seed: 91, mood: Mood.brave, bpm: 152, root: 50),
  cover: SceneArt(
    sky: 1,
    ground: 9,
    glow: 12,
    horizon: 0.7,
    stars: true,
    pieces: [
      ArtPiece(BladeSprites.keep, 56, 35, scale: 3),
      ArtPiece(BladeSprites.oak, 8, 36, scale: 2),
      ArtPiece(BladeSprites.wren, 28, 45, scale: 2),
      const ArtPiece(BladeSprites.shard, 43, 24),
    ],
  ),
  intro: [
    Scene(_places[0], const [
      Line('', 'Six keeps once sang to each other across the valley.'),
      Line('', 'Then someone took their echoes, and all went quiet.'),
    ]),
    Scene(
      _places[0].plus([
        ArtPiece(BladeSprites.wren, 60, 168, scale: 4, bob: 2),
        ArtPiece(BladeSprites.beasts[1][2], 126, 166, scale: 4),
      ]),
      const [
        Line(_bram, 'That sword of yours is hollow, Wren. Glass all through.'),
        Line(_wren, 'Listen, though. It hums when I hold it.'),
        Line(_echo, 'Hello. I am what is left of the song.'),
        Line(_wren, '...It also talks.'),
      ],
    ),
    Scene(_places[5].plus([ArtPiece(BladeSprites.king, 92, 150, scale: 4, bob: 2)]), const [
      Line('', 'Deep in the last keep a king without a face was counting echoes.'),
      Line(_echo, 'Find the shards. Fill me. Then we will go and ask him why.'),
    ]),
  ],
  ending: [
    Scene(
      _places[5].plus([
        ArtPiece(BladeSprites.king, 126, 166, scale: 3),
        ArtPiece(BladeSprites.wren, 50, 168, scale: 4),
      ]),
      const [
        Line('The Hollow King', 'I only wanted to hear somebody. It was so empty here.'),
        Line(_wren, 'You could have come to dinner.'),
        Line('The Hollow King', 'Nobody asked.'),
      ],
    ),
    Scene(
      _places[0].plus([
        ArtPiece(BladeSprites.wren, 40, 168, scale: 4, bob: 3),
        ArtPiece(BladeSprites.beasts[1][2], 86, 166, scale: 3, bob: 2),
        ArtPiece(BladeSprites.king, 138, 170, scale: 2, bob: 2),
      ]),
      const [
        Line('', 'The blade rang once, and six keeps answered.'),
        Line(_bram, 'More soup, your majesty?'),
        Line(_echo, 'Full at last. Shall we meet the six of them again, all in a row?'),
      ],
    ),
  ],
  trialGold: kBladeGold,
  rooms: kBladeRooms,
  masterEnding: [
    Scene(
      _places[5].plus([
        ArtPiece(BladeSprites.king, 126, 166, scale: 3),
        ArtPiece(BladeSprites.wren, 50, 168, scale: 4),
      ]),
      const [
        Line('The Hollow King', 'You came back. And you came in by the wrong side.'),
        Line(_wren, 'The whole valley was the wrong way round.'),
        Line(_echo, 'That was me. I wanted to see the backs of things.'),
      ],
    ),
    Scene(
      _places[0].plus([
        ArtPiece(BladeSprites.wren, 40, 168, scale: 4, bob: 3),
        ArtPiece(BladeSprites.beasts[1][2], 86, 166, scale: 3, bob: 2),
        ArtPiece(BladeSprites.king, 138, 170, scale: 2, bob: 2),
      ]),
      const [
        Line('', 'All six keepers came to supper. Gloom brought a book, Grumm brought his gate.'),
        Line(_bram, 'We need more chairs. And a bigger pot.'),
        Line(_echo, 'Hear that? Spoons, gossip, somebody humming. My favourite song.'),
      ],
    ),
  ],
  modes: const [
    PostMode(
      id: 'rush',
      name: 'Boss Rush',
      short: 'RUSH',
      text: 'All six keepers in a row, one rest at the start',
      record: RecordKind.time,
    ),
  ],
  worlds: [
    WorldSpec(
      name: 'Mosswood Keep',
      stages: const ['Green Gate', 'Root Cellar', 'Hall of Leaves', 'The Old Ferry', "Thornroot's Bed"],
      boss: BossSpec(
        name: 'Mother Thornroot',
        sprite: BladeSprites.thornroot,
        lines: const [
          Line('Mother Thornroot', 'Tread softly. My little ones are asleep.'),
          Line(_wren, 'They threw seeds at me. All the way here.'),
          Line('Mother Thornroot', 'So they like you! Come, let me prune you a bit.'),
        ],
      ),
      look: MapLook(ground: 9, patch: 8, path: 14, decor: [BladeSprites.oak, BladeSprites.oak, BladeSprites.keep]),
      music: tune('blade_1', seed: 14, mood: Mood.calm, bpm: 108, root: 60),
      scene: _places[0],
    ),
    WorldSpec(
      name: 'Quarry Hall',
      stages: const ['Loose Stones', 'Two Plates', 'Short Fuse', 'The Long Dig', "Grumm's Gate"],
      boss: BossSpec(
        name: 'Gatekeeper Grumm',
        sprite: BladeSprites.grumm,
        lines: const [
          Line('Gatekeeper Grumm', 'GATE. CLOSED.'),
          Line(_wren, 'I made a new gate. With bombs.'),
          Line('Gatekeeper Grumm', '...GRUMM. ANGRY.'),
        ],
      ),
      look: MapLook(
        ground: 14,
        patch: 15,
        path: 4,
        decor: [BladeSprites.boulder, BladeSprites.keep, BladeSprites.boulder],
      ),
      music: tune('blade_2', seed: 27, mood: Mood.brave, bpm: 116, root: 52),
      scene: _places[1],
    ),
    WorldSpec(
      name: 'Sunken Cistern',
      stages: const ['Wet Feet', 'Hook and Line', 'The Third Pump', 'Deep Water', 'The Coil'],
      boss: BossSpec(
        name: 'The Tidecoil',
        sprite: BladeSprites.tidecoil,
        lines: const [
          Line('The Tidecoil', 'Drip. Drip. Can you hear it? I count every drop.'),
          Line(_wren, 'Have you tried fixing the pipe?'),
          Line('The Tidecoil', 'And lose COUNT?'),
        ],
      ),
      look: const MapLook(
        ground: 10,
        patch: 11,
        path: 14,
        decor: [BladeSprites.reed, BladeSprites.boulder, BladeSprites.reed],
      ),
      music: tune('blade_3', seed: 35, mood: Mood.icy, bpm: 104),
      scene: _places[2],
    ),
    WorldSpec(
      name: 'The Dim Library',
      stages: const ['Lights Out', 'Four Torches', 'Overdue Books', 'The Quiet Wing', 'Reading Room'],
      boss: BossSpec(
        name: 'Madame Gloom',
        sprite: BladeSprites.gloom,
        lines: const [
          Line('Madame Gloom', 'SHHH.'),
          Line(_wren, 'Sorry.'),
          Line('Madame Gloom', 'You are three hundred years late with that sword.'),
          Line(_echo, 'She is right. I was a library sword.'),
        ],
      ),
      look: const MapLook(
        ground: 2,
        patch: 1,
        path: 12,
        decor: [BladeSprites.books, BladeSprites.grave, BladeSprites.books],
      ),
      music: tune('blade_4', seed: 44, mood: Mood.sneaky, bpm: 100, root: 55),
      scene: _places[3],
    ),
    WorldSpec(
      name: 'Windvane Spire',
      stages: const ['Light Boots', 'Missing Floors', 'Turning Hall', 'Above the Clouds', 'The Weathercock'],
      boss: BossSpec(
        name: 'Sir Weathervane',
        sprite: BladeSprites.vane,
        lines: const [
          Line('Sir Weathervane', 'North! No, west! Stand still, will you?'),
          Line(_wren, 'I am standing still. You are spinning.'),
          Line('Sir Weathervane', 'A knight never spins! He TURNS!'),
        ],
      ),
      look: MapLook(
        ground: 12,
        patch: 4,
        path: 14,
        decor: [BladeSprites.vaneSmall, BladeSprites.keep, BladeSprites.vaneSmall],
      ),
      music: tune('blade_5', seed: 58, mood: Mood.bright, bpm: 128, root: 62),
      scene: _places[4],
    ),
    WorldSpec(
      name: 'The Hollow Throne',
      stages: const ['Empty Armour', 'Lit from Within', 'All Six Tools', 'The Last Stairs', 'The Hollow King'],
      boss: BossSpec(
        name: 'The Hollow King',
        sprite: BladeSprites.king,
        lines: const [
          Line('The Hollow King', 'Do you know how quiet it is, being king of nothing?'),
          Line(_echo, 'He has my other half. I can hear it.'),
          Line(_wren, 'Give the echoes back. Please.'),
          Line('The Hollow King', 'Then who would answer me?'),
        ],
      ),
      look: MapLook(ground: 1, patch: 0, path: 5, decor: [BladeSprites.keep, BladeSprites.grave, BladeSprites.grave]),
      music: tune('blade_6', seed: 63, mood: Mood.dark, bpm: 122, root: 50),
      scene: _places[5],
    ),
  ],
);
