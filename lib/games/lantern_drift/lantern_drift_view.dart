import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_logic.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_sprites.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class LanternDriftView extends StatefulWidget {
  const LanternDriftView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<LanternDriftView> createState() => LanternDriftViewState();
}

@visibleForTesting
class LanternDriftViewState extends GameLoopState<LanternDriftView> {
  late final LanternSky sky = LanternSky(LanternLevel.of(widget.config));
  final ValueNotifier<int> _frame = ValueNotifier(0);
  bool _finished = false;
  double _finishIn = -1;

  /// 0..1 while the finished constellation is being drawn.
  double lines = 0;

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
    switch (sky.update(dt)) {
      case SkyEvent.none:
        break;
      case SkyEvent.settled:
        scope
          ..sfx(chimes[sky.lit % chimes.length])
          ..haptic(Haptic.light);
        scope.progress.value = sky.lit / sky.spots.length;
        setState(() {});
      case SkyEvent.complete:
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.medium);
        scope.progress.value = 1;
        _finishIn = 3.2;
        setState(() {});
    }
    if (_finishIn > 0) {
      lines = scope.reduceMotion ? 1 : (lines + dt / 1.8).clamp(0, 1);
      _finishIn -= dt;
      if (_finishIn <= 0) _finish();
    }
    _frame.value++;
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    stopLoop();
    widget.onFinish(
      LevelResult(completed: true, stars: 3, score: sky.score, time: scope.elapsed, stats: {'lanterns': sky.released}),
    );
  }

  void _tap(Offset p) {
    if (_finished || scope.paused.value) return;
    if (sky.release(p.dx)) {
      scope.sfx(Sfx.pop);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = sky.level.shape?.name;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tap(d.localPosition),
            onPanUpdate: (d) => sky.breeze(d.localPosition.dx, d.localPosition.dy, d.delta.dx, d.delta.dy),
            child: CustomPaint(size: kGameSize, painter: _SkyPainter(this, _frame)),
          ),
        ),
        Positioned(
          left: 6,
          top: 8,
          right: 52,
          child: IgnorePointer(
            child: PixelText(
              sky.endless
                  ? 'LANTERNS ${sky.released}'
                  : sky.complete
                  ? name!.toUpperCase()
                  : 'STARS ${sky.lit}/${sky.spots.length}',
              color: pc(sky.complete ? P.yellow : P.white),
            ),
          ),
        ),
        if (sky.released == 0)
          Positioned(
            left: 0,
            right: 0,
            top: 288,
            child: IgnorePointer(
              child: PixelText('Tap to let one go', color: pc(P.sand), align: TextAlign.center),
            ),
          ),
        if (sky.endless)
          Positioned(
            right: 4,
            top: 2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _finish,
              child: Container(
                width: 44,
                height: 22,
                alignment: Alignment.center,
                color: pc(P.teal),
                child: PixelText('DONE', color: pc(P.navy)),
              ),
            ),
          ),
      ],
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.v, Listenable repaint) : super(repaint: repaint);

  final LanternDriftViewState v;
  static final Paint _p = pixelPaint();

  /// Small background stars, the same on every level.
  static final List<(double, double, int)> _stars = () {
    final rng = SeededRng(42);
    return [for (var i = 0; i < 46; i++) (rng.range(2, 177).toDouble(), rng.range(26, 230).toDouble(), rng.nextInt(3))];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final still = v.scope.reduceMotion;
    void rect(double x, double y, double w, double h, int c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), _p..color = pc(c));
    rect(0, 0, 180, 320, P.navy);
    // Three flat bands lighten the sky towards the hills.
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, 170.0 + i * 30, 180, 110),
        _p..color = Color.lerp(pc(P.navy), pc(P.lilac), 0.10 * (i + 1))!,
      );
    }
    for (final (x, y, k) in _stars) {
      final dim = !still && ((v.loopTime + x) * 0.7).floor() % 5 == k;
      rect(x, y, 1, 1, dim ? P.slate : P.grey);
    }
    final atlas = SpriteAtlas.instance;
    atlas.draw(canvas, LanternSprites.moon, 146, 34);
    // Hills and lake.
    for (var x = 0; x < 180; x += 4) {
      final h = 16 + ((x * 7) % 23) ~/ 3 + (x > 60 && x < 130 ? -8 : 4);
      rect(x.toDouble(), 254.0 - h, 4, 70, P.ink);
    }
    rect(0, 262, 180, 58, P.slate);
    for (var i = 0; i < 9; i++) {
      rect((i * 41 + 13) % 170, 268.0 + i * 5, 9, 1, P.grey);
    }

    final sky = v.sky;
    final shape = sky.level.shape;
    if (shape != null && v.lines > 0) _lines(canvas, shape.lines, v.lines);
    for (final s in sky.spots) {
      if (s.lit) continue;
      final big = still || (v.loopTime * 1.5 + s.x).floor().isEven;
      atlas.draw(canvas, big ? LanternSprites.spot : LanternSprites.spotDim, s.x - 4, s.y - 4);
    }
    for (final l in sky.lanterns) {
      final bob = still || l.resting ? 0.0 : ((v.loopTime * 2 + l.phase).floor().isEven ? 1.0 : 0.0);
      final x = (l.x - 6).roundToDouble();
      final y = (l.y - 7 + bob).roundToDouble();
      canvas.drawRect(
        Rect.fromLTWH(x - 3, y - 3, 18, 20),
        _p..color = pc(P.orange).withValues(alpha: l.resting ? 0.22 : 0.12),
      );
      atlas.draw(canvas, LanternSprites.lantern, x, y);
      // A short glitter on the water below.
      rect(x + 3, 274 + (sky.time * 3 + l.phase).floor() % 3 * 2, 6, 1, P.orange);
    }
  }

  /// Draws the strokes up to [f] of their full length in square dots.
  void _lines(Canvas canvas, List<List<int>> strokes, double f) {
    final spots = v.sky.spots;
    final segments = [
      for (final s in strokes)
        for (var i = 0; i + 1 < s.length; i++) (spots[s[i]], spots[s[i + 1]]),
    ];
    final shown = f * segments.length;
    for (final (i, (a, b)) in segments.indexed) {
      final part = (shown - i).clamp(0.0, 1.0);
      final n = ((b.x - a.x).abs() > (b.y - a.y).abs() ? (b.x - a.x).abs() : (b.y - a.y).abs()) ~/ 3;
      for (var k = 0; k <= n * part; k++) {
        final t = k / (n == 0 ? 1 : n);
        canvas.drawRect(
          Rect.fromLTWH((a.x + (b.x - a.x) * t).roundToDouble(), (a.y + (b.y - a.y) * t).roundToDouble(), 1, 1),
          _p..color = pc(P.sand),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => true;
}
