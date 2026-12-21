import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_battle.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_bot.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_units.dart';

/// Lays out a camp and a squad, and keeps the draft only if a simple bot wins
/// it with every starter hero and no potion, under the mission's own rules.
abstract final class TacticsGenerator {
  static const defaultTurns = 10;

  /// A mission may not ask for less than this: foes start four rows away.
  static const minTurns = 4;

  static final List<UnitStats> starters = [
    for (final c in HeroClass.values) UnitStats.fromHero(HeroContext.starter(c)),
  ];

  static int tierOf(LevelConfig c) => (c.difficulty * 29).round();

  static int squadSize(int tier) => tier < 5 ? 2 : (tier < 14 ? 3 : (tier < 24 ? 4 : 5));

  static TacticsLevel generate(LevelConfig config) => generateCounted(config).$1;

  /// Also returns how many drafts were needed (for tests).
  static (TacticsLevel, int) generateCounted(LevelConfig config) {
    final rng = SeededRng(config.seed);
    final tier = tierOf(config);
    final asked = config.mission?['turns'];
    final maxTurns = asked == null ? defaultTurns : asked.clamp(minTurns, 20);
    final safe = config.mission?['safe'] == 1;
    for (var attempt = 1; ; attempt++) {
      // After many unlucky drafts, send a foe home so this always ends.
      final squad = (squadSize(tier) - (attempt - 1) ~/ 40).clamp(1, 5);
      final draft = _draft(rng, tier, squad);
      if (draft == null) continue;
      TacticsLevel make(int par) => TacticsLevel(
        terrain: draft.terrain,
        team: draft.team,
        foes: draft.foes,
        difficulty: config.difficulty,
        maxTurns: maxTurns,
        par: par,
        safe: safe,
      );
      final trials = [for (final s in starters) TacticsBot.play(make(0), s)];
      if (!trials.every((b) => b.won)) continue;
      final turns = [for (final b in trials) b.turn]..sort();
      // Not over at once, and winnable without a nap even for the bot.
      final good = turns.last >= (tier < 5 ? 2 : 3) && trials.any((b) => b.naps == 0);
      if (good || attempt > 40) return (make((turns[1] + 1).clamp(1, maxTurns)), attempt);
    }
  }

  static ({List<Terrain> terrain, List<int> team, List<(UnitKind, int)> foes})? _draft(
    SeededRng rng,
    int tier,
    int squad,
  ) {
    const n = TacticsLevel.cells;
    final cells = List.generate(n, (i) => i);
    rng.shuffle(cells);
    final rocks = 2 + tier ~/ 12;
    final bushes = 3 + tier ~/ 10;
    final mud = tier < 3 ? 0 : 2 + tier ~/ 10;
    final terrain = List.filled(n, Terrain.grass);
    for (var i = 0; i < rocks + bushes + mud; i++) {
      terrain[cells[i]] = i < rocks ? Terrain.rock : (i < rocks + bushes ? Terrain.bush : Terrain.mud);
    }
    if (!_connected(terrain)) return null;
    List<int> pick(int fromRow, int count) => rng.sample([
      for (var c = fromRow * TacticsLevel.size; c < (fromRow + 2) * TacticsLevel.size; c++)
        if (terrain[c] != Terrain.rock) c,
    ], count);

    final kinds = [UnitKind.sock, if (tier >= 2) UnitKind.conker, if (tier >= 7) UnitKind.pillow];
    final squadKinds = [
      if (tier % 10 == 9) UnitKind.kettle,
      if (tier == 2 || tier == 3) UnitKind.conker,
      if (tier == 7 || tier == 8) UnitKind.pillow,
    ];
    while (squadKinds.length < squad) {
      squadKinds.add(rng.pick(kinds));
    }
    final team = pick(4, 3);
    final spots = pick(0, squad);
    if (team.length < 3 || spots.length < squad) return null;
    return (terrain: terrain, team: team, foes: [for (var i = 0; i < squad; i++) (squadKinds[i], spots[i])]);
  }

  static bool _connected(List<Terrain> t) {
    final start = t.indexWhere((x) => x != Terrain.rock);
    final seen = {start};
    final stack = [start];
    while (stack.isNotEmpty) {
      for (final n in TacticsLevel.neighbours(stack.removeLast())) {
        if (t[n] != Terrain.rock && seen.add(n)) stack.add(n);
      }
    }
    return seen.length == t.where((x) => x != Terrain.rock).length;
  }
}
