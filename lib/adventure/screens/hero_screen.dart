import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/gear.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/adventure/screens/adventure_hub_screen.dart';
import 'package:pocket_pixels/adventure/screens/hero_widgets.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

class HeroScreen extends ConsumerWidget {
  const HeroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final hero = p.hero;
    final service = ref.read(heroServiceProvider);
    return PixelScaffold(
      title: 'HERO',
      accent: GameCategory.adventure.accent,
      actions: const [GoldLabel()],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HeroCard(hero: hero, animate: !p.settings.reduceMotion),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  label: 'RENAME',
                  color: pc(P.slate),
                  expand: true,
                  onPressed: () => unawaited(_rename(context, ref, hero.name)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PixelButton(
                  label: 'CLASS',
                  color: pc(P.slate),
                  expand: true,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (c) => PixelScaffold(
                        title: 'CLASS',
                        accent: GameCategory.adventure.accent,
                        body: ClassPicker(onPicked: () => Navigator.of(c).pop()),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          for (final slot in GearSlot.values) ...[
            SectionTitle('${slot.label.toUpperCase()}S'),
            for (final g in Gear.all.where((g) => g.slot == slot && hero.gear.containsKey(g.id)))
              GearRow(
                item: g,
                upgrade: hero.gear[g.id]!,
                highlight: hero.equipped[slot] == g.id,
                trailing: hero.equipped[slot] == g.id
                    ? PixelText('ON', color: pc(P.yellow))
                    : PixelButton(label: 'WEAR', onPressed: () => service.equip(g.id)),
              ),
          ],
          const SectionTitle('SKINS'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in HeroSkins.all)
                if (hero.skins.contains(s.id))
                  PixelButton(
                    color: hero.skin == s.id ? pc(P.forest) : pc(P.ink),
                    semanticLabel: '${s.name} skin',
                    onPressed: () => service.wearSkin(s.id),
                    child: SpriteView(HeroLook.build(hero.cls, skin: s).idle, cell: 3),
                  ),
            ],
          ),
          const SizedBox(height: 12),
          PixelText('Find gear by beating bosses, levels and chapters.', size: 7, color: pc(P.grey), height: 1.7),
        ],
      ),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref, String current) async {
    final name = await showPixelDialog<String>(
      context,
      title: 'HERO NAME',
      body: _NameField(current),
      actions: const [],
    );
    if (name != null) ref.read(heroServiceProvider).rename(name);
  }
}

class _NameField extends StatefulWidget {
  const _NameField(this.initial);

  final String initial;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _text,
        maxLength: HeroState.maxNameLength,
        autocorrect: false,
        enableSuggestions: false,
        style: pixelStyle(size: 12),
        cursorColor: pc(P.yellow),
        decoration: InputDecoration(
          counterStyle: pixelStyle(size: 7, color: pc(P.grey)),
          enabledBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: pc(P.grey), width: kPx),
          ),
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: pc(P.yellow), width: kPx),
          ),
        ),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      const SizedBox(height: 12),
      PixelButton(
        label: 'SAVE',
        color: pc(P.green),
        expand: true,
        onPressed: () => Navigator.of(context).pop(_text.text),
      ),
    ],
  );
}

/// One gear piece with its bonus and an action on the right.
class GearRow extends StatelessWidget {
  const GearRow({required this.item, required this.upgrade, required this.trailing, super.key, this.highlight = false});

  final GearItem item;
  final int upgrade;
  final Widget trailing;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: PixelPanel(
      padding: const EdgeInsets.all(8),
      border: highlight ? pc(P.yellow) : null,
      child: Row(
        children: [
          SpriteView(item.sprite, cell: 4),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PixelText(gearTitle(item, upgrade)),
                const SizedBox(height: 6),
                StatLine(item.bonusAt(upgrade), bonus: true),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    ),
  );
}
