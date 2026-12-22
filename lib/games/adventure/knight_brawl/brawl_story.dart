import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_boss.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_extras.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';

const _pom = 'Sir Pom';
const _petra = 'Petra';
const _duke = 'Duke Vinegar';

final List<SceneArt> _places = [
  SceneArt(
    sky: 11,
    ground: 14,
    glow: 10,
    horizon: 0.74,
    pieces: [ArtPiece(BrawlSprites.house, 32, 146, scale: 6), ArtPiece(BrawlSprites.stall, 150, 144, scale: 4)],
  ),
  SceneArt(
    sky: 10,
    ground: 15,
    glow: 4,
    horizon: 0.74,
    pieces: [const ArtPiece(BrawlSprites.ship, 50, 142, scale: 6), ArtPiece(BrawlSprites.net, 156, 144, scale: 4)],
  ),
  SceneArt(
    sky: 9,
    ground: 15,
    glow: 8,
    horizon: 0.74,
    pieces: [ArtPiece(BrawlSprites.tree, 26, 146, scale: 7), ArtPiece(BrawlSprites.tree, 160, 142, scale: 5)],
  ),
  SceneArt(
    sky: 12,
    ground: 4,
    glow: 10,
    horizon: 0.74,
    pieces: [ArtPiece(BrawlSprites.pine, 26, 146, scale: 6), ArtPiece(BrawlSprites.pine, 158, 142, scale: 5)],
  ),
  SceneArt(
    sky: 1,
    ground: 6,
    glow: 13,
    horizon: 0.74,
    stars: true,
    pieces: [ArtPiece(BrawlSprites.tent, 36, 146, scale: 6), ArtPiece(BrawlSprites.ring, 158, 144, scale: 5)],
  ),
  SceneArt(
    sky: 0,
    ground: 3,
    glow: 5,
    horizon: 0.74,
    stars: true,
    pieces: [ArtPiece(BrawlSprites.tower, 28, 146, scale: 7), ArtPiece(BrawlSprites.tower, 160, 146, scale: 6)],
  ),
];

BossSpec _boss(int i, List<Line> lines) =>
    BossSpec(name: BrawlBoss.names[i], sprite: BrawlSprites.bossBusts[i], lines: lines);

final CampaignSpec brawlSpec = CampaignSpec(
  hero: BrawlSprites.pomBust,
  heroName: _pom,
  secretName: 'recipe pages',
  stageSecrets: (3, 1),
  targets: const [
    150, 145, 160, 160, 105, //
    215, 200, 215, 195, 165,
    175, 165, 160, 160, 140,
    225, 215, 255, 215, 180,
    235, 185, 225, 235, 195,
    290, 255, 300, 300, 200,
  ],
  bossMusic: tune('brawl_boss', seed: 88, mood: Mood.brave, bpm: 156, root: 48),
  cover: SceneArt(
    sky: 11,
    ground: 14,
    glow: 6,
    horizon: 0.8,
    pieces: [
      ArtPiece(BrawlSprites.house, 13, 39, scale: 2),
      ArtPiece(BrawlSprites.pomBust, 34, 46, scale: 2),
      const ArtPiece(BrawlSprites.meal, 60, 44),
    ],
  ),
  intro: [
    Scene(_places[0].plus([const ArtPiece(BrawlSprites.meal, 94, 168, scale: 5)]), const [
      Line('', 'Once a year all of Dapple Town shares one enormous stew.'),
      Line('', 'This year the pot was empty and the recipe was gone.'),
    ]),
    Scene(
      _places[0].plus([
        ArtPiece(BrawlSprites.pomBust, 56, 168, scale: 4, bob: 2),
        ArtPiece(BrawlSprites.petraBust, 124, 168, scale: 4, bob: 2),
      ]),
      const [
        Line(_petra, 'Vinegar took it. Every page. And the big spoon.'),
        Line(_pom, 'Not the BIG spoon.'),
        Line(_petra, 'You are the only knight we have, Pom.'),
        Line(_pom, 'I am the only knight who came for the stew.'),
      ],
    ),
    Scene(_places[5].plus([ArtPiece(BrawlSprites.bossBusts[5], 92, 166, scale: 6, bob: 2)]), const [
      Line(_duke, 'If I may not season it, NOBODY eats it!'),
    ]),
  ],
  ending: [
    Scene(
      _places[5].plus([
        ArtPiece(BrawlSprites.bossBusts[5], 124, 166, scale: 4),
        ArtPiece(BrawlSprites.pomBust, 52, 168, scale: 4),
      ]),
      const [
        Line(_duke, 'They always said: "Less vinegar, Vinegar." It hurts, you know.'),
        Line(_pom, 'Page thirty. "A dash of vinegar, or it is no good at all."'),
        Line(_duke, '...It says that? It SAYS that?'),
      ],
    ),
    Scene(
      _places[0].plus([
        ArtPiece(BrawlSprites.pomBust, 34, 168, scale: 3, bob: 3),
        const ArtPiece(BrawlSprites.meal, 88, 168, scale: 5),
        ArtPiece(BrawlSprites.bossBusts[5], 144, 168, scale: 3, bob: 2),
      ]),
      const [
        Line('', 'Everybody came, even the ones Pom had thrown into things.'),
        Line(_petra, 'Next year I am coming along. I have a hammer.'),
        Line('', 'Petra is ready to fight. Tap the picture in the corner to switch.'),
      ],
    ),
  ],
  trialGold: kBrawlGold,
  rooms: kBrawlRooms,
  masterEnding: [
    Scene(
      _places[0].plus([
        ArtPiece(BrawlSprites.pomBust, 34, 168, scale: 3, bob: 2),
        const ArtPiece(BrawlSprites.meal, 88, 168, scale: 5),
        ArtPiece(BrawlSprites.petraBust, 144, 168, scale: 3, bob: 2),
      ]),
      const [
        Line(_petra, 'You beat them all again. The recipe was never gone this time.'),
        Line(_pom, 'I know. But the walk makes you so hungry.'),
        Line('', 'They set out a second pot. It was, on balance, the right decision.'),
      ],
    ),
    Scene(
      _places[5].plus([
        ArtPiece(BrawlSprites.bossBusts[5], 60, 168, scale: 4, bob: 2),
        ArtPiece(BrawlSprites.bossBusts[0], 134, 168, scale: 3, bob: 2),
      ]),
      const [
        Line(_duke, 'He threw me into the same table. Twice. We are friends now.'),
        Line('Baron Bun', 'Does he know you still have the big spoon?'),
        Line(_duke, 'Shh. I am giving it to him for his birthday.'),
      ],
    ),
  ],
  modes: const [
    PostMode(
      id: 'survival',
      name: 'Survival',
      short: 'SURV',
      text: 'Round after round until the hearts are gone',
      record: RecordKind.score,
    ),
  ],
  worlds: [
    WorldSpec(
      name: 'Market Town',
      stages: const ['Cobble Lane', 'Cheese Row', 'Pan Alley', 'The Long Queue', "The Baron's Bakery"],
      boss: _boss(0, const [
        Line('Baron Bun', 'You there! That is my street, my bread and my crumbs!'),
        Line(_pom, 'I only want the page under your hat.'),
        Line('Baron Bun', 'It is not a hat. It is BRIOCHE.'),
      ]),
      look: MapLook(ground: 14, patch: 8, path: 4, decor: [BrawlSprites.house, BrawlSprites.stall, BrawlSprites.house]),
      music: tune('brawl_1', seed: 16, mood: Mood.bright, bpm: 132, root: 58),
      scene: _places[0],
    ),
    WorldSpec(
      name: 'Kipper Docks',
      stages: const ['Wet Planks', 'Gull Watch', 'Barrel Yard', 'The Fish Hall', "The Captain's Deck"],
      boss: _boss(1, const [
        Line('Captain Kipper', 'Two rules on my ship. No knights. No soup.'),
        Line(_pom, 'It is a stew.'),
        Line('Captain Kipper', 'THREE rules on my ship!'),
      ]),
      look: MapLook(ground: 11, patch: 10, path: 15, decor: [BrawlSprites.net, BrawlSprites.barrel, BrawlSprites.net]),
      music: tune('brawl_2', seed: 25, mood: Mood.sneaky, bpm: 128, root: 55),
      scene: _places[1],
    ),
    WorldSpec(
      name: 'Whisper Wood',
      stages: const ['Frog Path', 'Mushroom Ring', 'Hare Raising', 'Under the Roots', "Mossback's Den"],
      boss: _boss(2, const [
        Line('Old Mossback', 'Little pot man. You step on my toes.'),
        Line(_pom, 'Sorry. Which ones are they?'),
        Line('Old Mossback', 'All this. All this is toes.'),
      ]),
      look: MapLook(
        ground: 9,
        patch: 8,
        path: 15,
        decor: [BrawlSprites.tree, BrawlSprites.toadstool, BrawlSprites.tree],
      ),
      music: tune('brawl_3', seed: 34, mood: Mood.calm, bpm: 124, root: 60),
      scene: _places[2],
    ),
    WorldSpec(
      name: 'Frostbite Pass',
      stages: const ['Slippery Steps', 'Penguin Crossing', 'Snowed In', 'The Thin Bridge', 'The Cold Peak'],
      boss: _boss(3, const [
        Line('Big Frosta', 'Frosta keep paper cold. Paper stay fresh.'),
        Line(_pom, 'That is... actually quite thoughtful.'),
        Line('Big Frosta', 'Frosta also throw knight.'),
      ]),
      look: MapLook(ground: 4, patch: 10, path: 12, decor: [BrawlSprites.pine, BrawlSprites.pine, BrawlSprites.pine]),
      music: tune('brawl_4', seed: 47, mood: Mood.icy, bpm: 126),
      scene: _places[3],
    ),
    WorldSpec(
      name: "Rondo's Big Top",
      stages: const ['Ticket Booth', 'Clown Parking', 'Rings of Fire', 'Behind the Curtain', 'The Main Ring'],
      boss: _boss(4, const [
        Line('Ringmaster Rondo', 'Ladies! Gentlemen! A knight who will be FLUNG!'),
        Line(_pom, 'There is nobody here.'),
        Line('Ringmaster Rondo', 'The show always goes on!'),
      ]),
      look: MapLook(ground: 6, patch: 5, path: 7, decor: [BrawlSprites.tent, BrawlSprites.ring, BrawlSprites.tent]),
      music: tune('brawl_5', seed: 52, mood: Mood.bright, bpm: 146, root: 53),
      scene: _places[4],
    ),
    WorldSpec(
      name: 'Castle Vinegar',
      stages: const ['The Drawbridge', 'Pike Hall', 'Sour Cellar', 'The Grand Stairs', 'The High Table'],
      boss: _boss(5, const [
        Line(_duke, 'So this is the knight who ate my army.'),
        Line(_pom, 'I threw them. Eating comes later.'),
        Line(_duke, 'You will never know how it TASTES!'),
      ]),
      look: MapLook(ground: 2, patch: 1, path: 5, decor: [BrawlSprites.tower, BrawlSprites.banner, BrawlSprites.tower]),
      music: tune('brawl_6', seed: 69, mood: Mood.dark, bpm: 138, root: 50),
      scene: _places[5],
    ),
  ],
);
