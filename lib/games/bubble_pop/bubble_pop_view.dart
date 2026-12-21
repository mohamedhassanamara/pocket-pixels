import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_flame.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_logic.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_sprites.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';

class BubblePopView extends StatefulWidget {
  const BubblePopView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<BubblePopView> createState() => _BubblePopViewState();
}

class _BubblePopViewState extends State<BubblePopView> {
  late final BubbleField field = BubbleField(BubblePopGenerator.generate(widget.config));
  late final ValueNotifier<int> _count = ValueNotifier(field.level.endless ? 0 : field.remaining);
  late GameScope _scope;
  BubblePopFlame? _game;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = GameScope.of(context);
    _game ??= BubblePopFlame(
      field: field,
      pausedListenable: _scope.paused,
      showGlyphs: _scope.shapeMode || field.level.byGlyph,
      reduceMotion: _scope.reduceMotion,
      onDone: _finish,
    );
  }

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  void _finish() {
    if (_finished || !mounted) return;
    _finished = true;
    final time = _scope.elapsed;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: BubblePopGenerator.stars(),
        score: BubblePopGenerator.score(targets: field.targetsPopped, others: field.otherPopped),
        time: time,
        stats: {'popped': field.popped, 'targets': field.targetsPopped},
      ),
    );
  }

  void _tap(Offset p) {
    if (_finished || _scope.paused.value) return;
    final outcome = field.tap(p.dx, p.dy);
    if (outcome == PopOutcome.miss) return;
    _scope.sfx(Sfx.pop);
    if (outcome == PopOutcome.target) {
      _scope.haptic(Haptic.light);
      _scope.progress.value = field.progress;
      if (field.done) _scope.sfx(Sfx.chime3);
    }
    _count.value = field.level.endless ? field.popped : field.remaining;
  }

  @override
  Widget build(BuildContext context) {
    final level = field.level;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _tap(d.localPosition),
            child: GameWidget(game: _game!),
          ),
        ),
        Positioned(
          left: 4,
          top: 4,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.fromLTRB(3, 3, 5, 2),
              color: pc(P.navy),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!level.endless) ...[
                    CustomPaint(
                      size: const Size(16, 16),
                      painter: _TargetPainter(level, showGlyph: _scope.shapeMode),
                    ),
                    const SizedBox(width: 4),
                  ],
                  ValueListenableBuilder<int>(
                    valueListenable: _count,
                    builder: (context, n, _) => PixelText(level.endless ? 'POPPED $n' : 'POP $n', color: pc(P.white)),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (level.endless)
          Positioned(
            right: 4,
            top: 2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _finish,
              child: Container(
                width: 40,
                height: 22,
                alignment: Alignment.center,
                color: pc(P.teal),
                child: PixelText('DONE', color: pc(P.navy)),
              ),
            ),
          ),
      ],
    );
  }
}

class _TargetPainter extends CustomPainter {
  _TargetPainter(this.level, {required this.showGlyph});

  final BubblePopLevel level;

  /// Bubbles only carry symbols on colour levels in shape mode; match that.
  final bool showGlyph;

  @override
  void paint(Canvas canvas, Size size) {
    if (level.byGlyph) {
      drawTinted(canvas, bubbleBig, 0, 0, pc(P.white));
      drawSymbol(canvas, level.target, 4, 4, color: pc(P.white));
    } else {
      drawTinted(canvas, bubbleBig, 0, 0, pc(level.target));
      if (showGlyph) drawSymbol(canvas, BubblePopLevel.glyphForColor(level.target), 4, 4, color: pc(level.target));
    }
  }

  @override
  bool shouldRepaint(_TargetPainter old) => old.level != level || old.showGlyph != showGlyph;
}
