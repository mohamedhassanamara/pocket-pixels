import 'package:pocket_pixels/adventure/hero/gear.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/meta/shop.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/xp.dart';

/// Context achievements need beyond the profile itself.
class AchievementContext {
  const AchievementContext({required this.categories, required this.levelCounts, required this.today});

  final Map<String, GameCategory> categories; // gameId -> category
  final Map<String, int> levelCounts;
  final DateTime today;
}

class Achievement {
  const Achievement(this.id, this.title, this.description, this.test, {this.casino = false});

  final String id;
  final String title;
  final String description;
  final bool Function(PlayerProfile p, AchievementContext c) test;

  /// Hidden together with the Casino category.
  final bool casino;
}

/// Casino tables never count toward general awards.
Iterable<MapEntry<String, GameProgress>> _games(PlayerProfile p, AchievementContext c) =>
    p.games.entries.where((e) => c.categories[e.key] != GameCategory.casino);

int _clears(PlayerProfile p, AchievementContext c) => _games(p, c).fold(0, (a, e) => a + e.value.clearedCount);
int _stars(PlayerProfile p, AchievementContext c) => _games(p, c).fold(0, (a, e) => a + e.value.totalStars);
int _perfects(PlayerProfile p, AchievementContext c) =>
    _games(p, c).fold(0, (a, e) => a + e.value.levels.values.where((l) => l.stars == 3).length);

int _clearsIn(PlayerProfile p, AchievementContext c, GameCategory cat) =>
    p.games.entries.where((e) => c.categories[e.key] == cat).fold(0, (a, e) => a + e.value.clearedCount);

bool _anyGameComplete(PlayerProfile p, AchievementContext c, {GameCategory? only}) => _games(
  p,
  c,
).any((e) => (only == null || c.categories[e.key] == only) && e.value.clearedCount >= (c.levelCounts[e.key] ?? 30));

bool _chapter(PlayerProfile p, int n) => p.story.isDone('c$n-boss');
int _tables(PlayerProfile p, AchievementContext c) => _clearsIn(p, c, GameCategory.casino);
int _cleared(PlayerProfile p, String gameId) => p.peekGame(gameId)?.clearedCount ?? 0;

abstract final class Achievements {
  static final all = <Achievement>[
    Achievement('first_clear', 'First Steps', 'Clear any level', (p, c) => _clears(p, c) >= 1),
    Achievement('clear_25', 'Getting Warm', 'Clear 25 levels', (p, c) => _clears(p, c) >= 25),
    Achievement('clear_100', 'Centurion', 'Clear 100 levels', (p, c) => _clears(p, c) >= 100),
    Achievement('clear_300', 'Completionist', 'Clear 300 levels', (p, c) => _clears(p, c) >= 300),
    Achievement(
      'clear_10_each',
      'Well Rounded',
      'Clear 10 levels in every category',
      (p, c) => GameCategory.values.every((cat) => cat == GameCategory.casino || _clearsIn(p, c, cat) >= 10),
    ),
    Achievement('stars_100', 'Star Collector', 'Earn 100 stars', (p, c) => _stars(p, c) >= 100),
    Achievement('stars_500', 'Constellation', 'Earn 500 stars', (p, c) => _stars(p, c) >= 500),
    Achievement('perfect_10', 'Perfectionist', 'Get 3 stars on 10 levels', (p, c) => _perfects(p, c) >= 10),
    Achievement('perfect_50', 'Flawless', 'Get 3 stars on 50 levels', (p, c) => _perfects(p, c) >= 50),
    Achievement('bubbles_100', 'Pop Star', 'Pop 100 bubbles', (p, c) => p.counter('bubblesPopped') >= 100),
    Achievement('bubbles_1000', 'Bubble Storm', 'Pop 1000 bubbles', (p, c) => p.counter('bubblesPopped') >= 1000),
    Achievement(
      'breath_25',
      'Deep Breather',
      'Complete 25 breathing cycles',
      (p, c) => p.counter('breathCycles') >= 25,
    ),
    Achievement('nback3', 'Mind Palace', 'Perfect a 3-back level', (p, c) => p.counter('nback3Perfect') >= 1),
    Achievement('echo_12', 'Echo Chamber', 'Repeat a 12-tone sequence', (p, c) => p.counter('longestEcho') >= 12),
    Achievement(
      'reaction_350',
      'Quick Draw',
      'Average under 350 ms in a reaction game',
      (p, c) => (p.counters['bestReactionMs'] ?? 9999) <= 350,
    ),
    Achievement('streak_3', 'Habit Forming', 'Play 3 days in a row', (p, c) => p.streak.best >= 3),
    Achievement('streak_7', 'Week Warrior', 'Play 7 days in a row', (p, c) => p.streak.best >= 7),
    Achievement('streak_30', 'Unstoppable', 'Play 30 days in a row', (p, c) => p.streak.best >= 30),
    Achievement('mission_1', 'On a Mission', 'Complete a daily mission', (p, c) => p.counter('missionsDone') >= 1),
    Achievement('missions_30', 'Taskmaster', 'Complete 30 daily missions', (p, c) => p.counter('missionsDone') >= 30),
    Achievement('mix_1', 'Mixtape', 'Finish a Daily Mix', (p, c) => p.counter('dailyMixes') >= 1),
    const Achievement('game_master', 'Game Master', 'Clear all levels of any game', _anyGameComplete),
    Achievement(
      'zen_master',
      'Zen Master',
      'Clear all levels of a Calm game',
      (p, c) => _anyGameComplete(p, c, only: GameCategory.calm),
    ),
    Achievement(
      'shopper',
      'Window Shopper',
      'Buy a cosmetic',
      (p, c) => p.owned.any((id) => (Shop.byId(id)?.price ?? 0) > 0),
    ),
    Achievement('player_10', 'Seasoned', 'Reach player level 10', (p, c) => Xp.levelForXp(p.xp) >= 10),
    Achievement(
      'explorer',
      'Explorer',
      'Play every game at least once',
      (p, c) =>
          c.categories.entries.every((e) => e.value == GameCategory.casino || (p.games[e.key]?.playTimeMs ?? 0) > 0),
    ),
    Achievement(
      'lines_100',
      'Line Cleaner',
      'Clear 100 lines in Block Drop',
      (p, c) => p.counter('linesCleared') >= 100,
    ),
    Achievement('bricks_500', 'Wrecking Ball', 'Break 500 bricks', (p, c) => p.counter('bricksBroken') >= 500),
    Achievement('chapter_1', 'Once Upon a Pixel', 'Finish Chapter 1', (p, c) => _chapter(p, 1)),
    Achievement('chapter_3', 'Halfway Hero', 'Finish Chapter 3', (p, c) => _chapter(p, 3)),
    Achievement('chapter_6', 'The End?', 'Finish the story', (p, c) => _chapter(p, 6)),
    Achievement('bosses_10', 'Poof!', 'Defeat 10 bosses', (p, c) => p.counter('bossesDefeated') >= 10),
    Achievement('bosses_30', 'Boss of Bosses', 'Defeat 30 bosses', (p, c) => p.counter('bossesDefeated') >= 30),
    Achievement('hero_5', 'Promising Hero', 'Reach hero level 5', (p, c) => p.hero.level >= 5),
    Achievement('hero_12', 'Local Legend', 'Reach hero level 12', (p, c) => p.hero.level >= 12),
    Achievement('gear_12', 'Full Backpack', 'Own 12 pieces of gear', (p, c) => p.hero.gear.length >= 12),
    Achievement(
      'gear_max',
      'Shiny',
      'Fully upgrade a piece of gear',
      (p, c) => p.hero.gear.values.any((u) => u >= Gear.maxUpgrade),
    ),
    Achievement('floors_20', 'Spelunker', 'Clear 20 dungeon floors', (p, c) => p.counter('floorsCleared') >= 20),
    Achievement(
      'gems_300',
      'Gem Hoarder',
      'Collect 300 gems in Sky Ruins',
      (p, c) => p.counter('gemsCollected') >= 300,
    ),
    Achievement('pipes_30', 'Master Plumber', 'Clear every Pipe Flow level', (p, c) => _cleared(p, 'pipe_flow') >= 30),
    Achievement(
      'derby_outsider',
      'Dark Horse',
      'Win a Derby with a 6/1 outsider',
      (p, c) => p.counter('derbyOutsider') >= 1,
      casino: true,
    ),
    Achievement(
      'slots_all',
      'Fruit Salad',
      'Complete all 6 tables of Pixel Slots',
      (p, c) => _cleared(p, 'pixel_slots') >= 6,
      casino: true,
    ),
    Achievement('tables_12', 'Table Hopper', 'Complete 12 casino tables', (p, c) => _tables(p, c) >= 12, casino: true),
  ];

  /// Unlocks newly earned achievements on [p]; returns them.
  static List<Achievement> check(PlayerProfile p, AchievementContext c) {
    final fresh = <Achievement>[];
    for (final a in all) {
      if (!p.achievements.contains(a.id) && a.test(p, c)) {
        p.achievements.add(a.id);
        fresh.add(a);
      }
    }
    return fresh;
  }
}
