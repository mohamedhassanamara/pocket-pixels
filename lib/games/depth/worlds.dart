import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/models.dart';

/// Name and colours of one World on the map.
class WorldTheme {
  const WorldTheme(this.name, this.accent, this.ground);

  final String name;

  /// Palette indices.
  final int accent;
  final int ground;
}

/// Hand-made levels a game keeps next to its Worlds.
class BonusWorld {
  const BonusWorld(this.name, this.count);

  final String name;
  final int count;
}

abstract final class WorldThemes {
  static const _calm = [
    WorldTheme('Still Pond', P.teal, P.navy), WorldTheme('Moss Garden', P.green, P.forest), //
    WorldTheme('Paper Lamps', P.sand, P.brown), WorldTheme('Lilac Dusk', P.lilac, P.ink),
    WorldTheme('Rain Roof', P.blue, P.ink), WorldTheme('Warm Tea', P.orange, P.brown),
    WorldTheme('Snow Field', P.white, P.slate), WorldTheme('Petal Path', P.pink, P.ink),
    WorldTheme('Night Shore', P.blue, P.navy), WorldTheme('First Light', P.yellow, P.ink),
  ];
  static const _focus = [
    WorldTheme('Warm Up', P.orange, P.ink), WorldTheme('Signal Hill', P.yellow, P.brown), //
    WorldTheme('Clockwork', P.sand, P.slate), WorldTheme('Neon Row', P.pink, P.navy),
    WorldTheme('Static', P.grey, P.ink), WorldTheme('Tightrope', P.red, P.ink),
    WorldTheme('Needle Eye', P.teal, P.navy), WorldTheme('Storm Watch', P.blue, P.slate),
    WorldTheme('Razor Ridge', P.lilac, P.ink), WorldTheme('Pure Focus', P.white, P.navy),
  ];
  static const _memory = [
    WorldTheme('Attic', P.lilac, P.brown), WorldTheme('Photo Album', P.sand, P.ink), //
    WorldTheme('Old Library', P.orange, P.brown), WorldTheme('Echo Hall', P.blue, P.navy),
    WorldTheme('Hedge Maze', P.green, P.forest), WorldTheme('Mirror Room', P.white, P.slate),
    WorldTheme('Dream Train', P.pink, P.navy), WorldTheme('Star Chart', P.yellow, P.navy),
    WorldTheme('Deep Archive', P.teal, P.ink), WorldTheme('Mind Palace', P.lilac, P.navy),
  ];
  static const _play = [
    WorldTheme('Toy Box', P.green, P.ink), WorldTheme('Brick Lane', P.red, P.brown), //
    WorldTheme('Harbour', P.blue, P.navy), WorldTheme('Pipe Works', P.teal, P.slate),
    WorldTheme('Crystal Cave', P.lilac, P.ink), WorldTheme('Ember Forge', P.orange, P.brown),
    WorldTheme('Cloud Yard', P.white, P.slate), WorldTheme('Neon Arcade', P.pink, P.navy),
    WorldTheme('Iron Tower', P.grey, P.ink), WorldTheme('Crown Hall', P.yellow, P.ink),
  ];

  static WorldTheme of(GameCategory category, int world) => switch (category) {
    GameCategory.calm => _calm,
    GameCategory.focus => _focus,
    GameCategory.memory => _memory,
    _ => _play,
  }[world % kLevelWorlds];
}

/// Stars and doors of the Worlds.
abstract final class WorldRules {
  static const int starsPerWorld = kWorldLevels * 3;

  /// Stars wanted in a World, besides its Gate, before the next one opens. The
  /// goal is 60% of the 40 stars that two per level would give.
  static const starsToPass = 24;

  static bool gateCleared(GameProgress g, int world, {LevelMode mode = LevelMode.normal}) =>
      g.record(mode, world * kWorldLevels + kWorldLevels - 1)?.cleared ?? false;

  static bool passed(GameProgress g, int world, {LevelMode mode = LevelMode.normal}) =>
      gateCleared(g, world, mode: mode) && g.worldStars(world, mode: mode) >= starsToPass;

  /// The first World is open, the others follow the one before. A World that
  /// holds a result stays open, so an upgrade takes nothing away.
  static bool isOpen(GameProgress g, int world, {LevelMode mode = LevelMode.normal}) {
    if (world <= 0) return mode == LevelMode.normal || hardOpen(g);
    return passed(g, world - 1, mode: mode) || g.worldStars(world, mode: mode) > 0;
  }

  /// Inside an open World one level follows the other.
  static bool levelOpen(GameProgress g, int index, {LevelMode mode = LevelMode.normal}) {
    if (!isOpen(g, index ~/ kWorldLevels, mode: mode)) return false;
    return index % kWorldLevels == 0 ||
        (g.record(mode, index - 1)?.cleared ?? false) ||
        (g.record(mode, index)?.cleared ?? false);
  }

  /// The level to go on with: the first open one that is not cleared, else the
  /// first with stars missing, else the last.
  static int nextLevel(GameProgress g, {LevelMode mode = LevelMode.normal}) {
    int? open;
    int? stars;
    for (var i = 0; i < kDepthLevels; i++) {
      if (!levelOpen(g, i, mode: mode)) continue;
      final r = g.record(mode, i);
      if (!(r?.cleared ?? false)) open ??= i;
      if ((r?.stars ?? 0) < 3) stars ??= i;
    }
    return open ?? stars ?? kDepthLevels - 1;
  }

  /// Endless follows on the Gate of World 3. [ownRun] is for the games that had
  /// an endless level before there were Worlds: a run there keeps it open.
  static bool endlessOpen(GameProgress g, {bool ownRun = false}) => gateCleared(g, 2) || ownRun && g.endlessBest > 0;

  static bool hardOpen(GameProgress g) => [for (var w = 0; w < kLevelWorlds; w++) w].every((w) => gateCleared(g, w));
}

/// Rank in one game, by the stars of its normal levels.
enum Mastery {
  none('', 0, P.slate),
  bronze('BRONZE', 100, P.brown),
  silver('SILVER', 250, P.grey),
  gold('GOLD', 400, P.yellow),
  platinum('PLATINUM', 520, P.white),
  diamond('DIAMOND', 600, P.teal);

  Mastery(this.label, this.stars, this.color);

  final String label;
  final int stars;
  final int color;

  static Mastery forStars(int stars) => values.lastWhere((m) => stars >= m.stars);

  Mastery? get next => index + 1 < values.length ? values[index + 1] : null;
}
