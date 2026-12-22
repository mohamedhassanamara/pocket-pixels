/// Persistent progress models. All serialise to plain JSON maps.
library;

import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:pocket_pixels/core/difficulty.dart';
import 'package:pocket_pixels/progress/level_key.dart';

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

/// The results of one mode of a game, by number.
class ModeRecords extends MapBase<int, LevelRecord> {
  ModeRecords(this.all, this.mode);

  final Map<String, LevelRecord> all;
  final LevelMode mode;

  @override
  LevelRecord? operator [](Object? key) => key is int ? all[LevelKey.of(mode, key).value] : null;

  @override
  void operator []=(int key, LevelRecord value) => all[LevelKey.of(mode, key).value] = value;

  @override
  void clear() => all.removeWhere((k, _) => LevelKey(k).mode == mode);

  @override
  Iterable<int> get keys => [
    for (final k in all.keys)
      if (LevelKey(k).mode == mode) LevelKey(k).index!,
  ];

  @override
  LevelRecord? remove(Object? key) => key is int ? all.remove(LevelKey.of(mode, key).value) : null;
}

class GameProgress {
  GameProgress({
    Map<int, LevelRecord>? levels,
    Map<String, LevelRecord>? records,
    this.endlessBest = 0,
    this.playTimeMs = 0,
    this.tutorialSeen = false,
  }) : records = records ?? {} {
    if (levels != null) this.levels.addAll(levels);
  }

  factory GameProgress.fromJson(Map<String, dynamic> j) {
    final g = GameProgress(
      records: {
        for (final MapEntry(:key, :value) in (j['levels'] as Map<String, dynamic>? ?? {}).entries)
          if (LevelKey(key).mode != null && LevelKey(key).index != null)
            key: LevelRecord.fromJson(value as Map<String, dynamic>),
      },
      endlessBest: (j['endlessBest'] as num?)?.toInt() ?? 0,
      playTimeMs: (j['playTimeMs'] as num?)?.toInt() ?? 0,
      tutorialSeen: j['tutorialSeen'] as bool? ?? false,
    );
    // The stored totals are only trusted when they match the records.
    final cached = StarTotals.tryParse(j['totals']);
    final real = StarTotals.of(g);
    return g.._totals = cached == real ? cached : real;
  }

  /// Every result of the game by [LevelKey]. Levels never played are absent.
  final Map<String, LevelRecord> records;

  /// Results of the normal levels, stages or tables.
  late final ModeRecords levels = mode(LevelMode.normal);

  /// Best score in Endless.
  int endlessBest;
  int playTimeMs;
  bool tutorialSeen;
  StarTotals? _totals;

  ModeRecords mode(LevelMode m) => ModeRecords(records, m);
  LevelRecord? record(LevelMode m, int index) => records[LevelKey.of(m, index).value];

  /// Stars per World, kept up to date by [refreshTotals].
  StarTotals get totals => _totals ??= StarTotals.of(this);

  /// Call after changing [records].
  void refreshTotals() => _totals = null;

  int worldStars(int world, {LevelMode mode = LevelMode.normal}) {
    var n = 0;
    for (var i = world * kWorldLevels; i < (world + 1) * kWorldLevels; i++) {
      n += record(mode, i)?.stars ?? 0;
    }
    return n;
  }

  int get totalStars => levels.values.fold(0, (a, r) => a + r.stars);
  int get clearedCount => levels.values.where((r) => r.cleared).length;

  /// Results of every mode that counts towards awards: all but the dailies.
  Iterable<LevelRecord> get careerRecords => [
    for (final MapEntry(:key, :value) in records.entries)
      if (LevelKey(key).mode case final m? when m != LevelMode.daily && m != LevelMode.endless) value,
  ];
  int get careerStars => careerRecords.fold(0, (a, r) => a + r.stars);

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
    'levels': records.map((k, v) => MapEntry(k, v.toJson())),
    'totals': StarTotals.of(this).toJson(),
    'endlessBest': endlessBest,
    'playTimeMs': playTimeMs,
    'tutorialSeen': tutorialSeen,
  };
}

/// Stars of the normal levels, per World and in all. Stored with a game so
/// lists need not add up hundreds of records; checked on load.
@immutable
class StarTotals {
  const StarTotals(this.worlds, this.total);

  factory StarTotals.of(GameProgress g) {
    final worlds = List.filled(kLevelWorlds, 0);
    var total = 0;
    for (final MapEntry(:key, :value) in g.records.entries) {
      final k = LevelKey(key);
      if (k.mode != LevelMode.normal) continue;
      total += value.stars;
      if (k.index! < kDepthLevels) worlds[k.index! ~/ kWorldLevels] += value.stars;
    }
    return StarTotals(worlds, total);
  }

  static StarTotals? tryParse(Object? j) => switch (j) {
    {'w': final List<dynamic> w, 't': final int t} when w.length == kLevelWorlds && w.every((v) => v is int) =>
      StarTotals(w.cast<int>(), t),
    _ => null,
  };

  final List<int> worlds;
  final int total;

  Map<String, dynamic> toJson() => {'w': worlds, 't': total};

  @override
  bool operator ==(Object other) =>
      other is StarTotals &&
      other.total == total &&
      [for (var i = 0; i < kLevelWorlds; i++) i].every((i) => other.worlds[i] == worlds[i]);

  @override
  int get hashCode => Object.hash(total, Object.hashAll(worlds));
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
