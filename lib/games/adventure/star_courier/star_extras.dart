import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_boss.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sprites.dart';

/// What a creature gains in the Master Quest.
class FoeUpgrade {
  const FoeUpgrade({this.speed = 1, this.strength = 1, this.wait = 1, this.shots = 0});

  static const none = FoeUpgrade();

  final double speed;
  final double strength;

  /// Share of the usual pause before a shot.
  final double wait;

  /// More shots at a time; for a weaver, a second one.
  final int shots;
}

const Map<FoeKind, FoeUpgrade> kFoeUpgrades = {
  FoeKind.dart: FoeUpgrade(speed: 1.2, strength: 1.25),
  FoeKind.weave: FoeUpgrade(speed: 1.1, strength: 1.3, wait: 0.75, shots: 1),
  FoeKind.swoop: FoeUpgrade(speed: 1.2, strength: 1.25),
  FoeKind.turret: FoeUpgrade(strength: 1.3, wait: 0.75),
  FoeKind.ring: FoeUpgrade(strength: 1.2, wait: 0.8, shots: 2),
  FoeKind.bomber: FoeUpgrade(speed: 1.15, strength: 1.2, wait: 0.8),
  FoeKind.seeker: FoeUpgrade(speed: 1.15, strength: 1.3),
  FoeKind.mine: FoeUpgrade(strength: 1.2, wait: 0.75, shots: 2),
};

/// The new trick of every boss, used in both phases.
const List<StarAttack> kMasterAttacks = [
  StarAttack.flock,
  StarAttack.pincer,
  StarAttack.echo,
  StarAttack.shards,
  StarAttack.stamp,
  StarAttack.returned,
];

abstract final class StarExtras {
  /// How much faster shots fly in the Master Quest.
  static const double pace = 1.1;

  /// Puts rocks, mines and single walls into empty rows of a route. A wall only
  /// goes where the rows around it are free of walls and parcels, so the way
  /// through stays.
  static void harden(List<(String, int)> rows, int stage) {
    final rng = SeededRng(stage * 97 + 41);
    bool has(int i, String glyphs) => i >= 0 && i < rows.length && rows[i].$1.split('').any(glyphs.contains);
    var wait = 6;
    for (var i = 0; i < rows.length; i++) {
      final (cells, before) = rows[i];
      if (--wait > 0 || cells != '.........') continue;
      if ([for (var k = -2; k <= 2; k++) i + k].any((k) => has(k, 'P|MZ'))) continue;
      wait = 5 + rng.nextInt(3);
      final row = cells.split('');
      final at = rng.nextInt(9);
      switch (rng.nextInt(3)) {
        case 0:
          row[at] = 'o';
          row[(at + 4) % 9] = 'o';
        case 1:
          row[at] = '!';
        case _:
          row[at] = has(i - 1, '#') || has(i + 1, '#') ? 'o' : '#';
      }
      rows[i] = (row.join(), before);
    }
  }
}

const _juno = 'Juno';
const _memo = 'Memo';

final List<Scene> starMasterEnding = [
  Scene(
    SceneArt(
      sky: 0,
      ground: 1,
      glow: 2,
      horizon: 0.78,
      stars: true,
      pieces: [
        ArtPiece(StarSprites.office, 28, 148, scale: 5),
        ArtPiece(StarSprites.undeliverer, 124, 150, scale: 3, bob: 2),
        ArtPiece(StarSprites.juno, 60, 172, scale: 4),
      ],
    ),
    const [
      Line('The Undeliverer', 'You flew the whole round backwards. Left was right!'),
      Line(_juno, 'The map was upside down. I thought it was a hard day.'),
      Line('The Undeliverer', 'I wrote you a letter. My first. I did not keep it.'),
    ],
  ),
  Scene(
    SceneArt(
      sky: 11,
      ground: 4,
      glow: 10,
      horizon: 0.78,
      pieces: [
        const ArtPiece(StarSprites.cloud, 40, 70, scale: 4),
        ArtPiece(StarSprites.juno, 44, 170, scale: 4, bob: 2),
        ArtPiece(StarSprites.memo, 96, 170, scale: 4, bob: 2),
        const ArtPiece(StarSprites.letter, 146, 120, scale: 4, bob: 4),
      ],
    ),
    const [
      Line('', 'It said: "Dear Juno, how are you? I am a sorter now. Bye."'),
      Line(_memo, 'No stamp. No form. No full address.'),
      Line(_juno, 'And it got here anyway. Best letter I ever had.'),
      Line(_memo, 'I have filed it under "keep".'),
    ],
  ),
];

/// Seconds for gold. The route comes down at a set pace, so what a pilot can
/// win is the captain or the boss, and not leaving anybody behind at the end.
const List<double> starTrialGold = [
  124, 117.5, 117, 117, 77.5, //
  127, 119.5, 120.5, 120, 84.5,
  126, 127, 125, 119.5, 89,
  126, 124, 122, 133, 98.5,
  124, 128.5, 121.5, 124, 96,
  125.5, 124, 124.5, 137, 103.5,
];

/// The bomb button.
const int _bomb = 1;

const List<ChallengeRoom> starRooms = [
  ChallengeRoom(
    name: 'Clean windscreen',
    text: 'Fly to the checkpoint without a scratch.',
    stage: 0,
    rule: StageRule(maxHits: 0),
    options: {'to': 1},
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Bombs stay at home',
    text: 'From the captain to the end of the route: no bombs, one hit at most.',
    stage: 1,
    rule: StageRule(banned: _bomb, maxHits: 1),
    from: 2,
    fast: 55,
  ),
  ChallengeRoom(
    name: 'Chain letter',
    text: 'Reach a chain of 36 before the checkpoint. Star bits count for two.',
    stage: 2,
    rule: StageRule(least: {'chain': 36}),
    options: {'to': 1},
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Broken gun',
    text: 'The gun is at the repair shop. Reach the checkpoint, with one hit at most.',
    stage: 3,
    rule: StageRule(maxHits: 1, banned: _bomb),
    options: {'to': 1, 'quiet': 1},
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Fish for one',
    text: 'Beat Admiral Gullwing with one heart and no bombs.',
    stage: 4,
    rule: StageRule(maxHits: 0, banned: _bomb),
    from: 2,
    options: {'hearts': 1},
    fast: 47,
  ),
  ChallengeRoom(
    name: 'Rubble service',
    text: 'Shoot 36 rocks before the checkpoint.',
    stage: 5,
    rule: StageRule(least: {'rocks': 36}),
    options: {'to': 1},
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Round and tidy',
    text: 'Find the parcel and beat Big Pinch in one go, with two hits at most.',
    stage: 9,
    rule: StageRule(allSecrets: true, maxHits: 2),
    fast: 90,
  ),
  ChallengeRoom(
    name: 'Nobody gets by',
    text: 'Let three creatures slip past at most, up to the checkpoint.',
    stage: 10,
    rule: StageRule(maxFalls: 0, most: {'missed': 3}),
    options: {'to': 1},
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Pink post',
    text: 'All three lost parcels in a single flight.',
    stage: 11,
    rule: StageRule(allSecrets: true),
    fast: 140,
  ),
  ChallengeRoom(
    name: 'Thin light',
    text: 'Beat The Humming Bell with the weak laser. Touch no capsules.',
    stage: 14,
    rule: StageRule(most: {'capsules': 0}),
    from: 2,
    options: {'weapon': 1, 'power': 1},
    fast: 72,
  ),
  ChallengeRoom(
    name: 'Wrong way round',
    text: 'The mirrored ice route, up to the checkpoint. Two hits at most.',
    stage: 16,
    rule: StageRule(maxHits: 2),
    mirrored: true,
    options: {'to': 1},
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Express captain',
    text: 'The captain has to be gone in 18 seconds.',
    stage: 17,
    rule: StageRule(seconds: 18),
    from: 2,
    options: {'to': 2, 'power': 3},
    fast: 15,
  ),
  ChallengeRoom(
    name: 'Do not wake him',
    text: 'Beat Old Icebelly without being hit.',
    stage: 19,
    rule: StageRule(maxHits: 0),
    from: 2,
    options: {'power': 3},
    fast: 60,
  ),
  ChallengeRoom(
    name: 'Silent night shift',
    text: 'No gun, no bombs, harder creatures. Reach the checkpoint with two hits at most.',
    stage: 22,
    rule: StageRule(maxHits: 2, banned: _bomb),
    master: true,
    options: {'to': 1, 'quiet': 1},
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Captain, mirrored',
    text: 'A Master captain, left and right swapped. Not one hit.',
    stage: 23,
    rule: StageRule(maxHits: 0),
    master: true,
    mirrored: true,
    from: 2,
    options: {'to': 2},
    fast: 21,
  ),
  ChallengeRoom(
    name: 'Homing pigeons',
    text: 'Only the homing shots you start with. Bring the big harbour bird down again.',
    stage: 4,
    rule: StageRule(most: {'capsules': 0}),
    master: true,
    from: 2,
    options: {'weapon': 2, 'power': 2},
    fast: 32,
  ),
  ChallengeRoom(
    name: 'Approved in triplicate',
    text: 'The Master Stamper, without bombs. Three hits at most.',
    stage: 24,
    rule: StageRule(maxHits: 3, banned: _bomb),
    master: true,
    from: 2,
    fast: 65,
  ),
  ChallengeRoom(
    name: 'One heart, one drawer',
    text: 'Reach the last checkpoint on a single heart.',
    stage: 28,
    rule: StageRule(maxHits: 0),
    options: {'to': 1, 'hearts': 1},
    fast: 42,
  ),
  ChallengeRoom(
    name: 'Return to sender',
    text: 'Harder creatures, mirrored. Find every parcel before the end.',
    stage: 26,
    rule: StageRule(allSecrets: true, maxFalls: 0),
    master: true,
    mirrored: true,
    fast: 145,
  ),
  ChallengeRoom(
    name: 'The last letter',
    text: 'The Master Undeliverer, mirrored, on one hit at most.',
    stage: 29,
    rule: StageRule(maxHits: 1),
    master: true,
    mirrored: true,
    from: 2,
    fast: 60,
  ),
];
