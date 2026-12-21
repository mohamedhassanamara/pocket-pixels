/// XP, player level and reward math.
abstract final class Xp {
  static const perNewStar = 10;
  static const firstClear = 20;
  static const replayClear = 2;

  static const coinsFirstClear = 5;
  static const coinsPerNewStar = 2;
  static const coinsReplay = 1;
  static const coinsMission = 15;

  /// Total XP needed to reach [level] (level 1 needs 0).
  static int xpForLevel(int level) {
    final n = level - 1;
    return 50 * n * (n + 1) ~/ 2;
  }

  static int levelForXp(int xp) {
    var level = 1;
    while (xpForLevel(level + 1) <= xp) {
      level++;
    }
    return level;
  }

  /// Progress 0..1 within the current level.
  static double levelProgress(int xp) {
    final l = levelForXp(xp);
    final lo = xpForLevel(l);
    final hi = xpForLevel(l + 1);
    return (xp - lo) / (hi - lo);
  }

  static const titles = [
    'Rookie',
    'Button Masher',
    'Pixel Squire',
    'Sprite Wrangler',
    'Pixel Knight',
    'Combo Captain',
    'Chip Wizard',
    'Arcade Sage',
    'Bit Legend',
    'Pocket Master',
  ];

  /// Title changes every 3 player levels.
  static String titleFor(int level) => titles[((level - 1) ~/ 3).clamp(0, titles.length - 1)];
}
