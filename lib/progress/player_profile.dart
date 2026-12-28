import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_state.dart';
import 'package:pocket_pixels/progress/gauntlet_result.dart';
import 'package:pocket_pixels/progress/models.dart';

/// The whole saved state of a player. Versioned by [schemaVersion].
class PlayerProfile {
  PlayerProfile({
    this.xp = 0,
    this.coins = 0,
    Map<String, GameProgress>? games,
    Settings? settings,
    StreakState? streak,
    this.missionDateKey = 0,
    List<MissionProgress>? missions,
    Set<String>? achievements,
    Set<String>? owned,
    this.theme = 'standard',
    this.hudFrame = 'classic',
    this.cartridge = 'cartridge_grey',
    this.pet = 'blob',
    this.badge = '',
    Map<int, GauntletResult>? gauntlets,
    List<MoodEntry>? moods,
    Map<String, num>? counters,
    List<int>? nbackTrend,
    this.dailyMixDateKey = 0,
    this.dailyMixStep = 0,
    this.createdAt = 0,
    Map<String, CampaignState>? campaigns,
    this.adventureGift = 0,
    BankrollState? bankroll,
  }) : games = games ?? {},
       settings = settings ?? Settings(),
       streak = streak ?? StreakState(),
       missions = missions ?? [],
       achievements = achievements ?? {},
       owned = owned ?? {'standard', 'classic', 'blob'},
       moods = moods ?? [],
       counters = counters ?? {},
       nbackTrend = nbackTrend ?? [],
       campaigns = campaigns ?? {},
       gauntlets = gauntlets ?? {},
       bankroll = bankroll ?? BankrollState();

  factory PlayerProfile.fromJson(Map<String, dynamic> j) => PlayerProfile(
    xp: (j['xp'] as num?)?.toInt() ?? 0,
    coins: (j['coins'] as num?)?.toInt() ?? 0,
    games: (j['games'] as Map<String, dynamic>? ?? {}).map(
      (k, v) => MapEntry(k, GameProgress.fromJson(v as Map<String, dynamic>)),
    ),
    settings: Settings.fromJson(j['settings'] as Map<String, dynamic>? ?? {}),
    streak: StreakState.fromJson(j['streak'] as Map<String, dynamic>? ?? {}),
    missionDateKey: (j['missionDate'] as num?)?.toInt() ?? 0,
    missions: [
      for (final m in j['missions'] as List<dynamic>? ?? <dynamic>[])
        MissionProgress.fromJson(m as Map<String, dynamic>),
    ],
    achievements: {for (final a in j['achievements'] as List<dynamic>? ?? <dynamic>[]) a as String},
    owned: {
      for (final a in j['owned'] as List<dynamic>? ?? <dynamic>['standard', 'classic', 'blob']) a as String,
    },
    theme: j['theme'] as String? ?? 'standard',
    hudFrame: j['hudFrame'] as String? ?? 'classic',
    cartridge: j['cartridge'] as String? ?? 'cartridge_grey',
    pet: j['pet'] as String? ?? 'blob',
    badge: j['badge'] as String? ?? '',
    gauntlets: {
      for (final MapEntry(:key, :value) in (j['gauntlets'] as Map<String, dynamic>? ?? {}).entries)
        ?int.tryParse(key): GauntletResult.fromJson(value as Map<String, dynamic>),
    },
    moods: [for (final m in j['moods'] as List<dynamic>? ?? <dynamic>[]) MoodEntry.fromJson(m as Map<String, dynamic>)],
    counters: (j['counters'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k, v as num)),
    nbackTrend: [for (final v in j['nbackTrend'] as List<dynamic>? ?? <dynamic>[]) (v as num).toInt()],
    dailyMixDateKey: (j['mixDate'] as num?)?.toInt() ?? 0,
    dailyMixStep: (j['mixStep'] as num?)?.toInt() ?? 0,
    createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
    campaigns: (j['campaigns'] as Map<String, dynamic>? ?? {}).map(
      (k, v) => MapEntry(k, CampaignState.fromJson(v as Map<String, dynamic>)),
    ),
    adventureGift: (j['adventureGift'] as num?)?.toInt() ?? 0,
    bankroll: BankrollState.fromJson(j['bankroll'] as Map<String, dynamic>? ?? {}),
  );

  static const schemaVersion = 5;

  int xp;
  int coins;
  final Map<String, GameProgress> games;
  final Settings settings;
  final StreakState streak;
  int missionDateKey;
  final List<MissionProgress> missions;
  final Set<String> achievements;
  final Set<String> owned;
  String theme;
  String hudFrame;

  /// Look of the Adventure cartridges.
  String cartridge;
  String pet;

  /// Worn badge of a game, `badge_<game id>`, or empty.
  String badge;

  /// Best run of every Weekly Gauntlet played, by ISO week.
  final Map<int, GauntletResult> gauntlets;
  final List<MoodEntry> moods;
  final Map<String, num> counters;
  final List<int> nbackTrend; // accuracy % of recent N-Back runs
  int dailyMixDateKey;
  int dailyMixStep; // 0..3
  int createdAt;

  /// Saves of the Adventure campaigns, by game id.
  final Map<String, CampaignState> campaigns;

  /// Coins paid when the old Adventure was replaced. Above 0 until the player
  /// has closed the notice about it.
  int adventureGift;
  final BankrollState bankroll;

  GameProgress game(String id) => games.putIfAbsent(id, GameProgress.new);
  GameProgress? peekGame(String id) => games[id];
  CampaignState campaign(String id) => campaigns.putIfAbsent(id, CampaignState.new);
  CampaignState? peekCampaign(String id) => campaigns[id];

  num counter(String key) => counters[key] ?? 0;
  void addCounter(String key, num by) => counters[key] = counter(key) + by;
  void maxCounter(String key, num v) {
    if (v > counter(key)) counters[key] = v;
  }

  void minCounter(String key, num v) {
    final cur = counters[key];
    if (cur == null || v < cur) counters[key] = v;
  }

  int get totalStars => games.values.fold(0, (a, g) => a + g.totalStars);

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'xp': xp,
    'coins': coins,
    'games': games.map((k, v) => MapEntry(k, v.toJson())),
    'settings': settings.toJson(),
    'streak': streak.toJson(),
    'missionDate': missionDateKey,
    'missions': [for (final m in missions) m.toJson()],
    'achievements': achievements.toList()..sort(),
    'owned': owned.toList()..sort(),
    'theme': theme,
    'hudFrame': hudFrame,
    'cartridge': cartridge,
    'pet': pet,
    'badge': badge,
    'gauntlets': gauntlets.map((k, v) => MapEntry('$k', v.toJson())),
    'moods': [for (final m in moods) m.toJson()],
    'counters': counters,
    'nbackTrend': nbackTrend,
    'mixDate': dailyMixDateKey,
    'mixStep': dailyMixStep,
    'createdAt': createdAt,
    'campaigns': campaigns.map((k, v) => MapEntry(k, v.toJson())),
    'adventureGift': adventureGift,
    'bankroll': bankroll.toJson(),
  };

  PlayerProfile copy() => PlayerProfile.fromJson(toJson());
}
