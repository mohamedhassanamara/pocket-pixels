import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/meta/achievements.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    final visible = [
      for (final a in Achievements.all)
        if (!a.casino || !p.settings.hideCasino) a,
      for (final a in Achievements.retired)
        if (p.achievements.contains(a.id)) a,
    ];
    final unlocked = {
      for (final a in visible)
        if (p.achievements.contains(a.id)) a.id,
    };
    final list = [...visible]..sort((a, b) => (unlocked.contains(b.id) ? 1 : 0) - (unlocked.contains(a.id) ? 1 : 0));
    return PixelScaffold(
      title: 'AWARDS ${unlocked.length}/${visible.length}',
      accent: pc(P.yellow),
      body: Column(
        children: [
          for (final a in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: PixelPanel(
                padding: const EdgeInsets.all(10),
                border: unlocked.contains(a.id) ? pc(P.yellow) : null,
                child: Row(
                  children: [
                    SpriteView(
                      unlocked.contains(a.id) ? Sprites.trophy : Sprites.lock,
                      cell: 3,
                      opacity: unlocked.contains(a.id) ? 1 : 0.5,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PixelText(a.title.toUpperCase(), color: unlocked.contains(a.id) ? pc(P.yellow) : pc(P.grey)),
                          const SizedBox(height: 4),
                          PixelText(a.description, size: 6, color: pc(P.grey)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
