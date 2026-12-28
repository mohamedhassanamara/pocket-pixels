import 'dart:math' as math;

import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/progress/level_key.dart';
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
      3 => _v3ToV4(j),
      4 => _v4ToV5(j),
      _ => j,
    };
    version++;
    j['schemaVersion'] = version;
  }
  return j;
}

/// The six games of the first Adventure.
const retiredAdventureGames = [
  'dungeon_dash', 'sky_ruins', 'boss_duel', 'tactics_camp', 'arrow_ranger', 'rune_gate', //
];
const _retiredMissions = {'g_dungeon', 'g_rune', 'g_boss'};
const _retiredCounters = ['bossesDefeated', 'floorsCleared', 'gemsCollected'];

/// Games whose hand-made levels became a World of their own.
const handMadeGames = {'crate_push', 'pixel_paint'};

/// v5 writes the mode of a level into its key: `12` becomes `n12`, or `c12`
/// for the hand-made levels that are now "Classic" and "Gallery".
Map<String, dynamic> _v4ToV5(Map<String, dynamic> j) => j
  ..['games'] = {
    for (final MapEntry(:key, :value) in (j['games'] as Map<String, dynamic>? ?? {}).entries)
      key: {
        ...value as Map<String, dynamic>,
        'levels': {
          for (final l in (value['levels'] as Map<String, dynamic>? ?? {}).entries)
            '${(handMadeGames.contains(key) ? LevelMode.classic : LevelMode.normal).code}${l.key}': l.value,
        },
      },
  };

/// v4 replaced the first Adventure (one hero, gold, gear, a story and six
/// games) by campaigns. Its data goes; whoever played it gets coins for it
/// once: half the gold plus 5 per star, between 25 and 1,500.
Map<String, dynamic> _v3ToV4(Map<String, dynamic> j) {
  final hero = j.remove('hero') as Map<String, dynamic>? ?? {};
  final story = j.remove('story') as Map<String, dynamic>? ?? {};
  final games = Map<String, dynamic>.of(j['games'] as Map<String, dynamic>? ?? {});
  final nodes = story['nodes'] as Map<String, dynamic>? ?? {};
  var played = hero['chosen'] == true || nodes.isNotEmpty;
  var stars = nodes.values.fold<int>(0, (a, v) => a + (v as num).toInt());
  for (final id in retiredAdventureGames) {
    final g = games.remove(id) as Map<String, dynamic>?;
    if (g == null) continue;
    played = true;
    for (final l in (g['levels'] as Map<String, dynamic>? ?? {}).values) {
      stars += (((l as Map<String, dynamic>)['s'] as num?) ?? 0).toInt();
    }
  }
  final gold = math.max(0, ((hero['gold'] as num?) ?? 0).toInt());
  final gift = played ? (gold ~/ 2 + stars * 5).clamp(25, 1500) : 0;
  final counters = Map<String, dynamic>.of(j['counters'] as Map<String, dynamic>? ?? {});
  _retiredCounters.forEach(counters.remove);
  return j
    ..['games'] = games
    ..['counters'] = counters
    ..['missions'] = [
      for (final m in j['missions'] as List<dynamic>? ?? <dynamic>[])
        if (!_retiredMissions.contains((m as Map<String, dynamic>)['id'])) m,
    ]
    ..['campaigns'] = <String, dynamic>{}
    ..['coins'] = ((j['coins'] as num?) ?? 0).toInt() + gift
    ..['adventureGift'] = gift;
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

/// v2 added Casino and the first Adventure. The state of that Adventure went
/// again in v4, so only the chips are added.
Map<String, dynamic> _v1ToV2(Map<String, dynamic> j) => j..putIfAbsent('bankroll', () => BankrollState().toJson());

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
