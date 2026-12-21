import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_levels.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_logic.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_painter.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class RuneGateView extends StatefulWidget {
  const RuneGateView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<RuneGateView> createState() => RuneGateViewState();
}

class RuneGateViewState extends GameLoopState<RuneGateView> {
  late final int index = (widget.config.mission?['level'] ?? widget.config.levelIndex).clamp(0, runeLevels.length - 1);
  late final RuneGateLogic logic = _create();
  late final RuneLayout layout = RuneLayout(logic.level);
  late HeroContext hero;

  /// The position before the last step, for sliding between cells.
  RuneState? from;
  double animT = 0;
  bool faceLeft = false;
  int? pressed;
  double _pressT = 0;
  int? _queued;
  double _finishTimer = -1;
  Offset _drag = Offset.zero;
  bool _dragFromButton = false;

  static const animTime = 0.09;

  RuneGateLogic _create() {
    final data = runeLevels[index];
    final limit = widget.config.mission?['moves'];
    // A limit below the shortest solution would be a dead end.
    return RuneGateLogic(RuneLevel.fromData(data), moveLimit: limit == null ? null : math.max(limit, data.moves));
  }

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    hero = scope.hero!;
  }

  @override
  void tick(double dt) {
    if (animT > 0) {
      animT -= dt;
      if (animT <= 0) {
        final next = _queued;
        _queued = null;
        if (next != null) _step(next);
      }
    }
    if (_pressT > 0) {
      _pressT -= dt;
      if (_pressT <= 0) pressed = null;
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) {
        stopLoop();
        widget.onFinish(logic.result(scope.elapsed));
      }
    }
    setState(() {});
  }

  void _input(int dir) {
    if (animT > 0) {
      _queued = dir;
    } else {
      _step(dir);
    }
  }

  void _step(int dir) {
    if (logic.over) return;
    if (dir == 1) faceLeft = false;
    if (dir == 3) faceLeft = true;
    final before = logic.state;
    final litBefore = logic.beam.lit.length;
    final move = logic.step(dir);
    if (move == RuneMove.blocked) {
      scope.sfx(Sfx.bump);
      return;
    }
    from = before;
    if (!scope.reduceMotion) animT = animTime;
    switch (move) {
      case RuneMove.walk:
        scope.sfx(Sfx.tick);
      case RuneMove.push:
        scope
          ..sfx(Sfx.tap)
          ..haptic(Haptic.light);
      case RuneMove.turn:
        scope
          ..sfx(Sfx.select)
          ..haptic(Haptic.select);
      case RuneMove.lever:
        scope
          ..sfx(Sfx.whoosh)
          ..haptic(Haptic.select);
      case RuneMove.through || RuneMove.blocked:
        break;
    }
    if (logic.beam.lit.length > litBefore) {
      scope.sfx(logic.gateOpen ? Sfx.star : Sfx.chime3);
      flash();
    }
    _progress();
    if (logic.solved) {
      scope
        ..sfx(Sfx.success)
        ..haptic(Haptic.heavy);
      _finishTimer = 0.7;
    } else if (logic.outOfMoves) {
      _finishTimer = 1;
    }
  }

  void _progress() {
    final crystals = logic.level.crystals.length;
    scope.progress.value = ((logic.solved ? 1 : 0) + logic.beam.lit.length) / (crystals + 1);
  }

  void _press(int button) {
    pressed = button;
    _pressT = 0.1;
    if (button < 4) {
      _input(button);
    } else {
      _queued = null;
      animT = 0;
      if (button == 4) {
        scope.sfx(logic.undo() ? Sfx.whoosh : Sfx.bump);
      } else if (logic.canUndo) {
        logic.restart();
        scope
          ..sfx(Sfx.whoosh)
          ..haptic(Haptic.select);
      }
      from = null;
      _progress();
    }
    setState(() {});
  }

  void _panUpdate(DragUpdateDetails d) {
    if (_dragFromButton) return;
    _drag += d.delta;
    if (_drag.dx.abs() < 14 && _drag.dy.abs() < 14) return;
    _input(_drag.dx.abs() > _drag.dy.abs() ? (_drag.dx > 0 ? 1 : 3) : (_drag.dy > 0 ? 2 : 0));
    _drag = Offset.zero;
  }

  @override
  Widget build(BuildContext context) {
    final limit = logic.moveLimit;
    final String goal;
    if (limit == null) {
      goal = 'GOAL ${RuneGateLogic.goalFor(logic.level.optimalMoves)}';
    } else {
      goal = 'LEFT ${limit - logic.moves}';
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) {
        final b = RuneLayout.button(d.localPosition);
        if (b != null) _press(b);
      },
      onPanStart: (d) {
        _drag = Offset.zero;
        final b = RuneLayout.button(d.localPosition);
        _dragFromButton = b != null;
        if (b != null) _press(b);
      },
      onPanUpdate: _panUpdate,
      child: Stack(
        children: [
          CustomPaint(size: kGameSize, painter: RunePainter(this)),
          Positioned(left: 4, top: 3, child: PixelText('MOVES ${logic.moves}')),
          Positioned(right: 4, top: 3, child: PixelText(goal, color: pc(P.yellow))),
          Positioned(
            left: 0,
            right: 0,
            top: 16,
            child: PixelText(
              logic.outOfMoves ? 'OUT OF MOVES' : runeLevels[index].name,
              align: TextAlign.center,
              maxLines: 1,
              color: pc(P.sand),
            ),
          ),
        ],
      ),
    );
  }
}
