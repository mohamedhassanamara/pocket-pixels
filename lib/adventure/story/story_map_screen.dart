import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/screens/hero_widgets.dart';
import 'package:pocket_pixels/adventure/story/map_scenery.dart';
import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/adventure/story/story_models.dart';
import 'package:pocket_pixels/adventure/story/story_node_screen.dart';
import 'package:pocket_pixels/adventure/story/story_progress.dart';
import 'package:pocket_pixels/adventure/story/story_state.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/boss_duel/boss_data.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

/// The overworld: six regions with a winding path of nodes.
class StoryMapScreen extends ConsumerStatefulWidget {
  const StoryMapScreen({super.key});

  @override
  ConsumerState<StoryMapScreen> createState() => _StoryMapScreenState();
}

class _StoryMapScreenState extends ConsumerState<StoryMapScreen> {
  final GlobalKey _currentKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _currentKey.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(progressProvider);
    if (!p.hero.chosen) {
      return PixelScaffold(title: 'STORY MODE', accent: GameCategory.adventure.accent, body: const ClassPicker());
    }
    final done = StoryData.places.where((n) => p.story.isDone(n.id)).length;
    return PixelScaffold(
      title: 'STORY MODE',
      accent: GameCategory.adventure.accent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: PixelBar(value: done / storyNodeCount, color: pc(P.yellow)),
              ),
              const SizedBox(width: 10),
              PixelText('$done/$storyNodeCount'),
            ],
          ),
          const SizedBox(height: 12),
          for (final c in StoryData.chapters) ...[
            _Region(
              chapter: c,
              story: p.story,
              look: HeroLook.of(p.hero),
              currentKey: _currentKey,
              animate: !p.settings.reduceMotion,
            ),
            const SizedBox(height: 12),
          ],
          if (p.story.isDone('c6-boss'))
            PixelButton(label: 'CREDITS', color: pc(P.slate), expand: true, onPressed: () => context.push('/credits')),
        ],
      ),
    );
  }
}

class _Region extends StatelessWidget {
  const _Region({
    required this.chapter,
    required this.story,
    required this.look,
    required this.currentKey,
    required this.animate,
  });

  final StoryChapter chapter;
  final StoryState story;
  final HeroLook look;
  final GlobalKey currentKey;
  final bool animate;

  static const _rowHeight = 72.0;
  static const _node = 48.0;

  /// Path positions: three per row, snaking left-right then right-left.
  static Offset position(int i, double width) {
    final row = i ~/ 3;
    final col = row.isEven ? i % 3 : 2 - i % 3;
    final wobble = i.isEven ? 0.0 : 12.0;
    return Offset(width * (0.24 + col * 0.26), 32 + row * _rowHeight + wobble);
  }

  @override
  Widget build(BuildContext context) {
    final open = StoryProgress.chapterOpen(story, chapter);
    final current = StoryProgress.current(story);
    return PixelPanel(
      padding: const EdgeInsets.all(kPx),
      border: open ? pc(P.white) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: PixelText(
                    '${chapter.number}. ${chapter.name.toUpperCase()}',
                    size: 10,
                    color: open ? pc(P.yellow) : pc(P.grey),
                  ),
                ),
                if (StoryProgress.chapterDone(story, chapter)) const SpriteView(Sprites.star, cell: 2),
                if (!open) const SpriteView(Sprites.lock, cell: 2),
              ],
            ),
          ),
          if (open)
            LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth;
                return SizedBox(
                  height: _rowHeight * 3 + 8,
                  child: Stack(
                    children: [
                      Positioned.fill(child: CustomPaint(painter: SceneryPainter(chapter, cell: 3))),
                      Positioned.fill(child: CustomPaint(painter: _PathPainter(chapter))),
                      for (var i = 0; i < chapter.nodes.length; i++)
                        Positioned(
                          key: chapter.nodeId(i) == current?.id ? currentKey : null,
                          left: position(i, w).dx - _node / 2,
                          top: position(i, w).dy - _node / 2,
                          width: _node,
                          height: _node,
                          child: _NodeButton(
                            place: StoryPlace(chapter, i),
                            stars: story.nodes[chapter.nodeId(i)] ?? 0,
                            unlocked: StoryProgress.isUnlocked(story, chapter.nodeId(i)),
                            isCurrent: chapter.nodeId(i) == current?.id,
                            look: look,
                            animate: animate,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _NodeButton extends StatelessWidget {
  const _NodeButton({
    required this.place,
    required this.stars,
    required this.unlocked,
    required this.isCurrent,
    required this.look,
    required this.animate,
  });

  final StoryPlace place;
  final int stars;
  final bool unlocked;
  final bool isCurrent;
  final HeroLook look;
  final bool animate;

  Sprite get _icon => switch (place.node.kind) {
    NodeKind.scene => Sprites.question,
    NodeKind.mission => gameById(place.node.gameId!)?.iconSprite ?? Sprites.question,
    NodeKind.boss => BossData.all[place.chapter.bossIndex].sprite,
  };

  @override
  Widget build(BuildContext context) {
    final boss = place.node.kind == NodeKind.boss;
    return Semantics(
      button: true,
      enabled: unlocked,
      label: '${place.node.title}, ${unlocked ? '$stars stars' : 'locked'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: unlocked ? () => context.push('/story/${place.id}') : null,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: pc(unlocked ? P.ink : P.navy),
                border: Border.all(
                  color: pc(
                    isCurrent
                        ? P.yellow
                        : boss
                        ? P.red
                        : P.white,
                  ),
                  width: kPx,
                ),
              ),
              child: unlocked
                  ? SizedBox.square(dimension: 32, child: FittedBox(child: SpriteView(_icon, cell: 2)))
                  : const SpriteView(Sprites.lock, cell: 2),
            ),
            if (isCurrent)
              Positioned(
                top: -20,
                child: IgnorePointer(
                  child: HeroPortrait(look: look, cell: 2, animate: animate),
                ),
              ),
            if (stars > 0 && place.node.kind != NodeKind.scene)
              Positioned(
                bottom: -4,
                child: Row(children: [for (var i = 0; i < stars; i++) const SpriteView(Sprites.star, cell: 1.5)]),
              ),
          ],
        ),
      ),
    );
  }
}

/// Dotted square stones between the nodes.
class _PathPainter extends CustomPainter {
  const _PathPainter(this.chapter);

  final StoryChapter chapter;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = pc(chapter.path);
    for (var i = 0; i + 1 < chapter.nodes.length; i++) {
      final a = _Region.position(i, size.width);
      final b = _Region.position(i + 1, size.width);
      final steps = math.max(1, (b - a).distance ~/ 12);
      for (var s = 0; s <= steps; s++) {
        final at = Offset.lerp(a, b, s / steps)!;
        canvas.drawRect(Rect.fromLTWH((at.dx / 3).floor() * 3 - 3, (at.dy / 3).floor() * 3 - 3, 6, 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => old.chapter != chapter;
}
