import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_logic.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_sprites.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class GemSwapView extends StatefulWidget {
  const GemSwapView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<GemSwapView> createState() => GemSwapViewState();
}

@visibleForTesting
class GemSwapViewState extends GameLoopState<GemSwapView> {
  late final GemBoard board = GemBoard(GemSwapGenerator.generate(widget.config));
  final ValueNotifier<int> _frame = ValueNotifier(0);

  static const left = 2.0;
  static const top = 66.0;
  static const cell = 22.0;

  int? selected;
  int? _from;
  Offset _start = Offset.zero;
  double _note = 0;
  double _finishIn = -1;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void dispose() {
    _frame.dispose();
    super.dispose();
  }

  @override
  void tick(double dt) {
    switch (board.update(dt)) {
      case GemEvent.none:
        break;
      case GemEvent.badSwap:
        scope.sfx(Sfx.bump);
      case GemEvent.cleared:
        scope
          ..sfx(chimes[(board.chain - 1).clamp(0, 4)])
          ..haptic(Haptic.light);
        scope.progress.value = board.progress;
        setState(() {});
      case GemEvent.landed:
        scope
          ..sfx(Sfx.star)
          ..haptic(Haptic.medium);
        scope.progress.value = board.progress;
        setState(() {});
      case GemEvent.reshuffled:
        scope.sfx(Sfx.whoosh);
        setState(() => _note = 1.6);
      case GemEvent.won:
        scope.sfx(Sfx.success);
        _finishIn = 0.8;
      case GemEvent.lost:
        scope.sfx(Sfx.fail);
        _finishIn = 0.8;
    }
    if (_note > 0) {
      _note -= dt;
      if (_note <= 0) setState(() {});
    }
    if (_finishIn > 0) {
      _finishIn -= dt;
      if (_finishIn <= 0) _finish();
    }
    _frame.value++;
  }

  int? _cellAt(Offset p) {
    final x = ((p.dx - left) / cell).floor();
    final y = ((p.dy - top) / cell).floor();
    return x < 0 || y < 0 || x >= kGemSide || y >= kGemSide ? null : y * kGemSide + x;
  }

  void _down(Offset p) {
    if (scope.paused.value || board.phase != GemPhase.idle) return;
    final c = _cellAt(p);
    final s = selected;
    if (c != null && s != null && GemRules.adjacent(s, c)) {
      _swap(s, c);
      return;
    }
    _from = c;
    _start = p;
    selected = c == s ? null : c;
    if (c != null) scope.sfx(Sfx.select);
  }

  void _move(Offset p) {
    final from = _from;
    if (from == null) return;
    final d = p - _start;
    if (d.distance < 9) return;
    final sideways = d.dx.abs() > d.dy.abs();
    final x = from % kGemSide + (sideways ? d.dx.sign.toInt() : 0);
    final y = from ~/ kGemSide + (sideways ? 0 : d.dy.sign.toInt());
    _from = null;
    if (x < 0 || y < 0 || x >= kGemSide || y >= kGemSide) return;
    _swap(from, y * kGemSide + x);
  }

  void _swap(int a, int b) {
    selected = null;
    _from = null;
    if (board.swap(a, b)) scope.sfx(Sfx.tap);
    setState(() {});
  }

  void _finish() {
    stopLoop();
    final won = board.phase == GemPhase.won;
    widget.onFinish(
      LevelResult(
        completed: won,
        stars: board.stars,
        score: board.score,
        time: scope.elapsed,
        stats: {'movesLeft': board.movesLeft},
      ),
    );
  }

  Widget _goal(Widget icon, int n) => Padding(
    padding: const EdgeInsets.only(right: 9),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 3),
        PixelText(n == 0 ? 'OK' : '$n', color: pc(n == 0 ? P.green : P.white)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = board.level;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (d) => _down(d.localPosition),
            onPanUpdate: (d) => _move(d.localPosition),
            child: CustomPaint(size: kGameSize, painter: _BoardPainter(this, _frame)),
          ),
        ),
        Positioned(left: 6, top: 8, child: PixelText('GOAL', color: pc(P.sand))),
        Positioned(
          right: 6,
          top: 8,
          child: PixelText('MOVES ${board.movesLeft}', color: pc(board.movesLeft <= 3 ? P.orange : P.white)),
        ),
        Positioned(
          left: 6,
          top: 30,
          child: Row(
            children: [
              for (final k in l.colors.keys)
                _goal(CustomPaint(size: const Size(16, 16), painter: _Icon(GemSprites.gems[k])), board.left[k]!),
              if (l.iceCount > 0) _goal(const CustomPaint(size: Size(16, 16), painter: _Icon(null)), board.iceLeft),
              if (l.acorns > 0)
                _goal(
                  const CustomPaint(size: Size(16, 16), painter: _Icon(GemSprites.acorn)),
                  l.acorns - board.acornsHome,
                ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 254,
          child: IgnorePointer(
            child: PixelText(
              _note > 0
                  ? 'No moves left: mixed!'
                  : board.phase == GemPhase.lost
                  ? 'Out of moves'
                  : '',
              align: TextAlign.center,
              color: pc(P.yellow),
            ),
          ),
        ),
      ],
    );
  }
}

/// A frosted tile in the board and the goal row.
void _paintIce(Canvas canvas, double x, double y, double s, Paint p) {
  p.color = pc(P.teal).withValues(alpha: 0.5);
  canvas.drawRect(Rect.fromLTWH(x, y, s, s), p);
  p.color = pc(P.white);
  strokeRectPx(canvas, Rect.fromLTWH(x, y, s, s), p);
  canvas
    ..drawRect(Rect.fromLTWH(x + 3, y + 5, 1, 2), p)
    ..drawRect(Rect.fromLTWH(x + 4, y + 3, 1, 2), p)
    ..drawRect(Rect.fromLTWH(x + s - 5, y + s - 6, 1, 2), p)
    ..drawRect(Rect.fromLTWH(x + s - 4, y + s - 8, 1, 2), p);
}

class _Icon extends CustomPainter {
  const _Icon(this.sprite);

  /// Null for ice.
  final Sprite? sprite;

  @override
  void paint(Canvas canvas, Size size) {
    final s = sprite;
    if (s == null) {
      _paintIce(canvas, 1, 1, 14, pixelPaint());
    } else {
      SpriteAtlas.instance.draw(canvas, s, 0, 0);
    }
  }

  @override
  bool shouldRepaint(_Icon old) => old.sprite != sprite;
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(this.v, Listenable repaint) : super(repaint: repaint);

  final GemSwapViewState v;
  static final Paint _p = pixelPaint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(const Rect.fromLTWH(0, 0, 180, 320), _p..color = pc(P.navy));
    const l = GemSwapViewState.left;
    const t = GemSwapViewState.top;
    const c = GemSwapViewState.cell;
    final b = v.board;
    for (var i = 0; i < kGemSide * kGemSide; i++) {
      final x = l + i % kGemSide * c;
      final y = t + i ~/ kGemSide * c;
      _p.color = Color.lerp(pc(P.ink), pc(P.slate), (i % kGemSide + i ~/ kGemSide).isEven ? 0 : 0.35)!;
      canvas.drawRect(Rect.fromLTWH(x, y, c, c), _p);
    }
    // Acorns leave through the bottom edge.
    if (b.level.acorns > 0) {
      canvas.drawRect(const Rect.fromLTWH(l, t + kGemSide * c, kGemSide * c, 3), _p..color = pc(P.brown));
    }
    canvas
      ..save()
      ..clipRect(const Rect.fromLTWH(l, t, kGemSide * c, kGemSide * c), doAntiAlias: false);
    for (var i = 0; i < b.cells.length; i++) {
      final g = b.cells[i];
      if (g == null) continue;
      final x = (l + (i % kGemSide + g.ox) * c + 3).roundToDouble();
      final y = (t + (i ~/ kGemSide + g.oy) * c + 3).roundToDouble();
      if (b.clearing.contains(i) && b.phase == GemPhase.clearing) {
        // Pops apart into four squares.
        final f = b.clearT.clamp(0.0, 1.0);
        final r = 2 + f * 8;
        final s = (5 * (1 - f)).ceilToDouble();
        _p.color = pc(P.white);
        for (final (sx, sy) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
          canvas.drawRect(
            Rect.fromLTWH((x + 8 + sx * r - s / 2).roundToDouble(), (y + 8 + sy * r - s / 2).roundToDouble(), s, s),
            _p,
          );
        }
        continue;
      }
      SpriteAtlas.instance.draw(canvas, g.isAcorn ? GemSprites.acorn : GemSprites.gems[g.kind], x, y);
      if (g.burst && (v.scope.reduceMotion || (v.loopTime * 3).floor() % 3 != 0)) {
        SpriteAtlas.instance.draw(canvas, GemSprites.burst, x, y);
      }
    }
    canvas.restore();
    for (var i = 0; i < b.ice.length; i++) {
      if (b.ice[i]) _paintIce(canvas, l + i % kGemSide * c + 1, t + i ~/ kGemSide * c + 1, c - 2, _p);
    }
    final s = v.selected;
    if (s != null) {
      _p.color = pc(P.yellow);
      final r = Rect.fromLTWH(l + s % kGemSide * c, t + s ~/ kGemSide * c, c, c);
      strokeRectPx(canvas, r, _p);
      strokeRectPx(canvas, r.deflate(1), _p);
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) => true;
}
