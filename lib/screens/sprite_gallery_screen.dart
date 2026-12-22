import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/depth/map_sprites.dart';
import 'package:pocket_pixels/games/depth/modifier_sprites.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/pets.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

/// Debug view of every sprite and the palette.
class SpriteGalleryScreen extends StatelessWidget {
  const SpriteGalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sprites = <Sprite>[
      ...Sprites.all,
      ...Sprites.moods,
      ...ModifierSprites.all,
      ...MapSprites.all,
      for (final p in Pets.all) ...p.frames,
      for (final g in gameRegistry) ...[g.iconSprite, ...g.sprites],
    ];
    return PixelScaffold(
      title: 'SPRITES',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('PALETTE'),
          Wrap(
            children: [
              for (var i = 0; i < 16; i++)
                Container(
                  width: 36,
                  height: 36,
                  color: pc(i),
                  alignment: Alignment.center,
                  child: PixelText(i.toRadixString(16), color: pc(i == P.white ? P.navy : P.white)),
                ),
            ],
          ),
          SectionTitle('SPRITES (${sprites.length})'),
          Wrap(spacing: 12, runSpacing: 12, children: [for (final s in sprites) SpriteView(s, cell: 3)]),
        ],
      ),
    );
  }
}
