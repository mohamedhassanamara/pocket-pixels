import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_logic.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_sprites.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class QuickCountView extends StatefulWidget {
  const QuickCountView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<QuickCountView> createState() => QuickCountViewState();
}

@visibleForTesting
class QuickCountViewState extends GameLoopState<QuickCountView> {
  late final QuickCount game = QuickCount(QuickCountGenerator.generate(widget.config));

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    final e = game.update(dt);
    if (e == CountEvent.none) return;
    switch (e) {
      case CountEvent.flash:
        scope.sfx(Sfx.whoosh);
      case CountEvent.hidden:
        scope.sfx(Sfx.tick);
      case CountEvent.finished:
        _finish();
      case CountEvent.none || CountEvent.right || CountEvent.wrong || CountEvent.next:
        break;
    }
    scope.progress.value = game.index / game.level.rounds.length;
    setState(() {});
  }

  void _answer(int n) {
    if (scope.paused.value) return;
    final e = game.answer(n);
    if (e == CountEvent.none) return;
    final right = e == CountEvent.right;
    scope
      ..sfx(right ? Sfx.success : Sfx.fail)
      ..haptic(right ? Haptic.light : Haptic.medium);
    setState(() {});
  }

  void _finish() {
    stopLoop();
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: game.stars,
        score: game.score,
        time: scope.elapsed,
        stats: {'accuracy': (game.accuracy * 100).round(), 'correct': game.correct},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final round = game.round;
    final feedback = game.phase == CountPhase.feedback;
    final right = game.picked == round.answer;
    final show = game.phase == CountPhase.flash || feedback;
    final line = switch (game.phase) {
      CountPhase.ready => 'Get ready',
      CountPhase.flash => 'Count them!',
      CountPhase.answer => 'How many?',
      CountPhase.feedback => right ? 'Yes, ${round.answer}!' : 'It was ${round.answer}',
      CountPhase.done => '',
    };
    return ColoredBox(
      color: pc(P.navy),
      child: SizedBox(
        width: 180,
        height: 320,
        child: Column(
          children: [
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PixelText('COUNT', color: pc(P.sand)),
                const SizedBox(width: 6),
                CustomPaint(size: const Size(16, 16), painter: _One(round.target)),
                const SizedBox(width: 10),
                PixelText(
                  '${game.index + 1 > game.level.rounds.length ? game.index : game.index + 1}'
                  '/${game.level.rounds.length}',
                ),
              ],
            ),
            const SizedBox(height: 6),
            CustomPaint(
              size: const Size(168, 176),
              painter: _Crowd(round, visible: show, mark: feedback),
            ),
            const SizedBox(height: 8),
            PixelText(line, color: pc(feedback ? (right ? P.green : P.orange) : P.white)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final n in round.choices)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _answer(n),
                      child: Container(
                        key: ValueKey('count_$n'),
                        width: 36,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: pc(
                            feedback && n == round.answer
                                ? P.green
                                : feedback && n == game.picked
                                ? P.red
                                : game.phase == CountPhase.answer
                                ? P.blue
                                : P.ink,
                          ),
                          border: Border.all(color: pc(game.phase == CountPhase.answer ? P.white : P.slate)),
                        ),
                        child: game.phase == CountPhase.answer || feedback
                            ? PixelText('$n', size: 16)
                            : PixelText('?', color: pc(P.slate)),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _One extends CustomPainter {
  const _One(this.animal);

  final int animal;

  @override
  void paint(Canvas canvas, Size size) => SpriteAtlas.instance.draw(canvas, CountSprites.animals[animal], 0, 0);

  @override
  bool shouldRepaint(_One old) => old.animal != animal;
}

class _Crowd extends CustomPainter {
  const _Crowd(this.round, {required this.visible, required this.mark});

  final CountRound round;
  final bool visible;

  /// Frames the counted animals while the answer is shown.
  final bool mark;

  @override
  void paint(Canvas canvas, Size size) {
    final p = pixelPaint(pc(P.ink));
    canvas.drawRect(Offset.zero & size, p);
    p.color = pc(P.slate);
    strokeRectPx(canvas, Offset.zero & size, p);
    if (!visible) {
      // A drawn curtain while the crowd is hidden.
      for (var x = 4; x < size.width - 4; x += 8) {
        canvas.drawRect(Rect.fromLTWH(x.toDouble(), 4, 3, size.height - 8), p);
      }
      return;
    }
    for (final (i, a) in round.cells.indexed) {
      if (a < 0) continue;
      final col = i % QuickCountGenerator.cols;
      final row = i ~/ QuickCountGenerator.cols;
      // A fixed little offset per cell, so rows never look like a table.
      final x = 6.0 + col * 27 + (i * 5) % 7;
      final y = 6.0 + row * 28 + (i * 3) % 7;
      SpriteAtlas.instance.draw(canvas, CountSprites.animals[a], x, y);
      if (mark && a == round.target) {
        p.color = pc(P.yellow);
        strokeRectPx(canvas, Rect.fromLTWH(x - 2, y - 2, 20, 20), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Crowd old) => old.round != round || old.visible != visible || old.mark != mark;
}
