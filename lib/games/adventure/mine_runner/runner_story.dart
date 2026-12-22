import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_boss.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_extras.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sim.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sprites.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_tracks.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';

const _tilly = 'Tilly';
const _pip = 'Pip';

final List<SceneArt> _places = [
  SceneArt(
    sky: 1,
    ground: 15,
    glow: 15,
    horizon: 0.8,
    pieces: [const ArtPiece(RunnerSprites.prop, 50, 152, scale: 9), ArtPiece(RunnerSprites.lamp, 140, 60, scale: 3)],
  ),
  SceneArt(
    sky: 0,
    ground: 9,
    glow: 10,
    horizon: 0.78,
    pieces: [ArtPiece(RunnerSprites.mushroom, 26, 150, scale: 6), ArtPiece(RunnerSprites.mushroom, 158, 150, scale: 4)],
  ),
  const SceneArt(
    sky: 1,
    ground: 2,
    glow: 12,
    horizon: 0.78,
    pieces: [ArtPiece(RunnerSprites.crystal, 26, 150, scale: 6), ArtPiece(RunnerSprites.crystal, 156, 150, scale: 4)],
  ),
  const SceneArt(
    sky: 0,
    ground: 2,
    glow: 5,
    horizon: 0.78,
    pieces: [ArtPiece(RunnerSprites.furnace, 28, 150, scale: 6), ArtPiece(RunnerSprites.furnace, 156, 150, scale: 5)],
  ),
  const SceneArt(
    sky: 0,
    ground: 11,
    glow: 10,
    horizon: 0.78,
    pieces: [ArtPiece(RunnerSprites.reed, 22, 150, scale: 7), ArtPiece(RunnerSprites.reed, 160, 150, scale: 6)],
  ),
  SceneArt(
    sky: 1,
    ground: 3,
    glow: 5,
    horizon: 0.78,
    pieces: [ArtPiece(RunnerSprites.heart, 28, 70, scale: 5), ArtPiece(RunnerSprites.heart, 156, 54, scale: 3)],
  ),
];

/// The way takes a fixed time, so the target allows no return to a
/// checkpoint. A boss adds the time a good runner needs for it.
int _target(int index) {
  final map = RunnerMap.of(RunnerTracks.routes[index].replaceAll('Z', ''));
  final world = index ~/ 5;
  final slot = index % 5;
  final way = map.width / RunnerSim.speedOf(world, chase: slot == 2);
  return way.round() + (slot == 4 ? 50 + kRunnerPlans[world].hp * 6 : 4);
}

final CampaignSpec runnerSpec = CampaignSpec(
  hero: RunnerSprites.tilly,
  heroName: _tilly,
  secretName: 'fossils',
  stageSecrets: (3, 1),
  targets: [for (var i = 0; i < 30; i++) _target(i)],
  trialGold: runnerGold,
  trialNote: 'Gems make you faster. A bump ends it.',
  rooms: runnerRooms,
  masterEnding: runnerMasterEnding,
  bossMusic: tune('runner_boss', seed: 91, mood: Mood.brave, bpm: 172, root: 50),
  cover: SceneArt(
    sky: 1,
    ground: 15,
    glow: 15,
    horizon: 0.84,
    pieces: [
      const ArtPiece(RunnerSprites.prop, 18, 38, scale: 3),
      ArtPiece(RunnerSprites.lamp, 56, 16),
      ArtPiece(RunnerSprites.tilly, 36, 41),
      const ArtPiece(RunnerSprites.cart, 36, 43),
      const ArtPiece(RunnerSprites.pip, 58, 32),
    ],
  ),
  intro: [
    Scene(
      SceneArt(
        sky: 11,
        ground: 8,
        glow: 10,
        horizon: 0.8,
        pieces: [
          ArtPiece(RunnerSprites.mountain, 112, 154, scale: 5),
          ArtPiece(RunnerSprites.tilly, 36, 172, scale: 2),
        ],
      ),
      const [
        Line('', 'The village of Underhill lies on the lap of a mountain.'),
        Line('', 'One Monday the mountain got the hiccups. HIC! There went the bakery.'),
      ],
    ),
    Scene(
      _places[0].plus([
        ArtPiece(RunnerSprites.tilly, 62, 172, scale: 4),
        const ArtPiece(RunnerSprites.pip, 124, 130, scale: 3, bob: 4),
      ]),
      const [
        Line(_tilly, 'Someone has to run down and look. Everyone, step back!'),
        Line(_pip, 'Everyone is under the tables already.'),
        Line(_tilly, 'Then hold on to my helmet, Pip.'),
      ],
    ),
  ],
  ending: [
    Scene(
      _places[5].plus([
        ArtPiece(RunnerSprites.mountain, 112, 158, scale: 4),
        ArtPiece(RunnerSprites.tilly, 34, 172, scale: 3),
      ]),
      const [
        Line('The Mountain', 'It is not hiccups. I was knocking.'),
        Line(_tilly, 'Knocking? For a week?'),
        Line('The Mountain', 'For a hundred years. You have only just built a bakery on the door.'),
        Line(_tilly, 'And what did you want?'),
        Line('The Mountain', 'Some company. And one of those buns.'),
      ],
    ),
    Scene(
      SceneArt(
        sky: 11,
        ground: 8,
        glow: 14,
        horizon: 0.8,
        pieces: [
          ArtPiece(RunnerSprites.mountain, 116, 152, scale: 4),
          ArtPiece(RunnerSprites.tilly, 34, 172, scale: 3, bob: 2),
          const ArtPiece(RunnerSprites.pip, 62, 120, scale: 2, bob: 3),
          ArtPiece(RunnerSprites.drillbert, 160, 176),
          ArtPiece(RunnerSprites.gulp, 76, 178),
        ],
      ),
      const [
        Line('', 'The bakery now has a second window, on the inside.'),
        Line(_pip, 'Forty buns a day. By minecart.'),
        Line(_tilly, 'Hot buns, long way down... race you!'),
      ],
    ),
  ],
  modes: const [
    PostMode(
      id: 'endless',
      name: 'Endless Run',
      short: 'ENDLESS',
      text: 'Faster and faster through all depths. How far?',
      record: RecordKind.score,
    ),
  ],
  worlds: [
    _world(
      0,
      const ['Down the Ladder', 'Loose Planks', 'Something Behind', 'Rattle Rails', 'Shift Change'],
      const [
        Line('Drillbert', 'BRRRT! No running in my shaft! I run here!'),
        Line(_tilly, 'You are a drill. You go down.'),
        Line('Drillbert', 'I go EVERYWHERE!'),
      ],
      const MapLook(ground: 15, patch: 1, path: 14, decor: [RunnerSprites.prop, RunnerSprites.gem]),
      tune('runner_1', seed: 14, mood: Mood.bright, bpm: 150),
    ),
    _world(
      1,
      const ['Soft Ground', 'Blue Light', 'Spore Storm', 'The Long Stem', "Mother's Table"],
      const [
        Line('Mother Mold', 'So thin! Sit down, child, have some stew.'),
        Line(_pip, 'The stew is looking at me.'),
        Line('Mother Mold', 'NOBODY leaves my table hungry!'),
      ],
      MapLook(ground: 9, patch: 0, path: 10, decor: [RunnerSprites.mushroom, RunnerSprites.mushroom]),
      tune('runner_2', seed: 25, mood: Mood.sneaky, bpm: 144, root: 55),
    ),
    _world(
      2,
      const ['First Swing', 'Hall of Mirrors', 'Falling Light', 'Rope and Ring', 'The Clear One'],
      const [
        Line('Old Prism', 'I have grown one finger since the last ice age.'),
        Line(_tilly, 'We only want to pass.'),
        Line('Old Prism', 'You may pass at MY speed.'),
      ],
      const MapLook(ground: 12, patch: 1, path: 13, decor: [RunnerSprites.crystal, RunnerSprites.gem]),
      tune('runner_3', seed: 36, mood: Mood.icy, bpm: 146, root: 60),
    ),
    _world(
      3,
      const ['Warm Feet', 'The Bellows', 'Red Rush', 'Ash Rails', 'Coal for Dinner'],
      const [
        Line('Big Cinder', 'Who left the door open? There is a draught!'),
        Line(_tilly, 'It is forty degrees in here.'),
        Line('Big Cinder', 'I KNOW! I am FREEZING!'),
      ],
      const MapLook(ground: 2, patch: 5, path: 6, decor: [RunnerSprites.furnace, RunnerSprites.boulder]),
      tune('runner_4', seed: 41, mood: Mood.brave, bpm: 156, root: 52),
    ),
    _world(
      4,
      const ['Wet Socks', 'The Pump Room', 'High Water', 'Sunken Rails', 'Deep End'],
      const [
        Line('Gulp', "Pretty light, isn't it? Come closer. Closer."),
        Line(_pip, 'I am a canary. I was trained for this. RUN.'),
        Line('Gulp', 'Oh, dinner that jogs!'),
      ],
      const MapLook(ground: 11, patch: 0, path: 8, decor: [RunnerSprites.reed, RunnerSprites.reed]),
      tune('runner_5', seed: 58, mood: Mood.dark, bpm: 150, root: 53),
    ),
    _world(
      5,
      const ['Beat', 'Beat Beat', 'Beat Beat Beat', 'No Way Back', 'The Mountain'],
      const [
        Line('The Mountain', 'HIC. You are the first who came down here.'),
        Line(_tilly, 'You are breaking our houses!'),
        Line('The Mountain', 'And you never LISTEN. So: catch me first!'),
      ],
      MapLook(ground: 1, patch: 5, path: 3, decor: [RunnerSprites.heart, RunnerSprites.boulder]),
      tune('runner_6', seed: 67, mood: Mood.brave, bpm: 162, root: 49),
    ),
  ],
);

const List<String> _names = [
  'Copper Shaft', 'Glowcap Caves', 'Crystal Grotto', 'Furnace Deep', 'Drowned Line', 'Mountain Heart', //
];

WorldSpec _world(int i, List<String> stages, List<Line> lines, MapLook look, Track music) => WorldSpec(
  name: _names[i],
  stages: stages,
  boss: BossSpec(name: RunnerBoss.names[i], sprite: RunnerSprites.bosses[i], lines: lines),
  look: look,
  music: music,
  scene: _places[i],
);
