import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Today's three games: one Calm, one Focus or Memory, one Play or
/// Adventure. Never Casino.
List<String> dailyMixFor(int dateKey, List<MiniGame> games) {
  final rng = SeededRng(dateKey * 31 + 5);
  List<String> ids(bool Function(GameCategory) f) => [
    for (final g in games)
      if (f(g.category)) g.id,
  ];
  final calm = ids((c) => c == GameCategory.calm);
  final brain = ids((c) => c == GameCategory.focus || c == GameCategory.memory);
  final play = ids((c) => c == GameCategory.play || c == GameCategory.adventure);
  return [
    if (calm.isNotEmpty) rng.pick(calm),
    if (brain.isNotEmpty) rng.pick(brain),
    if (play.isNotEmpty) rng.pick(play),
  ];
}
