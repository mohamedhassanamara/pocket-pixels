import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_logic.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class OddOneOutView extends StatefulWidget {
  const OddOneOutView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<OddOneOutView> createState() => _OddOneOutViewState();
}

class _OddOneOutViewState extends GameLoopState<OddOneOutView> {
  /// Built on first use in [build], when the scope is available.
  late final OddOneOutLogic logic = OddOneOutLogic(
    OddOneOutGenerator.generate(widget.config, shapeMode: scope.shapeMode),
  );
  ui.Image? _base;
  ui.Image? _odd;
  double _boardTime = 0;
  double _nextIn = -1;
  double _wrongTime = 0;
  int _wrongCell = -1;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void dispose() {
    _base?.dispose();
    _odd?.dispose();
    super.dispose();
  }

  void _loadBoard() {
    _base?.dispose();
    _odd?.dispose();
    _base = _render(logic.board.base);
    _odd = _render(logic.board.odd);
    _boardTime = 0;
    _wrongTime = 0;
  }

  /// Board pictures are made up per level, so they stay out of the shared atlas.
  static ui.Image _render(List<String> grid) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = pixelPaint();
    for (var y = 0; y < grid.length; y++) {
      for (var x = 0; x < grid.length; x++) {
        final c = int.tryParse(grid[y][x], radix: 16);
        if (c == null) continue;
        paint.color = pc(c);
        canvas.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), paint);
      }
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(grid.length, grid.length);
    picture.dispose();
    return image;
  }

  bool get _hinting => !logic.found && _boardTime >= OddOneOutLogic.hintAfter;

  @override
  void tick(double dt) {
    var dirty = shakeOffset != Offset.zero;
    if (!logic.found) {
      final before = _hinting;
      _boardTime += dt;
      if (_hinting != before) {
        scope.sfx(Sfx.chime2);
        dirty = true;
      }
    }
    if (_wrongTime > 0) {
      _wrongTime -= dt;
      dirty = true;
    }
    if (_nextIn > 0) {
      _nextIn -= dt;
      if (_nextIn <= 0) {
        if (logic.done) {
          _finish();
        } else {
          logic.nextBoard();
          _loadBoard();
        }
      }
      dirty = true;
    }
    if (dirty) setState(() {});
  }

  void _finish() {
    stopLoop();
    final time = scope.elapsed;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: OddOneOutLogic.stars(
          logic.level,
          time,
          logic.wrong,
          tight: widget.config.tight(0.25) * widget.config.pace,
        ),
        score: OddOneOutLogic.score(logic.level, time, logic.wrong),
        time: time,
        stats: {'wrong': logic.wrong, 'boards': logic.level.boards.length},
      ),
    );
  }

  void _tap(Offset p) {
    if (scope.paused.value) return;
    final cell = OddLayout(logic.board.size).hit(p);
    if (cell == null) return;
    switch (logic.tap(cell)) {
      case OddTap.ignored:
        return;
      case OddTap.wrong:
        _wrongCell = cell;
        _wrongTime = 0.3;
        scope
          ..sfx(Sfx.bump)
          ..haptic(Haptic.medium);
        shake(1, 0.15);
      case OddTap.found:
        _nextIn = 0.6;
        scope
          ..sfx(Sfx.select)
          ..haptic(Haptic.light);
      case OddTap.done:
        _nextIn = 0.7;
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.medium);
    }
    scope.progress.value = logic.progress;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_base == null) _loadBoard();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: Stack(
        children: [
          CustomPaint(
            size: kGameSize,
            painter: _OddPainter(
              board: logic.board,
              base: _base!,
              odd: _odd!,
              found: logic.found,
              hint: _hinting,
              wrongCell: _wrongTime > 0 ? _wrongCell : -1,
              shake: shakeOffset,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 24,
            child: Column(
              children: [
                PixelText('BOARD ${logic.boardIndex + 1}/${logic.level.boards.length}'),
                const SizedBox(height: 4),
                PixelText(
                  logic.found ? 'FOUND IT!' : (_hinting ? 'LOOK HERE' : 'TAP THE ODD ONE'),
                  color: pc(logic.found ? P.green : (_hinting ? P.yellow : P.grey)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Square board, centred a little below the header. Cells are 22 px or more.
class OddLayout {
  OddLayout(this.size) : cell = math.min(56, 176 ~/ size) {
    left = (180 - size * cell) ~/ 2;
    top = 60 + (240 - size * cell) ~/ 2;
    scale = (cell - 4) ~/ 8;
  }

  final int size;
  final int cell;
  late final int left;
  late final int top;
  late final int scale;

  Offset origin(int i) => Offset((left + (i % size) * cell).toDouble(), (top + (i ~/ size) * cell).toDouble());

  int? hit(Offset p) {
    final c = ((p.dx - left) / cell).floor();
    final r = ((p.dy - top) / cell).floor();
    if (c < 0 || r < 0 || c >= size || r >= size) return null;
    return r * size + c;
  }
}

class _OddPainter extends CustomPainter {
  _OddPainter({
    required this.board,
    required this.base,
    required this.odd,
    required this.found,
    required this.hint,
    required this.wrongCell,
    required this.shake,
  });

  final OddBoard board;
  final ui.Image base;
  final ui.Image odd;
  final bool found;
  final bool hint;
  final int wrongCell;
  final Offset shake;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    final layout = OddLayout(board.size);
    final cell = layout.cell.toDouble();
    final art = 8.0 * layout.scale;
    final inset = ((cell - art) / 2).floorToDouble();
    final tile = pixelPaint(pc(P.ink));
    final image = pixelPaint();
    const src = Rect.fromLTWH(0, 0, 8, 8);
    for (var i = 0; i < board.cells; i++) {
      final o = layout.origin(i);
      final r = Rect.fromLTWH(o.dx + 1, o.dy + 1, cell - 2, cell - 2);
      canvas.drawRect(r, tile);
      canvas.drawImageRect(
        i == board.oddIndex ? odd : base,
        src,
        Rect.fromLTWH(o.dx + inset, o.dy + inset, art, art),
        image,
      );
      final isOdd = i == board.oddIndex;
      if (isOdd && found) {
        strokeRectPx(canvas, r, pixelPaint(pc(P.green)));
        strokeRectPx(canvas, r.inflate(1), pixelPaint(pc(P.green)));
      } else if (isOdd && hint) {
        strokeRectPx(canvas, r, pixelPaint(pc(P.yellow)));
      } else if (i == wrongCell) {
        strokeRectPx(canvas, r, pixelPaint(pc(P.red)));
      }
    }
  }

  @override
  bool shouldRepaint(_OddPainter old) => true;
}
