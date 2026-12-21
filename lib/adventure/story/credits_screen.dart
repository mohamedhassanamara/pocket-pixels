import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/screens/hero_widgets.dart';
import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

/// Credits that scroll by themselves and can also be dragged.
class CreditsScreen extends ConsumerStatefulWidget {
  const CreditsScreen({super.key});

  @override
  ConsumerState<CreditsScreen> createState() => _CreditsScreenState();
}

class _CreditsScreenState extends ConsumerState<CreditsScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = ref.read(progressProvider);
      if (p.story.isDone('c6-boss') && !p.story.creditsSeen) {
        ref.read(progressProvider.notifier).update((p) => p.story.creditsSeen = true);
      }
      if (p.settings.reduceMotion || !_scroll.hasClients) return;
      final distance = _scroll.position.maxScrollExtent;
      _scroll.animateTo(
        distance,
        duration: Duration(milliseconds: 1 + distance * 28 ~/ 1),
        curve: Curves.linear,
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(progressProvider);
    final motion = !p.settings.reduceMotion;
    final height = MediaQuery.sizeOf(context).height;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: motion ? height * 0.6 : 40),
                    for (final (role, name) in StoryData.credits) ...[
                      PixelText(role, color: pc(P.grey), align: TextAlign.center),
                      const SizedBox(height: 10),
                      PixelText(
                        name.replaceAll('{hero}', p.hero.name),
                        size: 12,
                        color: pc(P.yellow),
                        align: TextAlign.center,
                      ),
                      const SizedBox(height: 44),
                    ],
                    Center(
                      child: HeroPortrait(look: HeroLook.of(p.hero), cell: 6, animate: motion),
                    ),
                    SizedBox(height: motion ? height * 0.3 : 40),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: PixelButton(
                label: 'THE END',
                color: pc(P.green),
                expand: true,
                onPressed: () => context.canPop() ? context.pop() : context.go('/story'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
