import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_logic.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_painter.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class PixelPaintView extends StatefulWidget {
  const PixelPaintView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<PixelPaintView> createState() => _PixelPaintViewState();
}

class _PixelPaintViewState extends GameLoopState<PixelPaintView> {
  late final PaintLogic logic = PaintLogic(PixelPaintGenerator.generate(widget.config));
  late final PaintLayout layout = PaintLayout(logic.level);
  double _finishIn = -1;
  double _sinceTick = 1;
  bool _inGrid = false;
  Offset _last = Offset.zero;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    _sinceTick += dt;
    if (_finishIn > 0) {
      _finishIn -= dt;
      if (_finishIn <= 0) _finish();
    }
  }

  void _finish() {
    stopLoop();
    final cells = logic.level.paintable;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: PixelPaintGenerator.stars(),
        score: PixelPaintGenerator.score(cells),
        time: scope.elapsed,
        stats: {'cells': cells},
      ),
    );
  }

  void _down(PointerDownEvent e) {
    if (logic.done) return;
    final legend = layout.legendHit(e.localPosition);
    if (legend != null) {
      _inGrid = false;
      if (!logic.numberDone(legend)) {
        logic.select(legend);
        scope
          ..sfx(Sfx.select)
          ..haptic(Haptic.select);
        setState(() {});
      }
      return;
    }
    _inGrid = true;
    _last = e.localPosition;
    _paintAt(_last);
  }

  /// Paints along the whole segment so fast drags don't skip cells.
  void _move(PointerMoveEvent e) {
    if (!_inGrid || logic.done) return;
    final to = e.localPosition;
    final steps = math.max(1, ((to - _last).distance / (layout.cell / 2)).ceil());
    for (var k = 1; k <= steps && !logic.done; k++) {
      _paintAt(Offset.lerp(_last, to, k / steps)!);
    }
    _last = to;
  }

  void _paintAt(Offset p) {
    final cell = layout.cellAt(p);
    if (cell == null || !logic.paint(cell)) return;
    if (_sinceTick > 0.06) {
      scope.sfx(Sfx.tick);
      _sinceTick = 0;
    }
    scope.progress.value = logic.progress;
    if (logic.numberDone(logic.selected)) {
      if (logic.done) {
        scope
          ..sfx(Sfx.chime5)
          ..haptic(Haptic.medium);
        _finishIn = 1.4;
      } else {
        scope
          ..sfx(chimes[logic.selected % chimes.length])
          ..haptic(Haptic.light);
        logic.select(math.max(0, logic.nextOpen()));
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: PaintPainter(logic, layout))),
          Positioned(
            left: 0,
            right: 0,
            top: layout.titleTop,
            child: PixelText(
              logic.done ? logic.level.picture.name : '? ? ?',
              align: TextAlign.center,
              color: pc(P.sand),
            ),
          ),
        ],
      ),
    );
  }
}
