import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/depth/modifier_sprites.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/overlays.dart';

/// A small picture with a frame, for one modifier.
class ModifierBadge extends StatelessWidget {
  const ModifierBadge(this.modifier, {super.key, this.cell = 3});

  final LevelModifier modifier;
  final double cell;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(cell),
    decoration: BoxDecoration(
      color: pc(P.navy),
      border: Border.all(color: pc(modifier.color), width: cell > 2 ? kPx : 1),
    ),
    child: SpriteView(ModifierSprites.icons[modifier]!, cell: cell),
  );
}

/// The card before a level that is special: a Gate, or one with modifiers.
class LevelIntro extends StatelessWidget {
  const LevelIntro({required this.game, required this.config, required this.onDone, super.key, this.note});

  final MiniGame game;
  final LevelConfig config;
  final VoidCallback onDone;
  final String? note;

  static bool wanted(LevelConfig c) => c.isGate || c.modifiers.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final inWorld = config.mode == LevelMode.normal || config.mode == LevelMode.hard;
    final theme = inWorld ? WorldThemes.of(game.category, config.levelIndex ~/ kWorldLevels) : null;
    final title = switch (config.mode) {
      LevelMode.daily => 'DAILY CHALLENGE',
      LevelMode.endless || LevelMode.gauntlet => 'ROUND ${config.levelIndex + 1}',
      LevelMode.hard => 'HARD ${config.levelIndex + 1}',
      _ => 'LEVEL ${config.levelIndex + 1}',
    };
    return ShellOverlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (theme != null) ...[
            PixelText(theme.name.toUpperCase(), color: pc(theme.accent), align: TextAlign.center),
            const SizedBox(height: 8),
          ],
          PixelText(title, size: 12, color: pc(P.yellow), align: TextAlign.center),
          if (config.isGate) ...[
            const SizedBox(height: 12),
            const Center(child: SpriteView(ModifierSprites.gate, cell: 4)),
            const SizedBox(height: 8),
            PixelText('THE GATE', size: 10, color: pc(P.sand), align: TextAlign.center),
          ],
          for (final m in config.modifiers) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                ModifierBadge(m),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PixelText(m.label, color: pc(m.color)),
                      const SizedBox(height: 4),
                      PixelText(game.modifierText(m), size: 7),
                    ],
                  ),
                ),
              ],
            ),
          ],
          if (note != null) ...[const SizedBox(height: 14), PixelText(note!, height: 2)],
          const SizedBox(height: 20),
          PixelButton(label: 'START', onPressed: onDone, color: pc(P.green), sfx: Sfx.select, expand: true),
        ],
      ),
    );
  }
}
