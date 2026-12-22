import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_champion.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_driver.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sprites.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_track.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';

/// The rivals of the Master Quest, in the order of [kTempers]: faster, and
/// each better at its own thing.
const List<Temper> kMasterTempers = [
  Temper('Autopilot', pace: 1, cuts: 15, drifts: true),
  Temper('Dot', pace: 0.99, cuts: 10, drifts: true, patience: 100),
  Temper('Zip', pace: 1, cuts: 14, drifts: true, wobble: 8),
  Temper('Moss', pace: 0.995, lane: -9, cuts: 17, patience: 60),
  Temper('Bruno', pace: 0.98, shoves: true, lane: 8, patience: 60),
  Temper('Pearl', pace: 0.99, patience: 15, lane: 4),
  Temper('Champion', pace: 0.945, cuts: 14, drifts: true),
];

/// The new trick of every champion, used from the first lap on.
const List<Trick> kMasterTricks = [Trick.turnips, Trick.wave, Trick.pickles, Trick.snowballs, Trick.strobe, Trick.jets];

abstract final class RallyExtras {
  /// Stands single cones and puddles on empty straights. Two thirds of the road
  /// stay free, there is always a straight before them, and nothing stands near
  /// the line, a pad or a box.
  static void harden(RallyTrack track, int stage) {
    final rng = SeededRng(stage * 89 + 17);
    final taken = {for (final i in track.items) track.points[i.at].piece};
    final before = track.items.length;
    // Winding tracks have few long straights: there a bend may follow.
    for (final after in const ['S', 'SLRlr']) {
      var wait = 0;
      for (var i = 3; i < track.plan.length - 3; i++) {
        if (--wait > 0 || taken.contains(i)) continue;
        if (track.plan[i - 1] != 'S' || track.plan[i] != 'S' || !after.contains(track.plan[i + 1])) continue;
        wait = 3;
        taken.add(i);
        final at = track.starts[i] + 6;
        final side = (rng.nextInt(3) - 1) * 19.0;
        final p = track.points[at];
        final (x, y) = p.beside(side);
        final thing = rng.nextInt(3) == 0 ? RoadThing.puddle : RoadThing.cone;
        track.items.add(RoadItem(thing, x, y, p.angle, at, side));
      }
      if (track.items.length - before > 2) return;
    }
  }
}

const _kiki = 'Kiki';
const _gus = 'Grandpa Gus';

final List<Scene> rallyMasterEnding = [
  Scene(
    SceneArt(
      sky: 11,
      ground: 4,
      glow: 12,
      horizon: 0.74,
      pieces: [
        const ArtPiece(RallySprites.cloud, 24, 142, scale: 4),
        ArtPiece(RallySprites.baron, 126, 166, scale: 3, bob: 2),
        ArtPiece(RallySprites.kiki, 44, 172, scale: 4, bob: 3),
      ],
    ),
    const [
      Line('Baron Bolt', 'Every track the wrong way round, and still you win!'),
      Line(_kiki, 'Biscuit has always pulled a little to the left.'),
      Line('Baron Bolt', 'So now it pulls to the right?'),
      Line(_kiki, 'Now it goes straight ahead. Finally.'),
    ],
  ),
  Scene(
    SceneArt(
      sky: 11,
      ground: 8,
      glow: 10,
      horizon: 0.74,
      pieces: [
        const ArtPiece(RallySprites.tree, 24, 142, scale: 4),
        ArtPiece(RallySprites.gus, 52, 172, scale: 4, bob: 1),
        ArtPiece(RallySprites.car, 118, 178, scale: 4),
      ],
    ),
    const [
      Line(_gus, 'You did it all again? I only asked you to fetch milk.'),
      Line(_kiki, 'I have the milk. It is butter now.'),
      Line(_gus, 'Even better. Butter goes with biscuits.'),
    ],
  ),
];

/// Seconds for gold, from the lights to the flag: the best of the test drivers
/// and a twentieth more.
const List<double> rallyTrialGold = [
  104, 103.5, 106, 101, 106, //
  105, 106.5, 104, 105, 109.5,
  110.5, 109, 110.5, 108.5, 115,
  115, 114.5, 108.5, 112.5, 118.5,
  118, 111.5, 116, 116, 124,
  120.5, 115, 115.5, 118.5, 131.5,
];

// Buttons, for rules that ban them.
const int _drift = 1;
const int _turbo = 2;
const int _item = 4;

const List<ChallengeRoom> rallyRooms = [
  ChallengeRoom(
    name: 'Last lap first',
    text: 'The race starts in the last lap, and you start last. Finish third or better.',
    stage: 0,
    rule: StageRule(seconds: 45),
    from: 2,
    fast: 39,
  ),
  ChallengeRoom(
    name: 'Dry engine',
    text: 'One lap without the turbo. Third place will do.',
    stage: 1,
    rule: StageRule(banned: _turbo),
    from: 2,
    fast: 39,
  ),
  ChallengeRoom(
    name: 'Keep off the grass',
    text: 'One lap, and never leave the road.',
    stage: 2,
    rule: StageRule(most: {'grass': 0}),
    from: 2,
    fast: 40,
  ),
  ChallengeRoom(
    name: 'No sliding',
    text: 'One lap without drifting, and one hit at most.',
    stage: 3,
    rule: StageRule(banned: _drift, maxHits: 1),
    from: 2,
    fast: 39,
  ),
  ChallengeRoom(
    name: 'Tractor duel',
    text: 'Only you and Farmer Fig for two laps. Touch nothing he drops.',
    stage: 4,
    rule: StageRule(maxHits: 0),
    from: 1,
    options: {'rivals': 1},
    fast: 71,
  ),
  ChallengeRoom(
    name: 'Empty hands',
    text: 'One lap without using anything from the boxes. Second place or better.',
    stage: 5,
    rule: StageRule(banned: _item, most: {'items': 0}, least: {'passed': 4}),
    from: 2,
    fast: 40,
  ),
  ChallengeRoom(
    name: 'Nothing but first',
    text: 'One lap. Only first place counts.',
    stage: 6,
    rule: StageRule(least: {'passed': 5}),
    from: 2,
    fast: 40,
  ),
  ChallengeRoom(
    name: 'Post round',
    text: 'Collect all three postcards in one lap and still finish third or better.',
    stage: 7,
    rule: StageRule(allSecrets: true),
    from: 2,
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Follow the arrows',
    text: 'Drive over five boost pads in two laps.',
    stage: 8,
    rule: StageRule(least: {'pads': 5}),
    from: 1,
    fast: 72,
  ),
  ChallengeRoom(
    name: 'Just the wheel',
    text: 'One lap with no buttons at all.',
    stage: 11,
    rule: StageRule(banned: _drift | _turbo | _item),
    from: 2,
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Sideways',
    text: 'Slide through eight bends in one lap.',
    stage: 12,
    rule: StageRule(least: {'drifts': 8}),
    from: 2,
    fast: 41,
  ),
  ChallengeRoom(
    name: 'Clean pickle',
    text: 'Two laps against Dusty Dill without a single hit.',
    stage: 14,
    rule: StageRule(maxHits: 0),
    from: 1,
    fast: 78,
  ),
  ChallengeRoom(
    name: 'Black ice',
    text: 'One lap on ice twice as slippery, without items. Third place will do.',
    stage: 15,
    rule: StageRule(banned: _item),
    from: 2,
    options: {'grip': 0.45},
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Wrong-way street',
    text: 'Midnight Mile, mirrored. One lap, and only first place counts.',
    stage: 20,
    rule: StageRule(least: {'passed': 5}),
    mirrored: true,
    from: 2,
    fast: 43,
  ),
  ChallengeRoom(
    name: 'Full bottle',
    text: 'Use the turbo at least three times in one lap.',
    stage: 21,
    rule: StageRule(least: {'boosts': 3}),
    from: 2,
    fast: 41,
  ),
  ChallengeRoom(
    name: 'Snowball duel',
    text: 'Princess Pine with her Master tricks, alone. One lap, two hits at most.',
    stage: 19,
    rule: StageRule(maxHits: 2),
    master: true,
    from: 2,
    options: {'rivals': 1},
    fast: 43,
  ),
  ChallengeRoom(
    name: 'Rush hour, reversed',
    text: 'Master rivals, mirrored, one lap. Third place, without a hit.',
    stage: 23,
    rule: StageRule(maxHits: 0),
    master: true,
    mirrored: true,
    from: 2,
    fast: 43,
  ),
  ChallengeRoom(
    name: 'Volt unplugged',
    text: 'The last lap against a Master DJ Volt, without turbo and without items.',
    stage: 24,
    rule: StageRule(banned: _turbo | _item),
    master: true,
    from: 2,
    options: {'rivals': 1},
    fast: 46,
  ),
  ChallengeRoom(
    name: 'Thin air, no brakes',
    text: 'A whole Master race. Only first place counts.',
    stage: 26,
    rule: StageRule(least: {'passed': 5}),
    master: true,
    fast: 116,
  ),
  ChallengeRoom(
    name: 'Last biscuit',
    text: 'The last lap against a Master Baron Bolt, mirrored, with two hits at most.',
    stage: 29,
    rule: StageRule(maxHits: 2),
    master: true,
    mirrored: true,
    from: 2,
    fast: 48,
  ),
];
