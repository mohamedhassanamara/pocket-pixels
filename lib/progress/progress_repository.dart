import 'dart:convert';

import 'package:pocket_pixels/progress/migration.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Storage boundary for player progress.
abstract class ProgressRepository {
  Future<PlayerProfile> load();
  Future<void> save(PlayerProfile profile);
  Future<void> reset();
}

class SharedPrefsProgressRepository implements ProgressRepository {
  SharedPrefsProgressRepository(this._prefs);

  static const key = 'pocket_pixels.profile';

  final SharedPreferences _prefs;

  @override
  Future<PlayerProfile> load() async {
    final raw = _prefs.getString(key);
    if (raw == null) return PlayerProfile(createdAt: DateTime.now().millisecondsSinceEpoch);
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final profile = PlayerProfile.fromJson(migrateProfileJson(json));
      // Saved at once: a step may note the time it ran.
      if (json['schemaVersion'] != PlayerProfile.schemaVersion) await save(profile);
      return profile;
    } on Object {
      // Corrupt save: start fresh rather than crash.
      return PlayerProfile(createdAt: DateTime.now().millisecondsSinceEpoch);
    }
  }

  @override
  Future<void> save(PlayerProfile profile) => _prefs.setString(key, jsonEncode(profile.toJson()));

  @override
  Future<void> reset() => _prefs.remove(key);
}

class InMemoryProgressRepository implements ProgressRepository {
  InMemoryProgressRepository([this.stored]);

  Map<String, dynamic>? stored;

  @override
  Future<PlayerProfile> load() async =>
      stored == null ? PlayerProfile() : PlayerProfile.fromJson(migrateProfileJson(stored!));

  @override
  Future<void> save(PlayerProfile profile) async =>
      stored = jsonDecode(jsonEncode(profile.toJson())) as Map<String, dynamic>;

  @override
  Future<void> reset() async => stored = null;
}
