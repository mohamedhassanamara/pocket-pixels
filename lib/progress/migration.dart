import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/adventure/story/story_state.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// Upgrades raw saved JSON to [PlayerProfile.schemaVersion].
///
/// Each step handles exactly one version bump so old saves walk forward.
Map<String, dynamic> migrateProfileJson(Map<String, dynamic> json, {DateTime? now}) {
  var j = Map<String, dynamic>.of(json);
  var version = (j['schemaVersion'] as num?)?.toInt() ?? 0;
  while (version < PlayerProfile.schemaVersion) {
    j = switch (version) {
      0 => _v0ToV1(j),
      1 => _v1ToV2(j),
      2 => _v2ToV3(j, now ?? DateTime.now()),
      _ => j,
    };
    version++;
    j['schemaVersion'] = version;
  }
  return j;
}

/// v3 replaced all chip refills by one, seven days after the balance hit 0.
/// The balance stays as it is; an empty one starts waiting now.
Map<String, dynamic> _v2ToV3(Map<String, dynamic> j, DateTime now) {
  final bank = Map<String, dynamic>.of(j['bankroll'] as Map<String, dynamic>? ?? BankrollState().toJson())
    ..remove('daily')
    ..remove('lucky');
  if (bank['chips'] == 0 && ((bank['bankruptAt'] as num?) ?? 0) == 0) {
    bank['bankruptAt'] = now.millisecondsSinceEpoch;
  }
  return j..['bankroll'] = bank;
}

/// v2 added Adventure and Casino. Only adds keys, so nothing can be lost.
Map<String, dynamic> _v1ToV2(Map<String, dynamic> j) => j
  ..putIfAbsent('hero', () => HeroState().toJson())
  ..putIfAbsent('story', () => StoryState().toJson())
  ..putIfAbsent('bankroll', () => BankrollState().toJson());

/// v0 (pre-release) stored `stars` as a flat map `gameId -> [stars per level]`.
Map<String, dynamic> _v0ToV1(Map<String, dynamic> j) {
  final legacy = j.remove('stars');
  if (legacy is Map<String, dynamic>) {
    final games = (j['games'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    legacy.forEach((gameId, list) {
      if (list is! List) return;
      games[gameId] = {
        'levels': {
          for (var i = 0; i < list.length; i++)
            if ((list[i] as num) > 0) '$i': {'s': list[i], 'b': 0, 'p': 1},
        },
      };
    });
    j['games'] = games;
  }
  return j;
}
