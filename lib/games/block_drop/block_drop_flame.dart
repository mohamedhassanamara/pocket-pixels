import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_logic.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_sprites.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class BlockOutcome {
  const BlockOutcome({required this.completed, required this.lines, required this.score});

  final bool completed;
  final int lines;
  final int score;
}

/// Renders a [BlockEngine] and turns its events into sound and juice.
class BlockDropFlame extends FlameGame {
  BlockDropFlame({
    required this.config,
    required this.onFeedback,
    required this.onStatus,
    required this.onDone,
    required this.reduceMotion,
  }) : engine = BlockEngine(BlockMission.forLevel(config), seed: config.seed);

  final LevelConfig config;
  final BlockEngine engine;
  final void Function(Sfx sfx, Haptic? haptic) onFeedback;

  /// Called when lines, score or whole seconds change.
  final VoidCallback onStatus;
  final void Function(BlockOutcome outcome) onDone;
  final bool reduceMotion;

  static const _src = Rect.fromLTWH(0, 0, 12, 12);
  static const _cellDst = Rect.fromLTWH(0, 0, BD.cell, BD.cell);
  static const _previewDst = Rect.fromLTWH(0, 0, BD.previewCell, BD.previewCell);
  static const _fullRect = Rect.fromLTWH(0, 0, 180, 320);
  static const _boardRect = Rect.fromLTWH(BD.boardX, BD.boardY, BD.cell * 10, BD.cell * 20);
  static const _frame = [
    Rect.fromLTWH(BD.boardX - 2, BD.boardY - 2, BD.cell * 10 + 4, 2),
    Rect.fromLTWH(BD.boardX - 2, BD.boardY + BD.cell * 20, BD.cell * 10 + 4, 2),
    Rect.fromLTWH(BD.boardX - 2, BD.boardY, 2, BD.cell * 20),
    Rect.fromLTWH(BD.boardX + BD.cell * 10, BD.boardY, 2, BD.cell * 20),
  ];
  static const _previewBox = Rect.fromLTWH(BD.panelX, BD.previewY - 4, 44, 26);

  final Paint _paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;
  final Paint _flashPaint = Paint()..isAntiAlias = false;
  late final List<Rect> _cellRects = [
    for (var y = 0; y < 20; y++)
      for (var x = 0; x < 10; x++) Rect.fromLTWH(BD.boardX + x * BD.cell, BD.boardY + y * BD.cell, BD.cell, BD.cell),
  ];
  late List<ui.Image> _cellImgs;
  late ui.Image _ghostImg;

  double _clock = 0;
  double _shakeTime = 0;
  double _shakeAmp = 0;
  double _flashTime = 0;
  double _finishDelay = -1;
  int _lastSecond = -1;
  int _lastScore = -1;
  bool _done = false;

  @override
  Color backgroundColor() => pc(P.navy);

  @override
  Future<void> onLoad() async {
    final atlas = SpriteAtlas.instance;
    _cellImgs = [for (final s in BlockSprites.cells) atlas.image(s)];
    _ghostImg = atlas.image(BlockSprites.ghost);
  }

  bool get _playing => !_done && _finishDelay < 0 && !engine.over;

  void moveLeft() => _move(-1);
  void moveRight() => _move(1);

  void _move(int dir) {
    if (_playing && engine.move(dir)) onFeedback(Sfx.tick, null);
  }

  void rotate() {
    if (_playing && engine.rotate()) onFeedback(Sfx.tap, Haptic.select);
  }

  void drop() {
    if (_playing) engine.hardDrop();
  }

  void _shake(double amp, double t) {
    if (reduceMotion) return;
    _shakeAmp = amp;
    _shakeTime = t;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final step = dt.clamp(0.0, 0.05);
    _clock += step;
    if (_shakeTime > 0) _shakeTime -= step;
    if (_flashTime > 0) _flashTime -= step;
    if (_finishDelay > 0) {
      _finishDelay -= step;
      if (_finishDelay <= 0) _finish();
      return;
    }
    engine.step(step);
    _feedback();
    final sec = engine.elapsed.floor();
    if (sec != _lastSecond || engine.score != _lastScore) {
      _lastSecond = sec;
      _lastScore = engine.score;
      onStatus();
    }
    if (engine.over) {
      _finishDelay = 0.9;
      if (engine.lost) {
        _shake(3, 0.35);
        if (!reduceMotion) _flashTime = 0.15;
        onFeedback(Sfx.fail, Haptic.heavy);
      }
    }
  }

  void _feedback() {
    if (engine.evLines > 0) {
      _shake(engine.evLines >= 4 ? 3 : 2, 0.2);
      if (!reduceMotion && engine.evLines >= 3) _flashTime = 0.1;
      onFeedback(engine.evLines >= 4 ? Sfx.levelUp : Sfx.success, Haptic.medium);
    } else if (engine.evHardDrop) {
      _shake(1, 0.1);
      onFeedback(Sfx.bump, Haptic.light);
    } else if (engine.evLock) {
      onFeedback(Sfx.bump, null);
    }
    engine.clearEvents();
  }

  void _finish() {
    if (_done) return;
    _done = true;
    pauseEngine();
    onDone(
      BlockOutcome(
        completed: engine.won || engine.mission.kind == MissionKind.endless,
        lines: engine.lines,
        score: engine.score,
      ),
    );
  }

  void _drawCell(Canvas canvas, ui.Image img, double x, double y, Rect dst) {
    canvas
      ..save()
      ..translate(x, y)
      ..drawImageRect(img, _src, dst, _paint)
      ..restore();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.save();
    if (_shakeTime > 0) {
      final f = (_clock * 60).floor();
      canvas.translate(((f * 7) % 3 - 1) * _shakeAmp, ((f * 13) % 3 - 1) * _shakeAmp);
    }
    _paint.color = pc(P.ink);
    canvas
      ..drawRect(_boardRect, _paint)
      ..drawRect(_previewBox, _paint);
    _paint.color = pc(P.slate);
    for (var i = 0; i < _frame.length; i++) {
      canvas.drawRect(_frame[i], _paint);
    }
    _paint.color = const Color(0xFFFFFFFF);
    final board = engine.board;
    final blink = (_clock * 16).floor().isEven;
    final dead = engine.toppedOut;
    for (var y = 0; y < board.rows; y++) {
      final flashing = engine.clearing.contains(y);
      for (var x = 0; x < board.cols; x++) {
        final v = board.at(x, y);
        if (v == 0) continue;
        final rect = _cellRects[y * board.cols + x];
        if (flashing && blink) {
          _paint.color = pc(P.white);
          canvas.drawRect(rect, _paint);
          _paint.color = const Color(0xFFFFFFFF);
        } else {
          canvas.drawImageRect(_cellImgs[dead ? 7 : v - 1], _src, rect, _paint);
        }
      }
    }
    if (!engine.over && engine.clearing.isEmpty) {
      final cs = shapeCells[engine.shape][engine.rot];
      final gy = engine.ghostY;
      for (var i = 0; i < cs.length; i++) {
        final (dx, dy) = cs[i];
        final x = BD.boardX + (engine.px + dx) * BD.cell;
        if (gy + dy >= 0) _drawCell(canvas, _ghostImg, x, BD.boardY + (gy + dy) * BD.cell, _cellDst);
      }
      for (var i = 0; i < cs.length; i++) {
        final (dx, dy) = cs[i];
        if (engine.py + dy < 0) continue;
        _drawCell(
          canvas,
          _cellImgs[engine.shape],
          BD.boardX + (engine.px + dx) * BD.cell,
          BD.boardY + (engine.py + dy) * BD.cell,
          _cellDst,
        );
      }
    }
    final next = engine.nextShape;
    final ncs = shapeCells[next][0];
    final offX = next == 0 ? 6.0 : (next == 1 ? 14.0 : 10.0);
    final offY = next == 0 ? -4.0 : 1.0;
    for (var i = 0; i < ncs.length; i++) {
      final (dx, dy) = ncs[i];
      _drawCell(
        canvas,
        _cellImgs[next],
        BD.panelX + offX + dx * BD.previewCell,
        BD.previewY + offY + dy * BD.previewCell,
        _previewDst,
      );
    }
    canvas.restore();
    if (_flashTime > 0) {
      _flashPaint.color = pc(P.white).withAlpha(130);
      canvas.drawRect(_fullRect, _flashPaint);
    }
  }
}
