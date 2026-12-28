import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_logic.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_sprites.dart';

class TonePairsView extends StatefulWidget {
  const TonePairsView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<TonePairsView> createState() => TonePairsViewState();
}

@visibleForTesting
class TonePairsViewState extends GameLoopState<TonePairsView> {
  late final TonePairs game = TonePairs(TonePairsGenerator.generate(widget.config));

  /// Hints start on with shape mode or without sound, and can be switched.
  late bool hints = scope.shapeMode || !scope.audio.sfxEnabled;
  double _finishIn = -1;
  double _ring = 0;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    var dirty = game.update(dt);
    if (_ring > 0) {
      _ring -= dt;
      dirty = true;
    }
    if (_finishIn > 0) {
      _finishIn -= dt;
      if (_finishIn <= 0) _finish();
    }
    if (dirty) setState(() {});
  }

  void _open(int i) {
    if (scope.paused.value) return;
    final e = game.open(i);
    if (e == ToneEvent.ignored) return;
    final note = game.level.pitches[game.level.cards[i]];
    scope
      ..audio.playNotes('tone_$note', toneNotes(note))
      ..haptic(e == ToneEvent.match || e == ToneEvent.complete ? Haptic.medium : Haptic.light);
    if (e == ToneEvent.complete) _finishIn = 1.3;
    if (e == ToneEvent.match || e == ToneEvent.complete) scope.progress.value = game.found / game.level.pairs;
    _ring = 0.5;
    setState(() {});
  }

  void _finish() {
    stopLoop();
    scope.sfx(Sfx.success);
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: game.starsFor(widget.config.tight(0.2)),
        score: game.score,
        time: scope.elapsed,
        stats: {'turns': game.turns, 'pairs': game.level.pairs},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = game.level;
    final rows = (l.cards.length / l.columns).ceil();
    final size = l.columns == 4 ? 38.0 : 46.0;
    final muted = !scope.audio.sfxEnabled;
    return ColoredBox(
      color: pc(P.navy),
      child: SizedBox(
        width: 180,
        height: 320,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 6, 0),
              child: Row(
                children: [
                  PixelText('PAIRS ${game.found}/${l.pairs}', color: pc(P.lilac)),
                  const Spacer(),
                  GestureDetector(
                    key: const ValueKey('tone_hints'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      scope.sfx(Sfx.select);
                      setState(() => hints = !hints);
                    },
                    child: Container(
                      height: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      color: pc(hints ? P.teal : P.ink),
                      child: PixelText('HINTS', color: pc(hints ? P.navy : P.grey)),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var y = 0; y < rows; y++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var x = 0; x < l.columns && y * l.columns + x < l.cards.length; x++)
                            GestureDetector(
                              key: ValueKey('tone_${y * l.columns + x}'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _open(y * l.columns + x),
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: CustomPaint(
                                  size: Size(size, size),
                                  painter: _BellPainter(
                                    open: game.isOpen(y * l.columns + x),
                                    matched: game.matched[y * l.columns + x],
                                    swing: game.isOpen(y * l.columns + x) && _ring > 0 && !scope.reduceMotion
                                        ? (_ring * 14).floor() % 2 * 2 - 1
                                        : 0,
                                    // Higher notes fill more of the bar.
                                    level: hints ? l.height(y * l.columns + x) : null,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            PixelText(
              muted
                  ? 'Sound is off: use the bars'
                  : (l.singles > 0 ? 'Two bells have no partner' : 'Find the same notes'),
              size: 7,
              color: pc(muted ? P.orange : P.grey),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class _BellPainter extends CustomPainter {
  const _BellPainter({required this.open, required this.matched, required this.swing, required this.level});

  final bool open;
  final bool matched;
  final int swing;

  /// Height of the hint bar, only ever shown on a ringing or found bell.
  final double? level;

  @override
  void paint(Canvas canvas, Size size) {
    final p = pixelPaint(pc(matched ? P.forest : (open ? P.slate : P.ink)));
    canvas.drawRect(Offset.zero & size, p);
    p.color = pc(matched ? P.green : (open ? P.yellow : P.slate));
    strokeRectPx(canvas, Offset.zero & size, p);
    final x = ((size.width - 16) / 2).roundToDouble();
    final y = ((size.height - 16) / 2).roundToDouble();
    SpriteAtlas.instance.draw(canvas, ToneSprites.bell, x + swing, y);
    if (open || matched) {
      p.color = pc(P.white);
      canvas
        ..drawRect(Rect.fromLTWH(x - 3, y + 4, 1, 5), p)
        ..drawRect(Rect.fromLTWH(x + 18, y + 4, 1, 5), p);
    }
    final l = level;
    if (l != null && (open || matched)) {
      final h = size.height - 6;
      final fill = (h * l).roundToDouble();
      p.color = pc(P.navy);
      canvas.drawRect(Rect.fromLTWH(size.width - 6, 3, 3, h), p);
      p.color = pc(P.teal);
      canvas.drawRect(Rect.fromLTWH(size.width - 6, 3 + h - fill, 3, fill), p);
    }
  }

  @override
  bool shouldRepaint(_BellPainter old) =>
      old.open != open || old.matched != matched || old.swing != swing || old.level != level;
}
