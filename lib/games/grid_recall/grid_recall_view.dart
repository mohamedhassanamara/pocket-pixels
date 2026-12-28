import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/grid_recall/grid_recall_logic.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class GridRecallView extends StatefulWidget {
  const GridRecallView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<GridRecallView> createState() => _GridRecallViewState();
}

class _GridRecallViewState extends GameLoopState<GridRecallView> {
  late final GridRecallLogic logic = GridRecallLogic(GridRecallGenerator.generate(widget.config));
  late final _Grid grid = _Grid(logic.level.size);
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    final wasShowing = logic.showingPattern;
    final changed = logic.tick(dt);
    if (logic.showingPattern && !wasShowing) scope.sfx(Sfx.whoosh);
    if (changed && logic.phase == RecallPhase.done && !_finished) _finish();
    if (changed || wasShowing != logic.showingPattern || shakeOffset != Offset.zero) setState(() {});
  }

  void _finish() {
    _finished = true;
    stopLoop();
    final time = scope.elapsed;
    final level = logic.level;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: GridRecallLogic.stars(logic.errors, level.rounds),
        score: GridRecallLogic.score(level, logic.errors, time),
        time: time,
        stats: {'errors': logic.errors, 'perfectRounds': logic.roundsPerfect},
      ),
    );
  }

  void _tap(Offset p) {
    final cell = grid.hit(p);
    if (cell == null) return;
    final outcome = logic.tap(cell);
    switch (outcome) {
      case RecallTap.ignored:
        return;
      case RecallTap.hit:
        scope
          ..sfx(chimes[(logic.found.length - 1) % chimes.length])
          ..haptic(Haptic.light);
      case RecallTap.miss:
        scope
          ..sfx(Sfx.bump)
          ..haptic(Haptic.select);
        shake(1);
      case RecallTap.roundClear:
      case RecallTap.levelDone:
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.medium);
      case RecallTap.roundLost:
        scope
          ..sfx(Sfx.fail)
          ..haptic(Haptic.heavy);
        shake(1.5);
    }
    final rounds = logic.level.rounds;
    final roundDone = logic.phase == RecallPhase.reveal ? 1 : logic.found.length / logic.pattern.length;
    scope.progress.value = (logic.round + roundDone) / rounds;
    setState(() {});
  }

  String get _banner => switch (logic.phase) {
    RecallPhase.watch => 'WATCH',
    RecallPhase.input => logic.level.turned ? 'UPSIDE DOWN!' : 'YOUR TURN',
    RecallPhase.reveal => logic.roundWasLost ? 'MISSED' : 'NICE!',
    RecallPhase.done => 'DONE',
  };

  @override
  Widget build(BuildContext context) {
    final input = logic.phase == RecallPhase.input;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: Stack(
        children: [
          CustomPaint(size: kGameSize, painter: _RecallPainter(logic, grid, shakeOffset)),
          Positioned(
            top: 18,
            left: 0,
            right: 0,
            child: PixelText(_banner, align: TextAlign.center, color: pc(input ? P.white : P.lilac)),
          ),
          Positioned(
            top: 46,
            left: 10,
            child: PixelText('ROUND ${logic.round + 1}/${logic.level.rounds}', color: pc(P.grey)),
          ),
          Positioned(
            top: 46,
            right: 10,
            child: PixelText('${logic.found.length}/${logic.pattern.length}', color: pc(P.grey)),
          ),
        ],
      ),
    );
  }
}

class _Grid {
  _Grid(this.size) : cell = (164 ~/ size).toDouble() {
    left = ((180 - cell * size) / 2).floorToDouble();
    top = (80 + (200 - cell * size) / 2).floorToDouble();
  }

  final int size;
  final double cell;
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

class _RecallPainter extends CustomPainter {
  _RecallPainter(this.logic, this.grid, this.shake);

  final GridRecallLogic logic;
  final _Grid grid;
  final Offset shake;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    final input = logic.phase == RecallPhase.input;
    canvas.drawRect(const Rect.fromLTWH(40, 34, 100, 2), pixelPaint(pc(input ? P.white : P.lilac)));
    final empty = pixelPaint(pc(P.ink));
    final edge = pixelPaint(pc(P.slate));
    final lilac = pixelPaint(pc(P.lilac));
    final white = pixelPaint(pc(P.white));
    final red = pixelPaint(pc(P.red));
    final reveal = logic.phase == RecallPhase.reveal;
    for (var i = 0; i < grid.size * grid.size; i++) {
      final r = grid.rect(i);
      final inPattern = logic.pattern.contains(i);
      if (logic.showingPattern && logic.hollow.contains(i)) {
        canvas.drawRect(r, empty);
        strokeRectPx(canvas, r, lilac);
        strokeRectPx(canvas, r.deflate(1), lilac);
      } else if (logic.showingPattern && logic.flashed.contains(i) || logic.found.contains(i)) {
        canvas.drawRect(r, lilac);
        strokeRectPx(canvas, r, white);
        // Centre dot so lit cells read without colour.
        canvas.drawRect(Rect.fromCenter(center: r.center, width: 4, height: 4), white);
      } else if (logic.wrong.contains(i)) {
        canvas.drawRect(r, empty);
        strokeRectPx(canvas, r, red);
        _cross(canvas, r, red);
      } else if (reveal && inPattern) {
        canvas.drawRect(r, empty);
        strokeRectPx(canvas, r, lilac);
        strokeRectPx(canvas, r.deflate(2), lilac);
      } else {
        canvas.drawRect(r, empty);
        strokeRectPx(canvas, r, edge);
      }
    }
  }

  void _cross(Canvas canvas, Rect r, Paint p) {
    final s = (r.width / 3).floor();
    final x0 = (r.center.dx - s / 2).floorToDouble();
    final y0 = (r.center.dy - s / 2).floorToDouble();
    for (var k = 0; k < s; k++) {
      canvas
        ..drawRect(Rect.fromLTWH(x0 + k, y0 + k, 2, 2), p)
        ..drawRect(Rect.fromLTWH(x0 + s - 1 - k, y0 + k, 2, 2), p);
    }
  }

  @override
  bool shouldRepaint(_RecallPainter old) => true;
}
