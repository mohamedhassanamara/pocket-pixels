import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_pairs/pixel_pairs_logic.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class PixelPairsView extends StatefulWidget {
  const PixelPairsView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<PixelPairsView> createState() => _PixelPairsViewState();
}

class _PixelPairsViewState extends GameLoopState<PixelPairsView> {
  late final PixelPairsLogic logic = PixelPairsLogic(PixelPairsGenerator.generate(widget.config));
  final Map<int, double> _flipAnim = {}; // card -> seconds remaining
  double _hideTimer = 0;
  double _finishTimer = -1;
  late _Layout _layout;

  static const flipTime = 0.12;
  static const swapTime = 0.55;
  (int, int)? _swapped;
  double _swapTimer = 0;

  @override
  void initState() {
    super.initState();
    _layout = _Layout(logic.level.cols, logic.level.rows);
    startLoop();
  }

  @override
  void tick(double dt) {
    var dirty = _flipAnim.isNotEmpty;
    _flipAnim.updateAll((_, v) => v - dt);
    _flipAnim.removeWhere((_, v) => v <= 0);
    if (_swapTimer > 0) {
      _swapTimer -= dt;
      if (_swapTimer <= 0) _swapped = null;
      dirty = true;
    }
    if (_hideTimer > 0) {
      _hideTimer -= dt;
      if (_hideTimer <= 0) {
        for (final i in [logic.first, logic.second]) {
          if (i != null) _flipAnim[i] = flipTime;
        }
        _swapped = logic.hideMismatch();
        if (_swapped != null) {
          _swapTimer = swapTime;
          scope.sfx(Sfx.whoosh);
        }
        dirty = true;
      }
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) {
        stopLoop();
        final pairs = logic.level.pairs;
        final time = scope.elapsed;
        widget.onFinish(
          LevelResult(
            completed: true,
            stars: PixelPairsLogic.stars(logic.mismatches, pairs, tight: widget.config.tight(0.3)),
            score: PixelPairsLogic.score(logic.mismatches, pairs, time),
            time: time,
            stats: {'mismatches': logic.mismatches, 'accuracy': pairs / math.max(1, pairs + logic.mismatches)},
          ),
        );
      }
    }
    if (dirty || shakeOffset != Offset.zero) setState(() {});
  }

  void _tap(Offset pos) {
    if (_swapTimer > 0) return;
    final i = _layout.hit(pos);
    if (i == null) return;
    final outcome = logic.flip(i);
    if (outcome == FlipOutcome.ignored) return;
    _flipAnim[i] = flipTime;
    switch (outcome) {
      case FlipOutcome.first:
        scope.sfx(Sfx.tap);
      case FlipOutcome.match:
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.light);
        scope.progress.value = logic.matchedPairs / logic.level.pairs;
        if (logic.done) _finishTimer = 0.6;
      case FlipOutcome.mismatch:
        scope
          ..sfx(Sfx.bump)
          ..haptic(Haptic.select);
        _hideTimer = 0.75 * widget.config.pace;
        shake(1, 0.15);
      case FlipOutcome.ignored:
        break;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: CustomPaint(
        size: kGameSize,
        painter: _PairsPainter(logic, _layout, Map.of(_flipAnim), shakeOffset, _swapped, 1 - _swapTimer / swapTime),
      ),
    );
  }
}

class _Layout {
  _Layout(this.cols, this.rows) {
    cell = math.min(32, math.min((kGameSize.width - 8) ~/ cols, (kGameSize.height - 40) ~/ rows)).toDouble();
    left = ((kGameSize.width - cols * cell) / 2).floorToDouble();
    top = ((kGameSize.height - rows * cell) / 2).floorToDouble();
  }

  final int cols;
  final int rows;
  late final double cell;
  late final double left;
  late final double top;

  Rect rect(int i) => Rect.fromLTWH(left + (i % cols) * cell + 1, top + (i ~/ cols) * cell + 1, cell - 2, cell - 2);

  int? hit(Offset p) {
    final c = ((p.dx - left) / cell).floor();
    final r = ((p.dy - top) / cell).floor();
    if (c < 0 || r < 0 || c >= cols || r >= rows) return null;
    return r * cols + c;
  }
}

class _PairsPainter extends CustomPainter {
  _PairsPainter(this.logic, this.layout, this.anim, this.shake, this.swapped, this.swapT);

  /// Two cards trading places, and how far along they are.
  final (int, int)? swapped;
  final double swapT;

  final PixelPairsLogic logic;
  final _Layout layout;
  final Map<int, double> anim;
  final Offset shake;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    final border = pixelPaint(pc(P.white));
    final glow = pixelPaint(pc(P.yellow));
    final back = pixelPaint(pc(P.lilac));
    final backDot = pixelPaint(pc(P.ink));
    final face = pixelPaint(pc(P.ink));
    final done = pixelPaint(pc(P.forest));
    for (var i = 0; i < logic.level.cards.length; i++) {
      if (logic.level.cards[i] < 0) continue;
      var r = layout.rect(i);
      final moving = swapped != null && (i == swapped!.$1 || i == swapped!.$2);
      if (moving) {
        final from = layout.rect(i == swapped!.$1 ? swapped!.$2 : swapped!.$1);
        final at = Offset.lerp(from.topLeft, r.topLeft, swapT.clamp(0, 1))!;
        r = Offset(at.dx.roundToDouble(), at.dy.roundToDouble()) & r.size;
      }
      final t = anim[i];
      if (t != null) {
        // 3-frame squash: full -> half -> sliver.
        final frame = ((1 - t / _PixelPairsViewState.flipTime) * 3).floor().clamp(0, 2);
        final w = (r.width * const [0.25, 0.6, 1.0][frame]).roundToDouble();
        r = Rect.fromLTWH((r.center.dx - w / 2).roundToDouble(), r.top, w, r.height);
      }
      final up = logic.isFaceUp(i);
      canvas.drawRect(r, up ? (logic.matched[i] ? done : face) : back);
      strokeRectPx(canvas, r, moving ? glow : border);
      if (!up) {
        canvas.drawRect(Rect.fromLTWH(r.center.dx.floorToDouble() - 1, r.center.dy.floorToDouble() - 1, 2, 2), backDot);
      } else if (t == null || r.width >= 16) {
        final scale = layout.cell >= 22 ? 2.0 : 1.0;
        final s = 8 * scale;
        drawSymbol(
          canvas,
          logic.cards[i],
          (r.center.dx - s / 2).floorToDouble(),
          (r.center.dy - s / 2).floorToDouble(),
          scale: scale,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PairsPainter old) => true;
}
