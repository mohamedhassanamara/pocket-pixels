import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/models.dart';

enum MissionKind { stars, clears, perfect, playGame }

class MissionTemplate {
  const MissionTemplate(this.id, this.kind, this.text, this.min, this.max, {this.category, this.gameId});

  final String id;
  final MissionKind kind;
  final String text; // `{n}` is replaced by the target
  final int min;
  final int max;
  final GameCategory? category;
  final String? gameId;

  String describe(int n) {
    final out = text.replaceAll('{n}', '$n');
    if (n != 1) return out;
    return out.replaceFirstMapped(_plural, (m) => '${m[1]}${m[2]}');
  }

  static final _plural = RegExp(r'(\b1\b.*?\b)(star|level|round|session|puzzle|floor|battle)s\b');
}

/// What happened in one finished level, as missions see it.
class MissionEvent {
  const MissionEvent({required this.gameId, required this.category, required this.result});

  final String gameId;
  final GameCategory category;
  final LevelResult result;
}

abstract final class Missions {
  static const pool = <MissionTemplate>[
    MissionTemplate('stars_any', MissionKind.stars, 'Earn {n} stars', 5, 9),
    MissionTemplate('stars_calm', MissionKind.stars, 'Earn {n} stars in Calm games', 3, 5, category: GameCategory.calm),
    MissionTemplate(
      'stars_focus',
      MissionKind.stars,
      'Earn {n} stars in Focus games',
      3,
      5,
      category: GameCategory.focus,
    ),
    MissionTemplate(
      'stars_memory',
      MissionKind.stars,
      'Earn {n} stars in Memory games',
      3,
      5,
      category: GameCategory.memory,
    ),
    MissionTemplate('stars_play', MissionKind.stars, 'Earn {n} stars in Play games', 3, 5, category: GameCategory.play),
    MissionTemplate('clear_any', MissionKind.clears, 'Clear {n} levels', 3, 5),
    MissionTemplate('clear_memory', MissionKind.clears, 'Clear {n} Memory levels', 2, 3, category: GameCategory.memory),
    MissionTemplate('clear_focus', MissionKind.clears, 'Clear {n} Focus levels', 2, 3, category: GameCategory.focus),
    MissionTemplate('perfect', MissionKind.perfect, 'Get 3 stars on {n} levels', 1, 3),
    MissionTemplate(
      'stars_adventure',
      MissionKind.stars,
      'Earn {n} stars in Adventure games',
      3,
      5,
      category: GameCategory.adventure,
    ),
    MissionTemplate(
      'clear_adventure',
      MissionKind.clears,
      'Clear {n} Adventure levels',
      2,
      3,
      category: GameCategory.adventure,
    ),
    MissionTemplate('g_dungeon', MissionKind.playGame, 'Clear {n} Dungeon Dash floors', 1, 2, gameId: 'dungeon_dash'),
    MissionTemplate('g_rune', MissionKind.playGame, 'Solve {n} Rune Gate puzzles', 1, 2, gameId: 'rune_gate'),
    MissionTemplate('g_boss', MissionKind.playGame, 'Win {n} Boss Duel battles', 1, 2, gameId: 'boss_duel'),
    MissionTemplate('g_koi', MissionKind.playGame, 'Visit Koi Pond for {n} rounds', 1, 2, gameId: 'koi_pond'),
    MissionTemplate('g_pipe', MissionKind.playGame, 'Solve {n} Pipe Flow puzzles', 1, 3, gameId: 'pipe_flow'),
    MissionTemplate('g_breath', MissionKind.playGame, 'Do {n} Breath Orb sessions', 1, 2, gameId: 'breath_orb'),
    MissionTemplate('g_bubble', MissionKind.playGame, 'Play {n} rounds of Bubble Pop', 1, 3, gameId: 'bubble_pop'),
    MissionTemplate('g_pairs', MissionKind.playGame, 'Play {n} rounds of Pixel Pairs', 1, 3, gameId: 'pixel_pairs'),
    MissionTemplate('g_echo', MissionKind.playGame, 'Play {n} rounds of Echo Tones', 1, 3, gameId: 'echo_tones'),
    MissionTemplate('g_flip', MissionKind.playGame, 'Solve {n} Light Flip puzzles', 1, 3, gameId: 'light_flip'),
    MissionTemplate('g_hunt', MissionKind.playGame, 'Play {n} rounds of Number Hunt', 1, 3, gameId: 'number_hunt'),
    MissionTemplate('g_drop', MissionKind.playGame, 'Play {n} rounds of Block Drop', 1, 2, gameId: 'block_drop'),
  ];

  static MissionTemplate? template(String id) {
    for (final t in pool) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Three missions for the local date [dateKey], deterministic per day and
  /// never two of the same kind.
  static List<MissionProgress> forDate(int dateKey) {
    final rng = SeededRng(dateKey * 7919 + 17);
    final shuffled = [...pool];
    rng.shuffle(shuffled);
    final picked = <MissionTemplate>[];
    final kinds = <MissionKind>{};
    for (final t in shuffled) {
      if (picked.length == 3) break;
      if (kinds.add(t.kind)) picked.add(t);
    }
    return [for (final t in picked) MissionProgress(templateId: t.id, target: rng.range(t.min, t.max))];
  }

  /// Advances missions with [event]. Returns missions that just completed.
  static List<MissionProgress> apply(List<MissionProgress> missions, MissionEvent event) {
    final completed = <MissionProgress>[];
    for (final m in missions) {
      if (m.done) continue;
      final t = template(m.templateId);
      if (t == null) continue;
      if (t.category != null && t.category != event.category) continue;
      if (t.gameId != null && t.gameId != event.gameId) continue;
      final r = event.result;
      final inc = switch (t.kind) {
        MissionKind.stars => r.cleared ? r.stars : 0,
        MissionKind.clears => r.cleared ? 1 : 0,
        MissionKind.perfect => r.stars == 3 ? 1 : 0,
        MissionKind.playGame => r.completed ? 1 : 0,
      };
      if (inc == 0) continue;
      m.progress = (m.progress + inc).clamp(0, m.target);
      if (m.done) completed.add(m);
    }
    return completed;
  }
}
