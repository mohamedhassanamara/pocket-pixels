import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// Completes a front-facing sprite from its left half.
Sprite mirrored(List<String> half) => [for (final r in half) r + r.split('').reversed.join()];

/// The sprite seen from the other side.
Sprite flipped(Sprite s) => [for (final r in s) r.split('').reversed.join()];

/// Swaps palette digits: `recolored(s, '58', 'b7')` turns 5 into b and 8 into 7.
Sprite recolored(Sprite s, String from, String to) {
  assert(from.length == to.length, 'one new digit per old one');
  final map = {for (var i = 0; i < from.length; i++) from[i]: to[i]};
  return [for (final r in s) r.split('').map((c) => map[c] ?? c).join()];
}

/// A sprite with both of its directions, so drawing never has to flip.
class Facing {
  Facing(this.right) : left = flipped(right);

  final Sprite right;
  final Sprite left;

  Sprite of({required bool left}) => left ? this.left : right;
}
