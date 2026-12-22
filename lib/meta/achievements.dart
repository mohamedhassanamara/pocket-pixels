import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_state.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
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

  /// Whether the game has ten Worlds of generated levels.
  bool hasWorlds(String gameId) => switch (categories[gameId]) {
    GameCategory.calm || GameCategory.focus || GameCategory.memory || GameCategory.play => true,
    _ => false,
  };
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

int _clears(PlayerProfile p, AchievementContext c) =>
    _games(p, c).fold(0, (a, e) => a + e.value.careerRecords.where((l) => l.cleared).length);
int _stars(PlayerProfile p, AchievementContext c) => _games(p, c).fold(0, (a, e) => a + e.value.careerStars);
int _perfects(PlayerProfile p, AchievementContext c) =>
    _games(p, c).fold(0, (a, e) => a + e.value.careerRecords.where((l) => l.stars == 3).length);

int _clearsIn(PlayerProfile p, AchievementContext c, GameCategory cat) => p.games.entries
    .where((e) => c.categories[e.key] == cat)
    .fold(0, (a, e) => a + e.value.careerRecords.where((l) => l.cleared).length);

bool _anyGameComplete(PlayerProfile p, AchievementContext c) =>
    _games(p, c).any((e) => e.value.clearedCount >= (c.levelCounts[e.key] ?? 30));

int _tables(PlayerProfile p, AchievementContext c) => _clearsIn(p, c, GameCategory.casino);
int _cleared(PlayerProfile p, String gameId) => p.peekGame(gameId)?.clearedCount ?? 0;

int _gates(PlayerProfile p, AchievementContext c, {bool hard = false}) {
  final mode = hard ? LevelMode.hard : LevelMode.normal;
  return p.games.entries
      .where((e) => c.hasWorlds(e.key))
      .fold(
        0,
        (a, e) =>
            a +
            [for (var w = 0; w < kLevelWorlds; w++) w]
                .where((w) => WorldRules.gateCleared(e.value, w, mode: mode))
                .length,
      );
}

int _ranked(PlayerProfile p, AchievementContext c, Mastery rank) => p.games.entries
    .where((e) => c.hasWorlds(e.key) && Mastery.forStars(e.value.totals.total).index >= rank.index)
    .length;

// --- Adventure -----------------------------------------------------------------

Iterable<CampaignState> _saves(PlayerProfile p) => p.campaigns.values;

int _campaigns(PlayerProfile p, int Function(CampaignState c) of) => _saves(p).fold(0, (a, c) => a + of(c));
int _endings(PlayerProfile p) => _campaigns(p, (c) => c.endingSeen ? 1 : 0);
int _bosses(PlayerProfile p) => _campaigns(p, CampaignRules.bossesBeaten);
int _secrets(PlayerProfile p) => _campaigns(p, CampaignRules.secretsFound);
int _stages(PlayerProfile p) => _campaigns(p, CampaignRules.stagesCleared);
int _records(PlayerProfile p) => _campaigns(p, (c) => c.records.length);
int _swift(PlayerProfile p) => _campaigns(p, (c) => c.goals.values.where((g) => g & Goal.swift != 0).length);

int _mastered(PlayerProfile p) => _campaigns(p, (c) => c.masterSeen ? 1 : 0);
int _golds(PlayerProfile p, AchievementContext c) =>
    _games(p, c).fold(0, (a, e) => a + e.value.mode(LevelMode.trial).values.where((r) => r.stars == 3).length);
int _rooms(PlayerProfile p, AchievementContext c) =>
    _games(p, c).fold(0, (a, e) => a + e.value.mode(LevelMode.challenge).values.where((r) => r.cleared).length);

/// Whether some world has all of its stars.
bool _fullWorld(PlayerProfile p) => _saves(p).any(
  (c) => [
    for (var w = 0; w < kWorlds; w++) w,
  ].any((w) => [for (var s = 0; s < kStagesPerWorld; s++) s].every((s) => c.goal(w * kStagesPerWorld + s) == Goal.all)),
);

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
      'Clear 100 levels of a Calm game',
      (p, c) => _games(p, c).any((e) => c.categories[e.key] == GameCategory.calm && e.value.clearedCount >= 100),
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
    Achievement('pipes_30', 'Master Plumber', 'Clear 30 levels of Pipe Flow', (p, c) => _cleared(p, 'pipe_flow') >= 30),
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
    Achievement(
      'dice_all',
      'High Five',
      'Complete all 6 tables of Dice Duel',
      (p, c) => _cleared(p, 'dice_duel') >= 6,
      casino: true,
    ),
    Achievement(
      'matchday_all',
      'Season Ticket',
      'Complete all 6 tables of Matchday',
      (p, c) => _cleared(p, 'matchday') >= 6,
      casino: true,
    ),
    // The games of the second season. Thirty levels were all they had.
    for (final (id, title, text) in const [
      ('lantern_drift', 'Night Light', 'Clear 30 levels of Lantern Drift'),
      ('rain_window', 'Rainy Day', 'Clear 30 levels of Rain Window'),
      ('signal_watch', 'All Clear', 'Clear 30 levels of Signal Watch'),
      ('quick_count', 'Count On Me', 'Clear 30 levels of Quick Count'),
      ('trail_recall', 'Breadcrumbs', 'Clear 30 levels of Trail Recall'),
      ('tone_pairs', 'Perfect Pitch', 'Clear 30 levels of Tone Pairs'),
      ('gem_swap', 'Crown Jewels', 'Clear 30 levels of Gem Swap'),
      ('laser_mirrors', 'Bright Idea', 'Clear 30 levels of Laser Mirrors'),
    ])
      Achievement('all_$id', title, text, (p, c) => _cleared(p, id) >= 30),
    // Worlds, ranks and runs.
    Achievement('gate_1', 'Gatecrasher', 'Clear the Gate of a World', (p, c) => _gates(p, c) >= 1),
    Achievement('gate_25', 'Key Ring', 'Clear 25 Gates', (p, c) => _gates(p, c) >= 25),
    Achievement('gate_100', 'Gatekeeper', 'Clear 100 Gates', (p, c) => _gates(p, c) >= 100),
    Achievement('clear_1000', 'Four Digits', 'Clear 1000 levels', (p, c) => _clears(p, c) >= 1000),
    Achievement('clear_3000', 'Lost Count', 'Clear 3000 levels', (p, c) => _clears(p, c) >= 3000),
    Achievement('stars_2000', 'Galaxy', 'Earn 2000 stars', (p, c) => _stars(p, c) >= 2000),
    Achievement('stars_8000', 'Milky Way', 'Earn 8000 stars', (p, c) => _stars(p, c) >= 8000),
    Achievement('rank_1', 'Bronze Age', 'Reach Bronze in a game', (p, c) => _ranked(p, c, Mastery.bronze) >= 1),
    Achievement('rank_8', 'Badge Wall', 'Collect 8 Bronze ranks', (p, c) => _ranked(p, c, Mastery.bronze) >= 8),
    Achievement('rank_gold', 'Golden Touch', 'Reach Gold in a game', (p, c) => _ranked(p, c, Mastery.gold) >= 1),
    Achievement('rank_diamond', 'Uncut', 'Reach Diamond in a game', (p, c) => _ranked(p, c, Mastery.diamond) >= 1),
    Achievement('daily_1', 'Today Only', 'Clear a Daily Challenge', (p, c) => p.counter('dailiesDone') >= 1),
    Achievement('daily_50', 'Regular', 'Clear 50 Daily Challenges', (p, c) => p.counter('dailiesDone') >= 50),
    Achievement(
      'daily_300',
      'Part of the Day',
      'Clear 300 Daily Challenges',
      (p, c) => p.counter('dailiesDone') >= 300,
    ),
    Achievement('gauntlet_1', 'Five Alive', 'Finish a Weekly Gauntlet', (p, c) => p.gauntlets.isNotEmpty),
    Achievement(
      'gauntlet_12',
      'Thrown Down',
      'Finish the gauntlet in 12 different weeks',
      (p, c) => p.gauntlets.length >= 12,
    ),
    Achievement(
      'gauntlet_full',
      'Iron Glove',
      'Earn all 15 stars in one gauntlet',
      (p, c) => p.counter('gauntletStars') >= 15,
    ),
    Achievement('endless_10', 'Still Going', 'Clear 10 rounds in Endless', (p, c) => p.counter('endlessRounds') >= 10),
    Achievement('endless_30', 'No Last Page', 'Clear 30 rounds in Endless', (p, c) => p.counter('endlessRounds') >= 30),
    Achievement('hard_1', 'The Hard Way', 'Clear a Gate in Hard Mode', (p, c) => _gates(p, c, hard: true) >= 1),
    Achievement('hard_10', 'Hard as Nails', 'Clear ten Gates in Hard Mode', (p, c) => _gates(p, c, hard: true) >= 10),
    // One for the end of every campaign.
    for (final (id, title, text) in const [
      ('pixel_quest', 'In Full Colour', 'Reach the ending of Pixel Quest'),
      ('hollow_blade', 'Soup for a King', 'Reach the ending of Hollow Blade'),
      ('star_courier', 'Special Delivery', 'Reach the ending of Star Courier'),
      ('knight_brawl', 'Just a Dash', 'Reach the ending of Knight Brawl'),
      ('mine_runner', 'Buns Below', 'Reach the ending of Mine Runner'),
      ('pixel_rally', 'Biscuit Tin Champion', 'Reach the ending of Pixel Rally'),
      ('shadow_step', 'Nobody Saw', 'Reach the ending of Shadow Step'),
      ('tiny_saga', 'Second Row, Softly', 'Reach the ending of Tiny Saga'),
    ])
      Achievement('end_$id', title, text, (p, c) => p.peekCampaign(id)?.endingSeen ?? false),
    Achievement('adv_boss_1', 'Poof!', 'Defeat your first boss', (p, c) => _bosses(p) >= 1),
    Achievement('adv_boss_12', 'Dozen Down', 'Defeat 12 different bosses', (p, c) => _bosses(p) >= 12),
    Achievement('adv_boss_24', 'Halfway Hall', 'Defeat 24 different bosses', (p, c) => _bosses(p) >= 24),
    Achievement('adv_boss_48', 'Full Gallery', 'Defeat all 48 bosses and rivals', (p, c) => _bosses(p) >= 48),
    Achievement('adv_stages_30', 'On the Road', 'Clear 30 Adventure stages', (p, c) => _stages(p) >= 30),
    Achievement('adv_stages_120', 'Well Travelled', 'Clear 120 Adventure stages', (p, c) => _stages(p) >= 120),
    Achievement('adv_stages_240', 'Every Last One', 'Clear all 240 Adventure stages', (p, c) => _stages(p) >= 240),
    Achievement('adv_secrets_30', 'Curious', 'Find 30 secrets in Adventure games', (p, c) => _secrets(p) >= 30),
    Achievement('adv_secrets_150', 'Nosy', 'Find 150 secrets in Adventure games', (p, c) => _secrets(p) >= 150),
    Achievement(
      'adv_secrets_400',
      'Nothing Hidden',
      'Find 400 secrets in Adventure games',
      (p, c) => _secrets(p) >= 400,
    ),
    Achievement('adv_swift_25', 'Light Feet', 'Win 25 stages unhurt or in time', (p, c) => _swift(p) >= 25),
    Achievement('adv_world', 'Spotless World', 'Earn every star of one world', (p, c) => _fullWorld(p)),
    Achievement(
      'adv_full',
      'Polished Cartridge',
      'Reach 100% in one campaign',
      (p, c) => _saves(p).any((s) => CampaignRules.completion(s) >= 1),
    ),
    Achievement('adv_post_1', 'And Then Some', 'Set a record after an ending', (p, c) => _records(p) >= 1),
    Achievement('adv_post_20', 'Never Over', 'Set 20 records after the endings', (p, c) => _records(p) >= 20),
    Achievement('adv_all', 'The Whole Shelf', 'Reach the ending of all eight campaigns', (p, c) => _endings(p) >= 8),
    Achievement('master_1', 'Mirror, Mirror', 'Finish a Master Quest', (p, c) => _mastered(p) >= 1),
    Achievement('master_all', 'Both Sides Now', 'Finish all eight Master Quests', (p, c) => _mastered(p) >= 8),
    Achievement('trial_10', 'Stopwatch', 'Win 10 gold medals in time trials', (p, c) => _golds(p, c) >= 10),
    Achievement('trial_120', 'Photo Finish', 'Win 120 gold medals in time trials', (p, c) => _golds(p, c) >= 120),
    Achievement('rooms_20', 'Room Service', 'Clear 20 challenge rooms', (p, c) => _rooms(p, c) >= 20),
    Achievement('rooms_160', 'No Vacancy', 'Clear all 160 challenge rooms', (p, c) => _rooms(p, c) >= 160),
    Achievement(
      'adv_epilogue',
      'Knock, Knock',
      'Be there when the eight heroes meet',
      (p, c) => p.owned.contains(Shop.goldenCartridge),
    ),
  ];

  /// Awards of the first Adventure. They can no longer be earned; whoever has
  /// one keeps it.
  static final retired = <Achievement>[
    for (final (id, title, text) in const [
      ('chapter_1', 'Once Upon a Pixel', 'Finished Chapter 1 of the old story'),
      ('chapter_3', 'Halfway Hero', 'Finished Chapter 3 of the old story'),
      ('chapter_6', 'The End?', 'Finished the old story'),
      ('bosses_10', 'Poof!', 'Defeated 10 bosses in the old Adventure'),
      ('bosses_30', 'Boss of Bosses', 'Defeated 30 bosses in the old Adventure'),
      ('hero_5', 'Promising Hero', 'Reached hero level 5'),
      ('hero_12', 'Local Legend', 'Reached hero level 12'),
      ('gear_12', 'Full Backpack', 'Owned 12 pieces of gear'),
      ('gear_max', 'Shiny', 'Fully upgraded a piece of gear'),
      ('floors_20', 'Spelunker', 'Cleared 20 dungeon floors'),
      ('gems_300', 'Gem Hoarder', 'Collected 300 gems in Sky Ruins'),
    ])
      Achievement(id, title, '$text (retired)', (_, _) => false),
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
