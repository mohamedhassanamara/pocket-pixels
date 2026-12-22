import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_extras.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_foes.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_sprites.dart';

SceneArt _place(int i, int sky, int ground, int glow, {bool stars = false}) => SceneArt(
  sky: sky,
  ground: ground,
  glow: glow,
  horizon: 0.76,
  stars: stars,
  pieces: [ArtPiece(SagaSprites.thickets[i], 22, 150, scale: 4), ArtPiece(SagaSprites.thickets[i], 160, 148, scale: 3)],
);

final List<SceneArt> _places = [
  _place(0, 11, 8, 14),
  _place(1, 9, 10, 8),
  _place(2, 5, 15, 7),
  _place(3, 0, 2, 7, stars: true),
  _place(4, 11, 14, 4),
  _place(5, 12, 4, 13),
];

/// Every fight thought through, with some time to choose.
const List<int> kSagaTargets = [
  180, 220, 150, 200, 150, //
  150, 200, 160, 210, 160,
  150, 240, 220, 250, 200,
  260, 190, 210, 230, 240,
  180, 190, 280, 250, 170,
  220, 280, 200, 300, 180,
];

final CampaignSpec sagaSpec = CampaignSpec(
  hero: SagaSprites.olli,
  heroName: 'Tam, Lark and Olli',
  secretName: 'lost notes',
  stageSecrets: (3, 1),
  targets: kSagaTargets,
  bossMusic: tune('saga_battle', seed: 91, mood: Mood.brave, bpm: 152, root: 52),
  cover: SceneArt(
    sky: 11,
    ground: 8,
    glow: 14,
    horizon: 0.76,
    pieces: [
      ArtPiece(SagaSprites.thickets[0], 7, 38, scale: 1.5),
      const ArtPiece(SagaSprites.tam, 21, 42),
      const ArtPiece(SagaSprites.lark, 36, 44),
      const ArtPiece(SagaSprites.olli, 51, 42),
      const ArtPiece(SagaSprites.note, 64, 22),
    ],
  ),
  intro: [
    Scene(
      _places[0].plus([
        ArtPiece(SagaSprites.people[0], 60, 172, scale: 3),
        ArtPiece(SagaSprites.hush, 122, 150, scale: 3, bob: 3),
        const ArtPiece(SagaSprites.note, 90, 130, scale: 2, bob: 4),
      ]),
      const [
        Line('', 'In the Six Valleys everything sang: kettles, geese, even the mountain.'),
        Line('The Hush', 'Shhh.'),
        Line('', 'And then nothing did.'),
      ],
    ),
    Scene(
      _places[0].plus([
        const ArtPiece(SagaSprites.tam, 46, 172, scale: 3),
        const ArtPiece(SagaSprites.lark, 90, 172, scale: 3, bob: 2),
        const ArtPiece(SagaSprites.olli, 134, 172, scale: 3),
      ]),
      const [
        Line('Olli', 'I cannot bake without humming. The bread comes out SQUARE.'),
        Line('Tam', 'I have a wrench.'),
        Line('Lark', 'I have a kite. And I saw which way it went.'),
        Line('Olli', 'I have soup. That makes us an expedition.'),
      ],
    ),
  ],
  ending: [
    Scene(
      _places[5].plus([
        ArtPiece(SagaSprites.hush, 120, 172, scale: 3),
        const ArtPiece(SagaSprites.olli, 48, 172, scale: 3),
        const ArtPiece(SagaSprites.note, 84, 130, scale: 2, bob: 4),
      ]),
      const [
        Line('The Hush', 'I took them so that nobody would notice. I do not have one.'),
        Line('Olli', 'What did you practise at night, then?'),
        Line('The Hush', '...hm hmm hm?'),
        Line('Olli', 'That IS one. Do the middle bit again.'),
      ],
    ),
    Scene(
      _places[0].plus([
        const ArtPiece(SagaSprites.tam, 30, 174, scale: 2, bob: 3),
        const ArtPiece(SagaSprites.lark, 62, 174, scale: 2, bob: 2),
        const ArtPiece(SagaSprites.olli, 94, 174, scale: 2, bob: 4),
        ArtPiece(SagaSprites.hush, 138, 174, scale: 2, bob: 3),
        const ArtPiece(SagaSprites.note, 78, 120, scale: 2, bob: 5),
      ]),
      const [
        Line('', 'Now everything sings again. The kettles are a little loud, if anything.'),
        Line('', 'And in the second row, very softly, there is a new voice.'),
        Line('Tam', 'The bread is round again.'),
      ],
    ),
  ],
  trialGold: kSagaGold,
  rooms: kSagaRooms,
  masterEnding: [
    Scene(
      _places[5].plus([
        ArtPiece(SagaSprites.hush, 124, 172, scale: 3, bob: 2),
        const ArtPiece(SagaSprites.lark, 34, 172, scale: 3),
        const ArtPiece(SagaSprites.tam, 74, 172, scale: 3),
      ]),
      const [
        Line('Lark', 'You came all this way backwards just to hear us play again?'),
        Line('The Hush', 'I was in the second row. One hears so little from there.'),
        Line('Tam', 'So the whole quest was an ENCORE.'),
      ],
    ),
    Scene(
      _places[0].plus([
        const ArtPiece(SagaSprites.olli, 34, 174, scale: 3, bob: 3),
        ArtPiece(SagaSprites.hush, 90, 174, scale: 3, bob: 2),
        const ArtPiece(SagaSprites.note, 128, 128, scale: 2, bob: 5),
        const ArtPiece(SagaSprites.note, 150, 140, scale: 2, bob: 4),
      ]),
      const [
        Line('Olli', 'First row from now on. And you bring the bread.'),
        Line('The Hush', 'I made one. It is very quiet bread.'),
        Line('', 'It was a little square. They ate all of it.'),
      ],
    ),
  ],
  modes: const [
    PostMode(
      id: 'well',
      name: 'The Deep Well',
      short: 'WELL',
      text: 'Foes from all six valleys. Take soup',
      record: RecordKind.time,
      variants: ['The Deep Well: Rim', 'The Deep Well: Moss', 'The Deep Well: Dark', 'The Deep Well: Bottom'],
    ),
    PostMode(
      id: 'echo',
      name: 'The First Echo',
      short: 'ECHO',
      text: 'It has waited since the first hello',
      record: RecordKind.time,
      variants: ['The First Echo'],
    ),
  ],
  worlds: [
    _land(
      0,
      'Crumb Meadow',
      const ['Square Bread', 'The Silent Mill', 'Thistle Lane', 'Behind the Hedges', 'Sir Thistle'],
      const [
        Line('Sir Thistle', 'Halt! This lane is closed for PEACE and QUIET!'),
        Line('Lark', 'You are shouting.'),
        Line('Sir Thistle', 'I am shouting QUIETLY!'),
      ],
      const MapLook(ground: 8, patch: 9, path: 14, decor: [SagaSprites.tree, SagaSprites.note]),
      tune('saga_1', seed: 14, mood: Mood.bright, bpm: 112, root: 60),
    ),
    _land(
      1,
      'Reed Marsh',
      const ['Wet Socks', 'The Pushed Ferry', 'Among the Reeds', 'Frog Post', 'Mother Newt'],
      const [
        Line('Mother Newt', 'Four hundred children, and at last they all sleep.'),
        Line('Olli', "Ma'am, they are awake. They are just not making a sound."),
        Line('Mother Newt', 'Do NOT ruin this for me.'),
      ],
      const MapLook(ground: 9, patch: 10, path: 15, decor: [SagaSprites.tree, SagaSprites.tree]),
      tune('saga_2', seed: 22, mood: Mood.calm, bpm: 100),
    ),
    _land(
      2,
      'Ember Hills',
      const ['Warm Stones', 'The Mute Forge', 'Goat Stairs', 'Ash Garden', 'Cinderjaw'],
      const [
        Line('Cinderjaw', 'WHO STANDS ON MY LIP?'),
        Line('Tam', 'We thought you were a hill.'),
        Line('Cinderjaw', 'I AM A HILL. I USED TO PURR.'),
      ],
      const MapLook(ground: 15, patch: 6, path: 14, decor: [SagaSprites.gate, SagaSprites.chest]),
      tune('saga_3', seed: 33, mood: Mood.brave, bpm: 118, root: 55),
    ),
    _land(
      3,
      'Bolt Moor',
      const ['No Thunder', 'Sheep, Mostly', 'The Long Wire', 'Pylon Watch', 'Old Dynamo'],
      const [
        Line('Old Dynamo', 'ANTHEM NOT FOUND. PLAYING: NOTHING. PLEASE STAND.'),
        Line('Tam', 'Oh, you poor thing. Somebody lost your screws.'),
        Line('Old Dynamo', 'PLEASE STAND STILL.'),
      ],
      const MapLook(ground: 2, patch: 1, path: 3, decor: [SagaSprites.gate, SagaSprites.key]),
      tune('saga_4', seed: 47, mood: Mood.dark, bpm: 116, root: 50),
    ),
    _land(
      4,
      'Glass Coast',
      const ['Empty Shells', 'Low Tide', 'The Glass Works', 'Pearl Steps', 'Queen Brine'],
      const [
        Line('Queen Brine', 'I keep the songs in here. So that SOMEBODY visits.'),
        Line('Lark', 'You could have sent a letter.'),
        Line('Queen Brine', 'It got WET!'),
      ],
      const MapLook(ground: 14, patch: 11, path: 4, decor: [SagaSprites.chest, SagaSprites.note]),
      tune('saga_5', seed: 58, mood: Mood.calm, bpm: 108, root: 62),
    ),
    _land(
      5,
      'Hollow Sky',
      const ['Walking on Socks', 'The Yawning Choir', 'Cloud Cellar', 'The Last Bell', 'The Hush'],
      const [Line('The Hush', 'Shhh. You will wake it.'), Line('Olli', 'Wake what?'), Line('The Hush', 'Everything.')],
      const MapLook(ground: 11, patch: 4, path: 12, decor: [SagaSprites.note, SagaSprites.note]),
      tune('saga_6', seed: 66, mood: Mood.icy, bpm: 110, root: 59),
    ),
  ],
);

WorldSpec _land(int i, String name, List<String> stages, List<Line> lines, MapLook look, Track music) => WorldSpec(
  name: name,
  stages: stages,
  boss: BossSpec(name: kSagaBosses[i].name, sprite: SagaSprites.bosses[i], lines: lines),
  look: look,
  music: music,
  scene: _places[i],
);
