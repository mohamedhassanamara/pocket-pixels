import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(progressProvider).settings;
    final ctrl = ref.read(progressProvider.notifier);
    Widget toggle(String label, String hint, bool value, void Function(Settings, bool) set) =>
        _ToggleRow(label: label, hint: hint, value: value, onChanged: (v) => ctrl.updateSettings((x) => set(x, v)));
    return PixelScaffold(
      title: 'SETTINGS',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('SOUND'),
          toggle('MUSIC', 'Calm sounds and Adventure tunes', s.music, (x, v) => x.music = v),
          toggle('SOUND FX', 'Chiptune effects', s.sfx, (x, v) => x.sfx = v),
          toggle('HAPTICS', 'Vibration feedback', s.haptics, (x, v) => x.haptics = v),
          const SectionTitle('ACCESSIBILITY'),
          toggle('REDUCE MOTION', 'No shake, flashes or wipes', s.reduceMotion, (x, v) => x.reduceMotion = v),
          toggle('SHAPE MODE', 'Shapes alongside colours (colorblind)', s.shapeMode, (x, v) => x.shapeMode = v),
          toggle('HIGH CONTRAST', 'Stronger palette', s.highContrast, (x, v) => x.highContrast = v),
          const SectionTitle('WELLBEING'),
          toggle('MOOD CHECK-IN', 'Optional faces before/after Calm games', s.moodCheckIn, (x, v) => x.moodCheckIn = v),
          const SectionTitle('ADVENTURE CONTROLS'),
          _ChoiceRow(
            label: 'PAD SIZE',
            hint: 'Direction pad and buttons',
            value: const ['SMALL', 'MEDIUM', 'LARGE'][s.padSize],
            onTap: () => ctrl.updateSettings((x) => x.padSize = (x.padSize + 1) % 3),
          ),
          _ChoiceRow(
            label: 'PAD HEIGHT',
            hint: 'Distance from the lower edge',
            value: const ['LOW', 'MIDDLE', 'HIGH'][s.padLift],
            onTap: () => ctrl.updateSettings((x) => x.padLift = (x.padLift + 1) % 3),
          ),
          toggle('SWAP SIDES', 'Buttons left, directions right', s.padSwap, (x, v) => x.padSwap = v),
          toggle('TILT TO STEER', 'Turn the phone instead of the wheel', s.tilt, (x, v) => x.tilt = v),
          const SectionTitle('CASINO'),
          toggle(
            'HIDE CASINO CATEGORY',
            'Removes Casino and chips from the app',
            s.hideCasino,
            (x, v) => x.hideCasino = v,
          ),
          if (!s.hideCasino)
            toggle(
              'SESSION REMINDER',
              'A gentle note every 15 minutes of Casino',
              s.sessionReminder,
              (x, v) => x.sessionReminder = v,
            ),
          const SectionTitle('DATA'),
          PixelButton(
            label: 'RESET PROGRESS',
            color: pc(P.red),
            expand: true,
            onPressed: () async {
              final ok = await showPixelDialog<bool>(
                context,
                title: 'RESET?',
                body: PixelText(
                  'This erases all stars, XP, coins, missions, cosmetics, Adventure campaigns and everything else. '
                  'It cannot be undone.${s.hideCasino ? '' : ' Your chip balance stays as it is.'}',
                  height: 2,
                  align: TextAlign.center,
                ),
                actions: [
                  PixelButton(label: 'CANCEL', color: pc(P.slate), onPressed: () => Navigator.of(context).pop(false)),
                  PixelButton(label: 'RESET', color: pc(P.red), onPressed: () => Navigator.of(context).pop(true)),
                ],
              );
              if (ok ?? false) await ctrl.resetAll();
            },
          ),
          const SectionTitle('ABOUT'),
          PixelPanel(
            child: PixelText(
              'Pocket Pixels v1.0\n${gameCountLabel()}. Offline. No ads, no accounts, no tracking.\n\n'
              'Font: Press Start 2P by CodeMan38, SIL Open Font License 1.1.',
              height: 2,
            ),
          ),
          const SizedBox(height: 8),
          PixelButton(
            label: 'LICENSES',
            color: pc(P.slate),
            expand: true,
            onPressed: () => showLicensePage(context: context, applicationName: 'Pocket Pixels'),
          ),
          const SizedBox(height: 8),
          PixelButton(
            label: 'SPRITE GALLERY',
            color: pc(P.slate),
            expand: true,
            onPressed: () => context.push('/gallery'),
          ),
        ],
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.label, required this.hint, required this.value, required this.onTap});

  final String label;
  final String hint;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: PixelButton(
      color: pc(P.ink),
      semanticLabel: '$label, $value',
      onPressed: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PixelText(label, size: 8),
                const SizedBox(height: 4),
                PixelText(hint, size: 6, color: pc(P.grey)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PixelText(value, color: pc(P.yellow)),
        ],
      ),
    ),
  );
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({required this.label, required this.hint, required this.value, required this.onChanged});

  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        toggled: value,
        label: label,
        child: PixelButton(
          color: pc(P.ink),
          onPressed: () => onChanged(!value),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PixelText(label, size: 8),
                    const SizedBox(height: 4),
                    PixelText(hint, size: 6, color: pc(P.grey)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 48,
                height: 24,
                padding: const EdgeInsets.all(kPx),
                decoration: BoxDecoration(
                  color: value ? pc(P.green) : pc(P.navy),
                  border: Border.all(color: pc(P.white), width: kPx),
                ),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(width: 14, color: pc(P.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
