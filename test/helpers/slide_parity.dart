import 'package:pocket_pixels/games/slide_15/slide_15_logic.dart';

/// Whether [l] can be solved, whatever its goal: every slide swaps the gap with
/// a tile, so the parity of the shuffle has to match the way of the gap.
bool evenShuffle(Slide15Level l) {
  final goal = Slide15Generator.solved(l.size, descending: l.descending, route: l.route);
  final tiles = [...l.tiles];
  final (from, to) = (tiles.indexOf(0), goal.indexOf(0));
  final way = (from % l.size - to % l.size).abs() + (from ~/ l.size - to ~/ l.size).abs();
  var swaps = 0;
  for (var i = 0; i < tiles.length; i++) {
    while (tiles[i] != goal[i]) {
      final j = goal.indexOf(tiles[i]);
      final t = tiles[j];
      tiles[j] = tiles[i];
      tiles[i] = t;
      swaps++;
    }
  }
  return swaps.isEven == way.isEven;
}
