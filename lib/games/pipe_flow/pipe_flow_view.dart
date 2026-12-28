import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_logic.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_painter.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class PipeFlowView extends StatefulWidget {
  const PipeFlowView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<PipeFlowView> createState() => _PipeFlowViewState();
}

class _PipeFlowViewState extends GameLoopState<PipeFlowView> {
  late final PipeFlowLogic logic = PipeFlowLogic.forConfig(widget.config);
  late final PipeLayout layout = PipeLayout(logic.level.size);
  late final int par = logic.level.par;
  int _active = -1;
  double _activeTime = 0;
  double _finishIn = -1;

  static const _finishTime = 1.3;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  int get _wave => _finishIn < 0 || scope.reduceMotion ? -2 : ((_finishTime - _finishIn) * 22).floor();

  @override
  void tick(double dt) {
    var dirty = shakeOffset != Offset.zero;
    if (_activeTime > 0) {
      _activeTime -= dt;
      if (_activeTime <= 0) {
        _active = -1;
        dirty = true;
      }
    }
    if (_finishIn > 0) {
      _finishIn -= dt;
      dirty = true;
      if (_finishIn <= 0) {
        stopLoop();
        final time = scope.elapsed;
        widget.onFinish(
          LevelResult(
            completed: true,
            stars: PipeFlowLogic.stars(logic.moves, par, tight: _tight),
            score: PipeFlowLogic.score(logic.moves, par, time),
            time: time,
            stats: {'moves': logic.moves, 'hints': logic.hints},
          ),
        );
      }
    }
    if (dirty) setState(() {});
  }

  double get _tight => widget.config.tight(0.25);

  void _tap(Offset p) {
    if (scope.paused.value || _finishIn > 0) return;
    if (PipeLayout.hintButton.contains(p)) {
      final cell = logic.hint();
      if (cell >= 0) _changed(cell, Sfx.chime2, 0.6);
      return;
    }
    final cell = layout.hit(p);
    if (cell == null) return;
    final before = logic.wateredCount;
    switch (logic.tap(cell)) {
      case PipeTap.ignored:
        break;
      case PipeTap.bolted:
        scope.sfx(Sfx.bump);
        shake(1, 0.1);
      case PipeTap.turned || PipeTap.solved:
        _changed(cell, logic.wateredCount > before ? Sfx.select : Sfx.tick, 0.12);
    }
  }

  void _changed(int cell, Sfx sound, double highlight) {
    _active = cell;
    _activeTime = highlight;
    scope.progress.value = logic.progress;
    if (logic.solved) {
      _finishIn = _finishTime;
      scope
        ..sfx(Sfx.success)
        ..haptic(Haptic.medium);
    } else {
      scope
        ..sfx(sound)
        ..haptic(Haptic.select);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    const hint = PipeLayout.hintButton;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: Stack(
        children: [
          CustomPaint(
            size: kGameSize,
            painter: PipePainter(
              logic: logic,
              layout: layout,
              shapeMode: scope.shapeMode,
              activeCell: _active,
              wave: _wave,
              shake: shakeOffset,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 20,
            child: Column(
              children: [
                PixelText('FLOWERS ${logic.wateredCount}/${logic.outlets.length}'),
                const SizedBox(height: 4),
                PixelText(
                  'TURNS ${logic.moves}  GOAL ${PipeFlowLogic.threeStars(par, tight: _tight)}',
                  color: pc(logic.moves <= PipeFlowLogic.threeStars(par, tight: _tight) ? P.grey : P.orange),
                ),
              ],
            ),
          ),
          Positioned.fromRect(
            rect: hint,
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: pc(P.ink),
                border: Border.all(color: pc(P.slate)),
              ),
              child: PixelText('HINT', color: pc(P.yellow)),
            ),
          ),
        ],
      ),
    );
  }
}
