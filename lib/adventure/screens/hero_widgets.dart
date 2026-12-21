import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/gear.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

/// Extra 8x8 icons for Adventure menus.
abstract final class AdventureIcons {
  static const Sprite gold = [
    '..7777..',
    '.777776.',
    '77466776',
    '77677776',
    '77677776',
    '77466776',
    '.777776.',
    '..6666..',
  ];
  static const Sprite potion = [
    '...ff...',
    '..3443..',
    '...43...',
    '..4553..',
    '.455553.',
    '.555d53.',
    '.555553.',
    '..3333..',
  ];
  static const Sprite tent = [
    '...4....',
    '...66...',
    '..6676..',
    '..6776..',
    '.667176.',
    '.671176.',
    '66711766',
    '99999999',
  ];
  static const Sprite map = [
    'ee..eeee',
    'eeeeeeee',
    'e8ee5e5e',
    'e88ee5ee',
    'eeeb5e5e',
    'eebbeeee',
    'eeeeeeee',
    'eeee..ee',
  ];
}

class GoldLabel extends ConsumerWidget {
  const GoldLabel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gold = ref.watch(progressProvider.select((p) => p.hero.gold));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SpriteView(AdventureIcons.gold, cell: 2.5),
        const SizedBox(width: 6),
        PixelText('$gold', size: 10, color: pc(P.yellow)),
        const SizedBox(width: 8),
      ],
    );
  }
}

/// `HP 14  ATK 5  DEF 4  SPD 3`, wrapping on narrow screens.
class StatLine extends StatelessWidget {
  const StatLine(this.stats, {super.key, this.bonus = false});

  final HeroStats stats;

  /// Shows only non-zero values, with a plus sign.
  final bool bonus;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 4,
    children: [
      for (final (label, v, color) in [
        ('HP', stats.hp, P.red),
        ('ATK', stats.atk, P.orange),
        ('DEF', stats.def, P.teal),
        ('SPD', stats.spd, P.green),
      ])
        if (!bonus || v != 0) PixelText('$label ${bonus ? '+' : ''}$v', size: 7, color: pc(color)),
    ],
  );
}

class HeroPortrait extends StatelessWidget {
  const HeroPortrait({required this.look, super.key, this.cell = 4, this.animate = true});

  final HeroLook look;
  final double cell;
  final bool animate;

  @override
  Widget build(BuildContext context) =>
      AnimatedSprite(frames: [look.idle, look.walk], cell: cell, frameMs: 420, animate: animate);
}

/// The three classes, shown the first time Adventure opens and when changing.
class ClassPicker extends ConsumerWidget {
  const ClassPicker({super.key, this.onPicked});

  final VoidCallback? onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PixelText('CHOOSE YOUR HERO', size: 12, color: pc(P.yellow), align: TextAlign.center),
      const SizedBox(height: 8),
      PixelText('You can change class any time.', color: pc(P.grey), align: TextAlign.center),
      const SizedBox(height: 16),
      for (final cls in HeroClass.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PixelButton(
            color: pc(P.ink),
            semanticLabel: cls.label,
            onPressed: () {
              ref.read(heroServiceProvider).chooseClass(cls);
              onPicked?.call();
            },
            child: Row(
              children: [
                SpriteView(HeroLook.build(cls).idle, cell: 4),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PixelText(cls.label.toUpperCase(), size: 10, color: pc(P.yellow)),
                      const SizedBox(height: 4),
                      PixelText(cls.blurb, size: 7, color: pc(P.grey)),
                      const SizedBox(height: 8),
                      StatLine(cls.base),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

String gearTitle(GearItem g, int upgrade) => upgrade == 0 ? g.name : '${g.name} +$upgrade';
