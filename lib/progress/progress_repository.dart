import 'dart:convert';

import 'package:pocket_pixels/progress/migration.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Storage boundary for player progress.
abstract class ProgressRepository {
  Future<PlayerProfile> load();
  Future<void> save(PlayerProfile profile);
  Future<void> reset();

  /// Ghosts of time trials are kept apart from the profile: they are large and
  /// change rarely.
  String? ghost(String key);
  Future<void> saveGhost(String key, String tape);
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

  static const _ghosts = 'pocket_pixels.ghost.';

  @override
  Future<void> reset() async {
    await _prefs.remove(key);
    for (final k in _prefs.getKeys().where((k) => k.startsWith(_ghosts)).toList()) {
      await _prefs.remove(k);
    }
  }

  @override
  String? ghost(String key) => _prefs.getString('$_ghosts$key');

  @override
  Future<void> saveGhost(String key, String tape) => _prefs.setString('$_ghosts$key', tape);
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
  Future<void> reset() async {
    stored = null;
    ghosts.clear();
  }

  final Map<String, String> ghosts = {};

  @override
  String? ghost(String key) => ghosts[key];

  @override
  Future<void> saveGhost(String key, String tape) async => ghosts[key] = tape;
}
