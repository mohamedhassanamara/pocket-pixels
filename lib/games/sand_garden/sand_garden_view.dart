import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_logic.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_painter.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class SandGardenView extends StatefulWidget {
  const SandGardenView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<SandGardenView> createState() => _SandGardenViewState();
}

class _SandGardenViewState extends GameLoopState<SandGardenView> {
  late final SandLogic logic = SandLogic(SandGardenGenerator.generate(widget.config));
  bool _stoneMode = false;
  bool _raking = false;
  bool _reached = false;
  bool _finished = false;
  double _sinceSound = 1;
  (double, double) _last = (0, 0);

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    _sinceSound += dt;
    if (logic.level.endless && loopTime >= SandGardenGenerator.endlessSeconds) _finish();
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    stopLoop();
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: SandGardenGenerator.stars(),
        score: SandGardenGenerator.score(logic.level.endless ? 0 : logic.coverage, logic.placedStones),
        time: scope.elapsed,
        stats: {'coverage': (logic.coverage * 100).round(), 'stones': logic.placedStones, 'raked': logic.rakedCount},
      ),
    );
  }

  void _down(PointerDownEvent e) {
    if (_finished || !SandLayout.inSand(e.localPosition)) return;
    final cellPos = SandLayout.toCells(e.localPosition);
    if (_stoneMode) {
      final placed = logic.toggleStone(cellPos.$1.floor(), cellPos.$2.floor());
      scope
        ..sfx(placed ? Sfx.bump : Sfx.tap)
        ..haptic(Haptic.light);
      setState(() {});
      return;
    }
    _raking = true;
    _last = cellPos;
    _rakeTo(cellPos);
  }

  void _move(PointerMoveEvent e) {
    if (!_raking || _finished) return;
    _rakeTo(SandLayout.toCells(e.localPosition));
  }

  void _rakeTo((double, double) to) {
    logic.rake(_last.$1, _last.$2, to.$1, to.$2);
    _last = to;
    if (_sinceSound > 0.35) {
      scope.sfx(Sfx.whoosh);
      _sinceSound = 0;
    }
    if (!logic.level.endless) {
      scope.progress.value = (logic.coverage / logic.level.threshold).clamp(0.0, 1.0);
      if (!_reached && logic.canFinish) {
        _reached = true;
        scope
          ..sfx(Sfx.chime4)
          ..haptic(Haptic.medium);
      }
    }
    setState(() {});
  }

  Widget _button(String label, Color color, VoidCallback onTap, {double width = 56}) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      width: width,
      height: 22,
      alignment: Alignment.center,
      color: color,
      child: PixelText(label, color: pc(P.navy)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final endless = logic.level.endless;
    final pct = (logic.coverage * 100).floor();
    final goal = (logic.level.threshold * 100).round();
    return Stack(
      children: [
        Positioned.fill(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: (_) => _raking = false,
            onPointerCancel: (_) => _raking = false,
            child: CustomPaint(painter: SandPainter(logic)),
          ),
        ),
        Positioned(
          left: 4,
          top: SandLayout.barTop,
          child: _button(_stoneMode ? 'STONE' : 'RAKE', pc(_stoneMode ? P.grey : P.sand), () {
            scope.sfx(Sfx.select);
            setState(() => _stoneMode = !_stoneMode);
          }),
        ),
        Positioned(
          left: 62,
          right: 62,
          top: SandLayout.barTop + 6,
          child: IgnorePointer(
            child: PixelText(endless ? 'ZEN' : '$pct/$goal%', align: TextAlign.center, color: pc(P.lilac)),
          ),
        ),
        if (logic.canFinish) Positioned(right: 4, top: SandLayout.barTop, child: _button('DONE', pc(P.teal), _finish)),
      ],
    );
  }
}
