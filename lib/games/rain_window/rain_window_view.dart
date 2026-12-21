import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/rain_window/rain_window_logic.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class RainWindowView extends StatefulWidget {
  const RainWindowView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<RainWindowView> createState() => RainWindowViewState();
}

@visibleForTesting
class RainWindowViewState extends GameLoopState<RainWindowView> {
  late final RainWindow window = RainWindow(RainWindowGenerator.generate(widget.config));
  final ValueNotifier<int> _frame = ValueNotifier(0);

  /// Wet streaks left behind the led drop, fading out: x, y, age.
  final List<(double, double, double)> trail = [];
  bool _finished = false;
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
    final event = window.update(dt);
    if (event != RainEvent.none) {
      switch (event) {
        case RainEvent.merged:
          scope.sfx(Sfx.pop);
        case RainEvent.filled:
          scope
            ..sfx(chimes[window.full % chimes.length])
            ..haptic(Haptic.light);
        case RainEvent.complete:
          scope
            ..sfx(Sfx.success)
            ..haptic(Haptic.medium);
          _finishIn = 1.8;
        case RainEvent.none:
          break;
      }
      scope.progress.value = window.full / window.rings.length;
      setState(() {});
    }
    final h = window.held;
    if (h != null && (trail.isEmpty || (trail.last.$1 - h.x).abs() + (trail.last.$2 - h.y).abs() > 3)) {
      trail.add((h.x, h.y, loopTime));
    }
    trail.removeWhere((t) => loopTime - t.$3 > 1.6);
    if (_finishIn > 0) {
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
      LevelResult(
        completed: true,
        stars: 3,
        score: window.rings.length * 50 + window.water * 5,
        time: scope.elapsed,
        stats: {'drops': window.merges},
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (d) => window.grab(d.localPosition.dx, d.localPosition.dy),
          onPanUpdate: (d) => window.lead(d.localPosition.dx, d.localPosition.dy),
          onPanEnd: (_) => window.letGo(),
          onPanCancel: window.letGo,
          onTapUp: (d) {
            if (window.split(d.localPosition.dx, d.localPosition.dy)) scope.sfx(Sfx.tick);
          },
          child: CustomPaint(size: kGameSize, painter: _WindowPainter(this, _frame)),
        ),
      ),
      Positioned(
        left: 6,
        top: 8,
        child: IgnorePointer(child: PixelText('RINGS ${window.full}/${window.rings.length}')),
      ),
    ],
  );
}

class _WindowPainter extends CustomPainter {
  _WindowPainter(this.v, Listenable repaint) : super(repaint: repaint);

  final RainWindowViewState v;
  static final Paint _p = pixelPaint();

  /// City blocks: x, width, height, lit window pattern.
  static final List<(int, int, int, int)> _city = () {
    final rng = SeededRng(9);
    final out = <(int, int, int, int)>[];
    for (var x = 8; x < 172;) {
      final w = rng.range(14, 26);
      out.add((x, w, rng.range(50, 130), rng.nextInt(1 << 20)));
      x += w;
    }
    return out;
  }();

  void _rect(Canvas c, double x, double y, double w, double h, Color color) =>
      c.drawRect(Rect.fromLTWH(x, y, w, h), _p..color = color);

  /// A filled pixel disc, row by row.
  void _disc(Canvas c, double cx, double cy, double r, Color color) {
    final x0 = cx.roundToDouble();
    final y0 = cy.roundToDouble();
    for (var dy = -r.floor(); dy <= r.floor(); dy++) {
      final half = _half(r, dy);
      _rect(c, x0 - half, y0 + dy, half * 2 + 1, 1, color);
    }
  }

  static double _half(double r, int dy) {
    var h = 0;
    while ((h + 1) * (h + 1) + dy * dy <= r * r) {
      h++;
    }
    return h.toDouble();
  }

  void _circle(Canvas c, double cx, double cy, double r, Color color) {
    var before = -1.0;
    for (var dy = -r.floor(); dy <= r.floor(); dy++) {
      final h = _half(r, dy);
      final next = dy < r.floor() ? _half(r, dy + 1) : -1.0;
      final inner = (dy <= 0 ? before : next) + 1;
      final w = (h - (inner < 0 ? 0 : inner)).clamp(0, 99) + 1;
      _rect(c, cx - h, cy + dy, w.toDouble(), 1, color);
      _rect(c, cx + h - w + 1, cy + dy, w.toDouble(), 1, color);
      before = h;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final still = v.scope.reduceMotion;
    final t = v.loopTime;
    _rect(canvas, 0, 0, 180, 320, pc(P.navy));
    // Evening sky and city behind the glass.
    for (var i = 0; i < 6; i++) {
      _rect(canvas, 8, 32.0 + i * 43, 164, 43, Color.lerp(pc(P.ink), pc(P.lilac), 0.07 * i)!);
    }
    for (final (x, w, h, lights) in _city) {
      _rect(canvas, x.toDouble(), 288.0 - h, w - 1.0, h.toDouble(), pc(P.navy));
      var bit = 0;
      for (var wy = 288 - h + 6; wy < 280; wy += 9) {
        for (var wx = x + 3; wx < x + w - 5; wx += 6) {
          final on = (lights >> (bit++ % 20)) & 1 == 1;
          if (on) {
            _rect(
              canvas,
              wx.toDouble(),
              wy.toDouble(),
              3,
              4,
              pc(bit % 3 == 0 ? P.sand : P.orange).withValues(alpha: 0.75),
            );
          }
        }
      }
    }
    // Far rain.
    for (var i = 0; i < 26; i++) {
      final fall = still ? 0.0 : t * (90 + i * 3);
      _rect(canvas, 10.0 + (i * 53) % 158, 34 + (i * 71 + fall) % 246, 1, 5, pc(P.grey).withValues(alpha: 0.28));
    }
    // Frame and sill.
    final wood = pc(P.brown);
    _rect(canvas, 4, 28, 172, 5, wood);
    _rect(canvas, 4, 28, 5, 262, wood);
    _rect(canvas, 171, 28, 5, 262, wood);
    _rect(canvas, 0, 287, 180, 9, wood);
    _rect(canvas, 0, 287, 180, 2, pc(P.sand));
    _rect(canvas, 0, 296, 180, 24, pc(P.ink));

    for (final (x, y, age) in v.trail) {
      _rect(
        canvas,
        x.roundToDouble() - 1,
        y.roundToDouble() - 1,
        3,
        3,
        pc(P.teal).withValues(alpha: 0.35 * (1 - (t - age) / 1.6)),
      );
    }
    final w = v.window;
    for (final r in w.rings) {
      _circle(canvas, r.x.roundToDouble(), r.y.roundToDouble(), r.radius, pc(r.full ? P.yellow : P.sand));
      if (!r.full) TinyDigits.draw(canvas, '${r.size}', r.x, r.y.roundToDouble() - 2, pc(P.sand));
    }
    for (final d in w.drops) {
      final glow = d.ring != null;
      _disc(canvas, d.x, d.y, d.radius, pc(P.navy).withValues(alpha: 0.5));
      _disc(canvas, d.x, d.y, d.radius - 1, pc(glow ? P.teal : P.blue).withValues(alpha: glow ? 0.95 : 0.8));
      final hx = (d.x - d.radius / 2).roundToDouble();
      final hy = (d.y - d.radius / 2).roundToDouble();
      _rect(canvas, hx, hy, 2, 2, pc(P.white));
      TinyDigits.draw(canvas, '${d.size}', d.x, d.y.roundToDouble() - 2, pc(P.white));
    }
  }

  @override
  bool shouldRepaint(_WindowPainter old) => true;
}
