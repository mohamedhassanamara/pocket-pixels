import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/sprite_tools.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';

/// The medal of a rank.
class RankMedal extends StatelessWidget {
  const RankMedal(this.rank, {super.key, this.cell = 2});

  final Mastery rank;
  final double cell;

  static final Map<Mastery, Sprite> _sprites = {
    for (final m in Mastery.values) m: recolored(Sprites.medal, '3', m.color.toRadixString(16)),
  };

  @override
  Widget build(BuildContext context) => Semantics(
    label: rank == Mastery.none ? 'No rank' : '${rank.label} rank',
    child: SpriteView(_sprites[rank]!, cell: cell),
  );
}
