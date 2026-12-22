/// Persistent progress models. All serialise to plain JSON maps.
library;

class LevelRecord {
  LevelRecord({this.stars = 0, this.bestScore = 0, this.bestTimeMs, this.plays = 0});

  factory LevelRecord.fromJson(Map<String, dynamic> j) => LevelRecord(
    stars: (j['s'] as num?)?.toInt() ?? 0,
    bestScore: (j['b'] as num?)?.toInt() ?? 0,
    bestTimeMs: (j['t'] as num?)?.toInt(),
    plays: (j['p'] as num?)?.toInt() ?? 0,
  );

  int stars;
  int bestScore;
  int? bestTimeMs;
  int plays;

  bool get cleared => stars > 0;

  Map<String, dynamic> toJson() => {'s': stars, 'b': bestScore, if (bestTimeMs != null) 't': bestTimeMs, 'p': plays};
}

class GameProgress {
  GameProgress({Map<int, LevelRecord>? levels, this.endlessBest = 0, this.playTimeMs = 0, this.tutorialSeen = false})
    : levels = levels ?? {};

  factory GameProgress.fromJson(Map<String, dynamic> j) => GameProgress(
    levels: (j['levels'] as Map<String, dynamic>? ?? {}).map(
      (k, v) => MapEntry(int.parse(k), LevelRecord.fromJson(v as Map<String, dynamic>)),
    ),
    endlessBest: (j['endlessBest'] as num?)?.toInt() ?? 0,
    playTimeMs: (j['playTimeMs'] as num?)?.toInt() ?? 0,
    tutorialSeen: j['tutorialSeen'] as bool? ?? false,
  );

  final Map<int, LevelRecord> levels;
  int endlessBest;
  int playTimeMs;
  bool tutorialSeen;

  int get totalStars => levels.values.fold(0, (a, r) => a + r.stars);
  int get clearedCount => levels.values.where((r) => r.cleared).length;

  LevelRecord level(int i) => levels[i] ?? LevelRecord();

  /// Level 0 is always open; level i opens once level i-1 is cleared.
  bool isUnlocked(int i) => i == 0 || (levels[i - 1]?.cleared ?? false);

  /// The first level that has not been cleared, or the last level.
  int nextLevel(int levelCount) {
    for (var i = 0; i < levelCount; i++) {
      if (!(levels[i]?.cleared ?? false)) return i;
    }
    return levelCount - 1;
  }

  Map<String, dynamic> toJson() => {
    'levels': levels.map((k, v) => MapEntry('$k', v.toJson())),
    'endlessBest': endlessBest,
    'playTimeMs': playTimeMs,
    'tutorialSeen': tutorialSeen,
  };
}

class Settings {
  Settings({
    this.music = true,
    this.sfx = true,
    this.haptics = true,
    this.reduceMotion = false,
    this.shapeMode = false,
    this.highContrast = false,
    this.moodCheckIn = true,
    this.hideCasino = false,
    this.sessionReminder = true,
    this.padSize = 1,
    this.padLift = 0,
    this.padSwap = false,
    this.tilt = false,
  });

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
    music: j['music'] as bool? ?? true,
    sfx: j['sfx'] as bool? ?? true,
    haptics: j['haptics'] as bool? ?? true,
    reduceMotion: j['reduceMotion'] as bool? ?? false,
    shapeMode: j['shapeMode'] as bool? ?? false,
    highContrast: j['highContrast'] as bool? ?? false,
    moodCheckIn: j['moodCheckIn'] as bool? ?? true,
    hideCasino: j['hideCasino'] as bool? ?? false,
    sessionReminder: j['sessionReminder'] as bool? ?? true,
    padSize: ((j['padSize'] as num?)?.toInt() ?? 1).clamp(0, 2),
    padLift: ((j['padLift'] as num?)?.toInt() ?? 0).clamp(0, 2),
    padSwap: j['padSwap'] as bool? ?? false,
    tilt: j['tilt'] as bool? ?? false,
  );

  bool music;
  bool sfx;
  bool haptics;
  bool reduceMotion;
  bool shapeMode;
  bool highContrast;
  bool moodCheckIn;
  bool hideCasino;
  bool sessionReminder;

  /// Adventure pad: 0 small, 1 medium, 2 large; 0 low to 2 high; and whether
  /// the buttons sit on the left.
  int padSize;
  int padLift;
  bool padSwap;

  /// Steering wheels follow the tilt of the device.
  bool tilt;

  Map<String, dynamic> toJson() => {
    'music': music,
    'sfx': sfx,
    'haptics': haptics,
    'reduceMotion': reduceMotion,
    'shapeMode': shapeMode,
    'highContrast': highContrast,
    'moodCheckIn': moodCheckIn,
    'hideCasino': hideCasino,
    'sessionReminder': sessionReminder,
    'padSize': padSize,
    'padLift': padLift,
    'padSwap': padSwap,
    'tilt': tilt,
  };
}

class StreakState {
  StreakState({this.current = 0, this.best = 0, this.lastDateKey = 0, this.freezeWeekKey = 0});

  factory StreakState.fromJson(Map<String, dynamic> j) => StreakState(
    current: (j['current'] as num?)?.toInt() ?? 0,
    best: (j['best'] as num?)?.toInt() ?? 0,
    lastDateKey: (j['last'] as num?)?.toInt() ?? 0,
    freezeWeekKey: (j['freezeWeek'] as num?)?.toInt() ?? 0,
  );

  int current;
  int best;
  int lastDateKey;
  int freezeWeekKey; // ISO week in which the freeze was spent

  Map<String, dynamic> toJson() => {'current': current, 'best': best, 'last': lastDateKey, 'freezeWeek': freezeWeekKey};
}

class MissionProgress {
  MissionProgress({required this.templateId, required this.target, this.progress = 0, this.rewarded = false});

  factory MissionProgress.fromJson(Map<String, dynamic> j) => MissionProgress(
    templateId: j['id'] as String,
    target: (j['target'] as num).toInt(),
    progress: (j['progress'] as num?)?.toInt() ?? 0,
    rewarded: j['rewarded'] as bool? ?? false,
  );

  final String templateId;
  final int target;
  int progress;
  bool rewarded;

  bool get done => progress >= target;

  Map<String, dynamic> toJson() => {'id': templateId, 'target': target, 'progress': progress, 'rewarded': rewarded};
}

class MoodEntry {
  MoodEntry({required this.dateKey, required this.gameId, required this.before, this.after});

  factory MoodEntry.fromJson(Map<String, dynamic> j) => MoodEntry(
    dateKey: (j['d'] as num).toInt(),
    gameId: j['g'] as String,
    before: (j['b'] as num).toInt(),
    after: (j['a'] as num?)?.toInt(),
  );

  final int dateKey;
  final String gameId;
  final int before; // 1..5
  int? after;

  Map<String, dynamic> toJson() => {'d': dateKey, 'g': gameId, 'b': before, 'a': ?after};
}
