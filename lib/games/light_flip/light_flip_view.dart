import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/light_flip/light_flip_logic.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class LightFlipView extends StatefulWidget {
  const LightFlipView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<LightFlipView> createState() => _LightFlipViewState();
}

class _LightFlipViewState extends GameLoopState<LightFlipView> {
  late final LightFlipLogic logic = LightFlipLogic(LightFlipGenerator.generate(widget.config));
  late final _Layout _layout = _Layout(logic.size);
  late final List<double> _pop = List.filled(logic.lights.length, 0);
  double _finishTimer = -1;
  double _winTime = -1;
  bool _animating = false;

  static const popTime = 0.1;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    var dirty = false;
    if (_animating) {
      _animating = false;
      for (var i = 0; i < _pop.length; i++) {
        if (_pop[i] > 0) {
          _pop[i] -= dt;
          _animating = true;
        }
      }
      dirty = true;
    }
    if (_winTime >= 0) {
      _winTime += dt;
      dirty = true;
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) {
        stopLoop();
        final time = scope.elapsed;
        final optimal = logic.level.optimal;
        widget.onFinish(
          LevelResult(
            completed: true,
            stars: LightFlipLogic.stars(logic.moves, optimal),
            score: LightFlipLogic.score(logic.moves, optimal, time),
            time: time,
            stats: {'moves': logic.moves, 'optimal': optimal},
          ),
        );
      }
    }
    if (dirty) setState(() {});
  }

  void _tap(Offset pos) {
    final i = _layout.hit(pos);
    if (i == null || !logic.press(i)) return;
    if (!scope.reduceMotion) {
      for (final j in logic.affected(i)) {
        _pop[j] = popTime;
      }
      _animating = true;
    }
    final total = logic.lights.length;
    scope.progress.value = (total - logic.litCount) / total;
    if (logic.solved) {
      scope
        ..sfx(Sfx.success)
        ..haptic(Haptic.medium);
      flash();
      _winTime = 0;
      _finishTimer = 0.8;
    } else {
      scope
        ..sfx(logic.lights[i] ? Sfx.select : Sfx.tap)
        ..haptic(Haptic.light);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final par = logic.level.optimal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: Stack(
        children: [
          CustomPaint(size: kGameSize, painter: _FlipPainter(logic, _layout, _pop, _winTime, flashing)),
          Positioned(left: 8, top: 12, child: PixelText('MOVES ${logic.moves}', color: pc(P.white))),
          Positioned(right: 8, top: 12, child: PixelText('PAR $par', color: pc(P.yellow))),
          Positioned(
            left: 0,
            right: 0,
            top: _layout.top + _layout.cell * logic.size + 14,
            child: PixelText('TURN ALL LIGHTS OFF', size: 8, color: pc(P.grey), align: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

class _Layout {
  _Layout(this.size) {
    cell = math.min(40, (kGameSize.width - 8) ~/ size).toDouble();
    left = ((kGameSize.width - size * cell) / 2).floorToDouble();
    top = ((kGameSize.height - size * cell) / 2).floorToDouble() - 8;
  }

  final int size;
  late final double cell;
  late final double left;
  late final double top;

  Rect rect(int i) => Rect.fromLTWH(left + (i % size) * cell + 1, top + (i ~/ size) * cell + 1, cell - 2, cell - 2);

  int? hit(Offset p) {
    final c = ((p.dx - left) / cell).floor();
    final r = ((p.dy - top) / cell).floor();
    if (c < 0 || r < 0 || c >= size || r >= size) return null;
    return r * size + c;
  }
}

class _FlipPainter extends CustomPainter {
  _FlipPainter(this.logic, this.layout, this.pop, this.winTime, this.flashing);

  final LightFlipLogic logic;
  final _Layout layout;
  final List<double> pop;
  final double winTime;
  final bool flashing;

  static final Paint _fill = pixelPaint();
  static final Paint _edge = pixelPaint();

  @override
  void paint(Canvas canvas, Size size) {
    final board = Rect.fromLTWH(
      layout.left - 3,
      layout.top - 3,
      layout.cell * layout.size + 6,
      layout.cell * layout.size + 6,
    );
    canvas.drawRect(board, _fill..color = pc(P.ink));
    strokeRectPx(canvas, board, _edge..color = pc(flashing ? P.white : P.slate));
    final symScale = layout.cell >= 34 ? 2.0 : 1.0;
    for (var i = 0; i < logic.lights.length; i++) {
      if (logic.level.isGap(i)) continue;
      var r = layout.rect(i);
      final t = pop[i];
      if (t > 0) {
        // 3-frame pop: shrunk -> slightly shrunk -> full.
        final frame = ((1 - t / _LightFlipViewState.popTime) * 3).floor().clamp(0, 2);
        r = r.deflate(const [4.0, 2.0, 0.0][frame]);
      }
      final on = logic.lights[i];
      if (winTime >= 0) {
        // Sweep a green wave across the cleared board.
        final wave = (winTime * 12).floor() - (i % layout.size + i ~/ layout.size);
        _fill.color = pc(wave >= 0 && wave < 3 ? P.green : P.navy);
      } else {
        _fill.color = pc(on ? P.yellow : P.navy);
      }
      canvas.drawRect(r, _fill);
      strokeRectPx(canvas, r, _edge..color = pc(on ? P.orange : P.slate));
      if (on) {
        canvas.drawRect(Rect.fromLTWH(r.left + 2, r.top + 2, 2, 2), _fill..color = pc(P.white));
        final s = 8 * symScale;
        drawTinted(
          canvas,
          Symbols.masks[3],
          (r.center.dx - s / 2).floorToDouble(),
          (r.center.dy - s / 2).floorToDouble(),
          pc(P.orange),
          scale: symScale,
        );
      } else {
        canvas.drawRect(
          Rect.fromLTWH(r.center.dx.floorToDouble() - 1, r.center.dy.floorToDouble() - 1, 2, 2),
          _fill..color = pc(P.slate),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FlipPainter old) => true;
}
