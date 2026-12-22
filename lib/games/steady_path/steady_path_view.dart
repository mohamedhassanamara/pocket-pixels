import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/view_flip.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';
import 'package:pocket_pixels/games/steady_path/steady_path_logic.dart';

class SteadyPathView extends StatefulWidget {
  const SteadyPathView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<SteadyPathView> createState() => _SteadyPathViewState();
}

class _SteadyPathViewState extends GameLoopState<SteadyPathView> {
  late final SteadyLogic logic = SteadyLogic(SteadyGenerator.generate(widget.config));
  late final ui.Picture _maze = _buildMaze(logic.level);
  late final TextPainter _hint = _text('TOUCH START', P.green);
  late final TextPainter _resume = _text('PUT FINGER BACK', P.yellow);
  TextPainter? _hits;
  int _hitsShown = -1;
  double _wallTimer = 0;
  double _finishTimer = -1;
  int _lastReached = 0;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  static TextPainter _text(String s, int color) => TextPainter(
    text: TextSpan(
      text: s,
      style: pixelStyle(color: pc(color), height: 1),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  static ui.Picture _buildMaze(SteadyLevel level) {
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    final cs = level.cell.toDouble();
    final ox = level.originX.toDouble();
    final oy = level.originY.toDouble();
    final wall = pixelPaint(pc(P.slate));
    final dot = pixelPaint(pc(P.grey));
    final floor = pixelPaint(pc(P.navy));
    canvas.drawRect(Rect.fromLTWH(ox, oy, level.cols * cs, level.rows * cs), wall);
    // Studs on the walls so they read as solid.
    for (var r = 0; r < level.rows; r++) {
      for (var c = 0; c < level.cols; c++) {
        if (!level.isOpen(c, r)) canvas.drawRect(Rect.fromLTWH(ox + c * cs + 2, oy + r * cs + 2, 1, 1), dot);
      }
    }
    for (final (c, r) in level.path) {
      canvas.drawRect(Rect.fromLTWH(ox + c * cs, oy + r * cs, cs, cs), floor);
    }
    return rec.endRecording();
  }

  @override
  void dispose() {
    _maze.dispose();
    _hint.dispose();
    _resume.dispose();
    _hits?.dispose();
    super.dispose();
  }

  @override
  void tick(double dt) {
    var dirty = shakeOffset != Offset.zero;
    if (_wallTimer > 0) {
      _wallTimer -= dt;
      dirty = true;
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) _finish();
    }
    if (dirty) setState(() {});
  }

  void _finish() {
    stopLoop();
    final time = scope.elapsed;
    final cells = logic.level.path.length;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: SteadyLogic.stars(logic.touches, time, cells, tight: widget.config.tight(0.3) * widget.config.pace),
        score: SteadyLogic.score(logic.touches, time, cells),
        time: time,
        stats: {'touches': logic.touches, 'timeMs': time.inMilliseconds},
      ),
    );
  }

  void _handle(SteadyEvent e) {
    switch (e) {
      case SteadyEvent.started || SteadyEvent.resumed:
        scope.sfx(Sfx.select);
      case SteadyEvent.moved:
        // A soft tick every few cells of progress.
        if (logic.reached ~/ 4 > _lastReached ~/ 4) scope.sfx(Sfx.tick);
      case SteadyEvent.wall:
        scope
          ..sfx(Sfx.fail)
          ..haptic(Haptic.heavy);
        _wallTimer = 0.35;
        shake(3, 0.25);
      case SteadyEvent.finished:
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.light);
        _finishTimer = 0.5;
      case SteadyEvent.none:
        return;
    }
    _lastReached = logic.reached;
    scope.progress.value = logic.progress;
    setState(() {});
  }

  void _down(Offset p) => _handle(logic.down(p.dx, p.dy));

  void _move(Offset p) {
    // While waiting, sliding a held finger onto START also begins a run.
    final e = logic.state == SteadyState.waiting ? logic.down(p.dx, p.dy) : logic.move(p.dx, p.dy);
    _handle(e);
  }

  void _up() {
    logic.up();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_hitsShown != logic.touches) {
      _hits?.dispose();
      _hits = _text('WALL HITS ${logic.touches}', logic.touches == 0 ? P.grey : P.red);
      _hitsShown = logic.touches;
    }
    final banner = switch (logic.state) {
      SteadyState.waiting => _hint,
      SteadyState.lifted => _resume,
      SteadyState.tracing || SteadyState.done => _hits!,
    };
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => _down(e.localPosition),
      onPointerMove: (e) => _move(e.localPosition),
      onPointerUp: (_) => _up(),
      onPointerCancel: (_) => _up(),
      child: CustomPaint(
        size: kGameSize,
        painter: _SteadyPainter(
          logic: logic,
          maze: _maze,
          banner: banner,
          upside: ViewFlip.maybeOf(context)?.y ?? false,
          wallFlash: _wallTimer > 0,
          blink: (loopTime * 3).floor().isEven,
          shake: shakeOffset,
        ),
      ),
    );
  }
}

class _SteadyPainter extends CustomPainter {
  _SteadyPainter({
    required this.logic,
    required this.maze,
    required this.banner,
    required this.upside,
    required this.wallFlash,
    required this.blink,
    required this.shake,
  });

  final SteadyLogic logic;
  final ui.Picture maze;
  final TextPainter banner;

  /// The board is shown upside down, so the words turn back.
  final bool upside;
  final bool wallFlash;
  final bool blink;
  final Offset shake;

  static final Paint _fill = pixelPaint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (upside) {
      canvas
        ..translate(0, 24 + banner.height)
        ..scale(1, -1);
    }
    banner.paint(canvas, Offset((90 - banner.width / 2).roundToDouble(), 12));
    canvas.restore();
    canvas.translate(shake.dx, shake.dy);
    canvas.drawPicture(maze);
    final level = logic.level;
    final cs = level.cell.toDouble();
    final ox = level.originX.toDouble();
    final oy = level.originY.toDouble();
    final tracing = logic.state == SteadyState.tracing || logic.state == SteadyState.lifted;
    if (tracing || logic.state == SteadyState.done) {
      _fill.color = pc(P.blue);
      for (var i = 0; i <= logic.reached; i++) {
        final (c, r) = level.path[i];
        canvas.drawRect(Rect.fromLTWH(ox + c * cs + 2, oy + r * cs + 2, cs - 4, cs - 4), _fill);
      }
    }
    final (sc, sr) = level.path.first;
    final (ec, er) = level.path.last;
    // START pad blinks while waiting for a touch.
    _fill.color = pc(logic.state == SteadyState.waiting && blink ? P.white : P.green);
    canvas.drawRect(Rect.fromLTWH(ox + sc * cs + 1, oy + sr * cs + 1, cs - 2, cs - 2), _fill);
    // END pad: yellow/navy checker flag.
    final half = (cs / 2).floorToDouble();
    for (var q = 0; q < 4; q++) {
      _fill.color = pc(q == 0 || q == 3 ? P.yellow : P.orange);
      canvas.drawRect(Rect.fromLTWH(ox + ec * cs + (q % 2) * half, oy + er * cs + (q ~/ 2) * half, half, half), _fill);
    }
    final wall = logic.lastWall;
    if (wallFlash && wall != null) {
      _fill.color = pc(P.red);
      canvas.drawRect(Rect.fromLTWH(ox + wall.$1 * cs, oy + wall.$2 * cs, cs, cs), _fill);
    }
    if (tracing) {
      _fill.color = pc(logic.state == SteadyState.lifted && blink ? P.yellow : P.white);
      canvas.drawRect(Rect.fromLTWH(logic.x.roundToDouble() - 2, logic.y.roundToDouble() - 2, 4, 4), _fill);
    }
  }

  @override
  bool shouldRepaint(_SteadyPainter old) => true;
}
