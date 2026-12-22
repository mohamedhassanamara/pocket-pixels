import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_generator.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_levels.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_logic.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_sprites.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class CratePushView extends StatefulWidget {
  const CratePushView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<CratePushView> createState() => _CratePushViewState();
}

class _CratePushViewState extends GameLoopState<CratePushView> {
  late final CratePushLogic logic = CratePushLogic(
    widget.config.mode == LevelMode.classic
        ? CrateLevel.fromData(crateLevels[widget.config.levelIndex.clamp(0, crateLevels.length - 1)])
        : CratePushGenerator.generate(widget.config),
  );
  late final _Layout _layout = _Layout(logic.level);
  double _animT = 0;
  int _fromPlayer = -1;
  int _movedCrate = -1; // index into logic.crates
  int _crateFrom = -1;
  int? _queued;
  int? _pressed; // highlighted button
  double _pressT = 0;
  double _finishTimer = -1;
  Offset _drag = Offset.zero;
  bool _dragFromButton = false;

  static const animTime = 0.07;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    var dirty = false;
    if (_animT > 0) {
      _animT -= dt;
      dirty = true;
      if (_animT <= 0 && _queued != null) {
        final d = _queued!;
        _queued = null;
        _step(d);
      }
    }
    if (_pressT > 0) {
      _pressT -= dt;
      if (_pressT <= 0) _pressed = null;
      dirty = true;
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) {
        stopLoop();
        final time = scope.elapsed;
        final optimal = logic.level.optimalMoves;
        widget.onFinish(
          LevelResult(
            completed: true,
            stars: CratePushLogic.stars(logic.moves, optimal, slack: _slack),
            score: CratePushLogic.score(logic.moves, optimal, time),
            time: time,
            stats: {'moves': logic.moves, 'pushes': logic.pushes},
          ),
        );
      }
    }
    if (dirty) setState(() {});
  }

  void _input(int dir) {
    if (_animT > 0) {
      _queued = dir;
      return;
    }
    _step(dir);
  }

  void _step(int dir) {
    final before = logic.player;
    final cratesBefore = [...logic.crates];
    final outcome = logic.step(dir);
    if (outcome == StepOutcome.blocked) {
      scope.sfx(Sfx.bump);
      setState(() {});
      return;
    }
    _fromPlayer = before;
    _movedCrate = -1;
    for (var i = 0; i < logic.crates.length; i++) {
      if (logic.crates[i] != cratesBefore[i]) {
        _movedCrate = i;
        _crateFrom = cratesBefore[i];
      }
    }
    if (!scope.reduceMotion) _animT = animTime;
    scope.progress.value = logic.cratesOnGoals / logic.crates.length;
    switch (outcome) {
      case StepOutcome.walk:
        scope.sfx(Sfx.tick);
      case StepOutcome.push:
        final onGoal = logic.level.goals.contains(logic.crates[_movedCrate]);
        scope
          ..sfx(onGoal ? Sfx.select : Sfx.tap)
          ..haptic(onGoal ? Haptic.medium : Haptic.light);
      case StepOutcome.solved:
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.heavy);
        flash();
        _queued = null;
        _finishTimer = 0.8;
      case StepOutcome.blocked:
        break;
    }
    setState(() {});
  }

  /// Moves over the best that still earn three stars; fewer in later Worlds.
  int get _slack => (CratePushLogic.slackFor(logic.level.optimalMoves) * widget.config.tight(0.5)).round();

  void _press(int button) {
    _pressed = button;
    _pressT = 0.1;
    if (button < 4) {
      _input(button);
    } else if (button == 4) {
      _queued = null;
      _animT = 0;
      scope.sfx(logic.undo() ? Sfx.whoosh : Sfx.bump);
    } else {
      if (logic.moves == 0 || logic.solved) return;
      _queued = null;
      _animT = 0;
      logic.restart();
      scope
        ..sfx(Sfx.whoosh)
        ..haptic(Haptic.select);
      scope.progress.value = logic.cratesOnGoals / logic.crates.length;
    }
    setState(() {});
  }

  void _tap(Offset p) {
    final b = _layout.button(p);
    if (b != null) _press(b);
  }

  void _panUpdate(DragUpdateDetails d) {
    if (_dragFromButton) return;
    _drag += d.delta;
    final threshold = math.max(12, _layout.tile * 0.75);
    if (_drag.dx.abs() >= threshold || _drag.dy.abs() >= threshold) {
      final horizontal = _drag.dx.abs() > _drag.dy.abs();
      _input(horizontal ? (_drag.dx > 0 ? 1 : 3) : (_drag.dy > 0 ? 2 : 0));
      _drag = Offset.zero;
    }
  }

  @override
  Widget build(BuildContext context) {
    final optimal = logic.level.optimalMoves;
    final slack = _slack;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) => _tap(d.localPosition),
      onPanStart: (d) {
        _drag = Offset.zero;
        final b = _layout.button(d.localPosition);
        _dragFromButton = b != null;
        if (b != null) _press(b);
      },
      onPanUpdate: _panUpdate,
      child: Stack(
        children: [
          CustomPaint(size: kGameSize, painter: _CratePainter(this)),
          Positioned(left: 6, top: 6, child: PixelText('MOVES ${logic.moves}')),
          Positioned(right: 6, top: 6, child: PixelText('GOAL ${optimal + slack}', color: pc(P.yellow))),
        ],
      ),
    );
  }
}

class _Layout {
  _Layout(CrateLevel l) {
    tile = (l.width * 24 <= 172 && l.height * 24 <= boardHeight) ? 24.0 : 16.0;
    left = ((kGameSize.width - l.width * tile) / 2).floorToDouble();
    top = (boardTop + (boardHeight - l.height * tile) / 2).floorToDouble();
  }

  static const double boardTop = 24;
  static const double boardHeight = 200;
  static const double btn = 26;
  static const double padCx = 90;
  static const double padCy = 274;

  late final double tile;
  late final double left;
  late final double top;

  /// Buttons: 0 up, 1 right, 2 down, 3 left, 4 undo, 5 restart.
  static final List<Rect> buttons = [
    const Rect.fromLTWH(padCx - btn / 2, padCy - btn * 1.5 - 2, btn, btn),
    const Rect.fromLTWH(padCx + btn / 2 + 2, padCy - btn / 2, btn, btn),
    const Rect.fromLTWH(padCx - btn / 2, padCy + btn / 2 + 2, btn, btn),
    const Rect.fromLTWH(padCx - btn * 1.5 - 2, padCy - btn / 2, btn, btn),
    const Rect.fromLTWH(8, padCy - btn / 2, 30, btn),
    const Rect.fromLTWH(180 - 38, padCy - btn / 2, 30, btn),
  ];

  Offset cell(CrateLevel l, int i) => Offset(left + (i % l.width) * tile, top + (i ~/ l.width) * tile);

  int? button(Offset p) {
    for (var i = 0; i < buttons.length; i++) {
      if (buttons[i].inflate(2).contains(p)) return i;
    }
    return null;
  }
}

class _CratePainter extends CustomPainter {
  _CratePainter(this.s);

  final _CratePushViewState s;

  static final Paint _fill = pixelPaint();
  static final Paint _edge = pixelPaint();

  Offset _lerp(CrateLevel l, int from, int to) {
    final target = s._layout.cell(l, to);
    if (s._animT <= 0 || from < 0) return target;
    final f = ((1 - s._animT / _CratePushViewState.animTime) * 3).floor().clamp(0, 2) / 3;
    final a = s._layout.cell(l, from);
    return Offset((a.dx + (target.dx - a.dx) * f).roundToDouble(), (a.dy + (target.dy - a.dy) * f).roundToDouble());
  }

  @override
  void paint(Canvas canvas, Size size) {
    final logic = s.logic;
    final l = logic.level;
    final layout = s._layout;
    final scale = layout.tile / 8;
    final atlas = SpriteAtlas.instance;
    for (final i in l.region) {
      final o = layout.cell(l, i);
      final checker = ((i % l.width) + (i ~/ l.width)).isEven;
      canvas.drawRect(Rect.fromLTWH(o.dx, o.dy, layout.tile, layout.tile), _fill..color = pc(checker ? P.ink : P.navy));
      if (l.goals.contains(i)) atlas.draw(canvas, CrateSprites.goal, o.dx, o.dy, scale: scale);
    }
    for (var i = 0; i < l.cells; i++) {
      if (!l.walls[i]) continue;
      final o = layout.cell(l, i);
      atlas.draw(canvas, CrateSprites.wall, o.dx, o.dy, scale: scale);
    }
    for (var ci = 0; ci < logic.crates.length; ci++) {
      final c = logic.crates[ci];
      final o = _lerp(l, ci == s._movedCrate ? s._crateFrom : -1, c);
      final done = l.goals.contains(c);
      atlas.draw(canvas, done ? CrateSprites.crateDone : CrateSprites.crate, o.dx, o.dy, scale: scale);
      if (done && s.scope.shapeMode) {
        drawTinted(canvas, Symbols.masks[1], o.dx + layout.tile / 2 - 4, o.dy + layout.tile / 2 - 4, pc(P.white));
      }
    }
    final p = _lerp(l, s._fromPlayer, logic.player);
    atlas.draw(canvas, CrateSprites.player[logic.facing], p.dx, p.dy, scale: scale);
    if (s.flashing) {
      strokeRectPx(
        canvas,
        Rect.fromLTWH(layout.left - 2, layout.top - 2, l.width * layout.tile + 4, l.height * layout.tile + 4),
        _edge..color = pc(P.white),
      );
    }
    _controls(canvas);
  }

  void _controls(Canvas canvas) {
    for (var b = 0; b < _Layout.buttons.length; b++) {
      final r = _Layout.buttons[b];
      final down = s._pressed == b;
      final enabled = b < 4 || (b == 4 ? s.logic.canUndo : s.logic.moves > 0);
      final face = r.shift(Offset(0, down ? 2 : 0));
      if (!down) canvas.drawRect(r.shift(const Offset(0, 2)), _fill..color = pc(P.navy));
      canvas.drawRect(face, _fill..color = pc(b < 4 ? P.blue : (b == 4 ? P.orange : P.red)));
      strokeRectPx(canvas, face, _edge..color = pc(enabled ? P.white : P.slate));
      final icon = b < 4 ? CrateSprites.arrows[b] : (b == 4 ? CrateSprites.undo : CrateSprites.restart);
      drawTinted(
        canvas,
        icon,
        (face.center.dx - 8).floorToDouble(),
        (face.center.dy - 8).floorToDouble(),
        pc(enabled ? P.white : P.slate),
        scale: 2,
      );
    }
  }

  @override
  bool shouldRepaint(_CratePainter old) => true;
}
