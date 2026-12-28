import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_logic.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_pictures.dart';

class Slide15View extends StatefulWidget {
  const Slide15View({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<Slide15View> createState() => _Slide15ViewState();
}

class _Slide15ViewState extends GameLoopState<Slide15View> {
  late final Slide15Logic logic = Slide15Logic(Slide15Generator.generate(widget.config));
  late final _Layout _layout = _Layout(logic.size);
  final Map<int, SlideMove> _moving = {}; // tile -> move being animated
  double _animT = 0;
  double _finishTimer = -1;
  Offset _drag = Offset.zero;

  static const animTime = 0.08;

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
      if (_animT <= 0) _moving.clear();
      dirty = true;
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) {
        stopLoop();
        final time = scope.elapsed;
        final scramble = logic.level.scrambleLength;
        widget.onFinish(
          LevelResult(
            completed: true,
            stars: Slide15Logic.stars(logic.moves, scramble, tight: _tight),
            score: Slide15Logic.score(logic.moves, scramble, time),
            time: time,
            stats: {'moves': logic.moves},
          ),
        );
      }
    }
    if (dirty) setState(() {});
  }

  void _apply(List<SlideMove> moves) {
    if (moves.isEmpty) return;
    _moving.clear();
    if (!scope.reduceMotion) {
      for (final m in moves) {
        _moving[m.tile] = m;
      }
      _animT = animTime;
    }
    scope.progress.value = logic.correctCount / (logic.tiles.length - 1);
    if (logic.solved) {
      scope
        ..sfx(Sfx.success)
        ..haptic(Haptic.medium);
      flash();
      _finishTimer = 0.9;
    } else {
      scope
        ..sfx(moves.length > 1 ? Sfx.select : Sfx.tap)
        ..haptic(Haptic.light);
    }
    setState(() {});
  }

  double get _tight => widget.config.tight(0.3);

  void _tap(Offset pos) {
    final i = _layout.hit(pos);
    if (i == null) return;
    final moves = logic.tapCell(i);
    if (moves.isEmpty && !logic.solved) {
      scope.sfx(Sfx.bump);
      return;
    }
    _apply(moves);
  }

  void _swipeEnd() {
    final d = _drag;
    _drag = Offset.zero;
    if (d.distance < 8 || logic.solved) return;
    final horizontal = d.dx.abs() > d.dy.abs();
    final dx = horizontal ? (d.dx > 0 ? 1 : -1) : 0;
    final dy = horizontal ? 0 : (d.dy > 0 ? 1 : -1);
    _apply(logic.swipe(dx, dy));
  }

  @override
  Widget build(BuildContext context) {
    final (three, _) = Slide15Logic.thresholds(logic.level.scrambleLength, tight: _tight);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) => _tap(d.localPosition),
      onPanStart: (_) => _drag = Offset.zero,
      onPanUpdate: (d) => _drag += d.delta,
      onPanEnd: (_) => _swipeEnd(),
      child: Stack(
        children: [
          CustomPaint(size: kGameSize, painter: _SlidePainter(logic, _layout, Map.of(_moving), _animT, flashing)),
          Positioned(left: 8, top: 12, child: PixelText('MOVES ${logic.moves}')),
          Positioned(right: 8, top: 12, child: PixelText('GOAL $three', color: pc(P.yellow))),
          Positioned(
            left: 0,
            right: 0,
            top: _layout.top + _layout.board + 14,
            child: PixelText(
              logic.level.descending
                  ? 'SORT FROM HIGH TO LOW'
                  : (logic.level.picture == null ? logic.level.route.label : 'TAP OR SWIPE TILES'),
              color: pc(P.grey),
              align: TextAlign.center,
            ),
          ),
          if (logic.level.picture == null)
            Positioned(
              left: (kGameSize.width - 40) / 2,
              top: _layout.top + _layout.board + 30,
              child: CustomPaint(size: const Size(40, 40), painter: _RoutePainter(logic.level.route, logic.size)),
            ),
        ],
      ),
    );
  }
}

class _Layout {
  _Layout(this.size) {
    artTile = (size == 5 ? 25 : 24) ~/ size;
    tile = (artTile * 6).toDouble();
    board = tile * size;
    left = ((kGameSize.width - board) / 2).floorToDouble();
  }

  final int size;
  late final int artTile;
  late final double tile;
  late final double board;
  late final double left;
  final double top = 80;

  Offset cellPos(int i) => Offset(left + (i % size) * tile, top + (i ~/ size) * tile);

  int? hit(Offset p) {
    final c = ((p.dx - left) / tile).floor();
    final r = ((p.dy - top) / tile).floor();
    if (c < 0 || r < 0 || c >= size || r >= size) return null;
    return r * size + c;
  }
}

/// The way the numbers run: a dot where they start, a line to the gap.
class _RoutePainter extends CustomPainter {
  _RoutePainter(this.route, this.size);

  final SlideRoute route;
  final int size;

  @override
  void paint(Canvas canvas, Size area) {
    final step = 40 ~/ size;
    final edge = (40 - step * size) ~/ 2;
    Offset at(int i) =>
        Offset((edge + i % size * step + step ~/ 2).toDouble(), (edge + i ~/ size * step + step ~/ 2).toDouble());
    final p = pixelPaint(pc(P.slate));
    strokeRectPx(canvas, Offset.zero & area, p);
    final cells = route.cells(size);
    p.color = pc(P.teal);
    for (var i = 1; i < cells.length; i++) {
      final (a, b) = (at(cells[i - 1]), at(cells[i]));
      // Rows and columns start again at the edge: no line back.
      if (a.dx != b.dx && a.dy != b.dy) continue;
      canvas.drawRect(Rect.fromPoints(a, b).inflate(0.5).shift(const Offset(0.5, 0.5)), p);
    }
    canvas
      ..drawRect(at(cells.first) - const Offset(2, 2) & const Size(5, 5), p..color = pc(P.yellow))
      ..drawRect(at(cells.last) - const Offset(1, 1) & const Size(3, 3), p..color = pc(P.white));
  }

  @override
  bool shouldRepaint(_RoutePainter old) => old.route != route || old.size != size;
}

class _SlidePainter extends CustomPainter {
  _SlidePainter(this.logic, this.layout, this.moving, this.animT, this.flashing);

  final Slide15Logic logic;
  final _Layout layout;
  final Map<int, SlideMove> moving;
  final double animT;
  final bool flashing;

  static final Paint _fill = pixelPaint();
  static final Paint _img = pixelPaint();
  static const List<int> _rowColors = [P.red, P.orange, P.yellow, P.green, P.blue];

  @override
  void paint(Canvas canvas, Size size) {
    final picture = logic.level.picture;
    final sprite = picture == null ? null : SlidePictures.forBoard(picture, logic.size);
    if (picture != null) {
      // Target thumbnail above the board.
      SpriteAtlas.instance.draw(canvas, SlidePictures.all[picture], (kGameSize.width - 24) / 2, 36);
      strokeRectPx(canvas, Rect.fromLTWH((kGameSize.width - 24) / 2 - 1, 35, 26, 26), _fill..color = pc(P.slate));
    }
    final frame = Rect.fromLTWH(layout.left - 3, layout.top - 3, layout.board + 6, layout.board + 6);
    canvas.drawRect(frame, _fill..color = pc(P.ink));
    strokeRectPx(canvas, frame, _fill..color = pc(flashing ? P.white : P.slate));
    final solved = logic.solved;
    for (var i = 0; i < logic.tiles.length; i++) {
      final t = logic.tiles[i];
      if (t == 0 && !(solved && sprite != null)) continue;
      final target = logic.goal.indexOf(t);
      var pos = layout.cellPos(i);
      final m = moving[t];
      if (m != null && animT > 0) {
        // 4-frame slide from the old cell to the new one.
        final f = ((1 - animT / _Slide15ViewState.animTime) * 4).floor().clamp(0, 3) / 4;
        final from = layout.cellPos(m.from);
        pos = Offset(
          (from.dx + (pos.dx - from.dx) * f).roundToDouble(),
          (from.dy + (pos.dy - from.dy) * f).roundToDouble(),
        );
      }
      final r = Rect.fromLTWH(pos.dx + 1, pos.dy + 1, layout.tile - 2, layout.tile - 2);
      if (sprite != null) {
        final a = layout.artTile.toDouble();
        final src = Rect.fromLTWH((target % logic.size) * a, (target ~/ logic.size) * a, a, a);
        canvas.drawImageRect(SpriteAtlas.instance.image(sprite), src, solved ? r.inflate(1) : r, _img);
        if (!solved) {
          strokeRectPx(canvas, r, _fill..color = pc(P.ink));
          _number(canvas, t, r.left + 1, r.top + 1, 1, pc(P.white), box: true);
        }
      } else {
        // Tiles that belong next to each other share a colour.
        final group = switch (logic.level.route) {
          SlideRoute.columns => target % logic.size,
          SlideRoute.spiral => logic.level.route.cells(logic.size).indexOf(target) ~/ logic.size,
          SlideRoute.rows || SlideRoute.snake => target ~/ logic.size,
        };
        canvas.drawRect(r, _fill..color = pc(_rowColors[group % _rowColors.length]));
        canvas.drawRect(Rect.fromLTWH(r.left, r.top, r.width, 2), _fill..color = pc(P.white));
        canvas.drawRect(Rect.fromLTWH(r.left, r.bottom - 2, r.width, 2), _fill..color = pc(P.ink));
        final scale = layout.tile >= 36 ? 3.0 : 2.0;
        final w = (t >= 10 ? 7 : 3) * scale;
        _number(canvas, t, r.center.dx - w / 2, r.center.dy - 2.5 * scale, scale, pc(P.ink));
        if (target == i && m == null) {
          // Correct-place marker that doesn't rely on colour.
          canvas.drawRect(Rect.fromLTWH(r.right - 5, r.top + 4, 2, 2), _fill..color = pc(P.ink));
        }
      }
    }
  }

  void _number(Canvas canvas, int n, double x, double y, double scale, Color color, {bool box = false}) {
    final digits = n >= 10 ? [n ~/ 10, n % 10] : [n];
    final w = (digits.length * 4 - 1) * scale;
    final left = x.floorToDouble();
    final top = y.floorToDouble();
    if (box) canvas.drawRect(Rect.fromLTWH(left, top, w + 2, 5 * scale + 2), _fill..color = pc(P.ink));
    final ox = box ? left + 1 : left;
    final oy = box ? top + 1 : top;
    for (var k = 0; k < digits.length; k++) {
      drawTinted(canvas, SlideDigits.masks[digits[k]], ox + k * 4 * scale, oy, color, scale: scale);
    }
  }

  @override
  bool shouldRepaint(_SlidePainter old) => true;
}
