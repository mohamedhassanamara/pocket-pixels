import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/story/dialogue_view.dart';
import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/adventure/story/story_models.dart';
import 'package:pocket_pixels/adventure/story/story_progress.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/games/shared/game_shell.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

enum _Step { intro, play, outro }

/// Plays one story node: dialogue, then the mission, then closing dialogue.
class StoryNodeScreen extends ConsumerStatefulWidget {
  const StoryNodeScreen({required this.node, super.key});

  final StoryPlace node;

  @override
  ConsumerState<StoryNodeScreen> createState() => _StoryNodeScreenState();
}

class _StoryNodeScreenState extends ConsumerState<StoryNodeScreen> {
  late _Step _step = place.node.intro.isEmpty ? _Step.play : _Step.intro;

  StoryPlace get place => widget.node;

  void _afterIntro() {
    if (place.node.kind != NodeKind.scene) {
      setState(() => _step = _Step.play);
      return;
    }
    const seen = LevelResult(completed: true, stars: 3, score: 0, time: Duration.zero);
    ref.read(progressProvider.notifier).recordStory(place.reward, seen);
    _leave();
  }

  void _afterPlay() {
    if (place.node.outro.isEmpty) {
      _leave();
    } else {
      setState(() => _step = _Step.outro);
    }
  }

  /// Back to the map, or on to the credits after the last boss.
  void _leave() {
    if (!mounted) return;
    if (StoryProgress.after(place.id) == null) {
      context.pushReplacement('/credits');
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/story');
    }
  }

  Widget _dialogue(List<Line> lines, VoidCallback onDone) {
    final p = ref.watch(progressProvider);
    return DialogueView(
      key: ValueKey(_step),
      chapter: place.chapter,
      lines: lines,
      look: HeroLook.of(p.hero),
      heroName: p.hero.name,
      instant: p.settings.reduceMotion,
      onLine: () => ref.read(audioServiceProvider).play(Sfx.tick),
      onDone: onDone,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Typed links cannot skip ahead.
    if (!StoryProgress.isUnlocked(ref.read(progressProvider).story, place.id)) {
      return _dialogue(const [Line(Speaker.fern, 'We are not there yet! Let us follow the path.')], () {
        context.canPop() ? context.pop() : context.go('/story');
      });
    }
    return switch (_step) {
      _Step.intro => _dialogue(place.node.intro, _afterIntro),
      _Step.outro => _dialogue(place.node.outro, _leave),
      _Step.play => GameShell(
        game: gameById(place.node.gameId!)!,
        levelIndex: place.node.levelIndex,
        story: StoryRun(
          config: place.node.config,
          label: place.node.kind == NodeKind.boss
              ? 'CH${place.chapter.number} BOSS'
              : 'CH${place.chapter.number}-${place.index + 1}',
          record: (r) => ref.read(progressProvider.notifier).recordStory(place.reward, r),
          onContinue: _afterPlay,
        ),
      ),
    };
  }
}

/// Total number of nodes, for progress labels.
int get storyNodeCount => StoryData.places.length;
