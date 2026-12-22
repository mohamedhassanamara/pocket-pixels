import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_logic.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_sprites.dart';

class SignalWatchView extends StatefulWidget {
  const SignalWatchView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<SignalWatchView> createState() => SignalWatchViewState();
}

@visibleForTesting
class SignalWatchViewState extends GameLoopState<SignalWatchView> {
  late final SignalWatch watch = SignalWatch(SignalWatchGenerator.generate(widget.config));
  final ValueNotifier<int> _frame = ValueNotifier(0);
  SignalEvent feedback = SignalEvent.none;
  double _feedbackFor = 0;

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
    if (_feedbackFor > 0) {
      _feedbackFor -= dt;
      if (_feedbackFor <= 0) setState(() => feedback = SignalEvent.none);
    }
    switch (watch.update(dt)) {
      case SignalEvent.blip:
        scope.sfx(Sfx.tick);
      case SignalEvent.miss:
        scope.sfx(Sfx.bump);
        _show(SignalEvent.miss);
      case SignalEvent.finished:
        _finish();
      case SignalEvent.none || SignalEvent.hit || SignalEvent.falseAlarm:
        break;
    }
    scope.progress.value = watch.progress;
    _frame.value++;
  }

  void _show(SignalEvent e) => setState(() {
    feedback = e;
    _feedbackFor = 0.6;
  });

  void _tap() {
    if (scope.paused.value) return;
    final e = watch.tap();
    if (e == SignalEvent.hit) {
      scope
        ..sfx(Sfx.chime4)
        ..haptic(Haptic.light);
    } else if (e == SignalEvent.falseAlarm) {
      scope
        ..sfx(Sfx.fail)
        ..haptic(Haptic.medium);
    } else {
      return;
    }
    _show(e);
  }

  void _finish() {
    stopLoop();
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: watch.stars,
        score: watch.score,
        time: scope.elapsed,
        stats: {
          'reactionMs': ?watch.reactionMs,
          'accuracy': (watch.accuracy * 100).round(),
          'falseAlarms': watch.falseAlarms,
          'misses': watch.misses,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (feedback) {
      SignalEvent.hit => ('GOT IT', P.green),
      SignalEvent.falseAlarm => ('NOT THAT ONE', P.red),
      SignalEvent.miss => ('IT GOT AWAY', P.orange),
      _ => ('Tap when you see it', P.grey),
    };
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _tap(),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(size: kGameSize, painter: _ScopePainter(this, _frame)),
          ),
          Positioned(left: 10, top: 14, child: PixelText('WATCH FOR', color: pc(P.sand))),
          Positioned(right: 10, top: 14, child: PixelText('${watch.hits}', color: pc(P.yellow))),
          Positioned(
            left: 0,
            right: 0,
            top: 262,
            child: PixelText(text, color: pc(color), align: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

class _ScopePainter extends CustomPainter {
  _ScopePainter(this.v, Listenable repaint) : super(repaint: repaint);

  final SignalWatchViewState v;
  static final Paint _p = pixelPaint();
  static const _cx = 90.0;
  static const _cy = 148.0;
  static const _r = 82;

  @override
  void paint(Canvas canvas, Size size) {
    void rect(double x, double y, double w, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), _p..color = c);
    rect(0, 0, 180, 320, pc(P.navy));
    rect(0, 0, 180, 42, pc(P.ink));
    drawTinted(canvas, SignalSprites.blips[v.watch.level.wanted]!, 92, 12, pc(P.yellow));

    // The round scope, row by row, with range rings and a cross.
    for (var dy = -_r; dy <= _r; dy++) {
      final h = math.sqrt(_r * _r - dy * dy).floorToDouble();
      rect(_cx - h, _cy + dy, h * 2, 1, pc(P.ink));
    }
    final line = Color.lerp(pc(P.ink), pc(P.green), 0.35)!;
    for (final r in [28, 55, _r]) {
      final steps = r * 6;
      for (var i = 0; i < steps; i++) {
        final a = i * 2 * math.pi / steps;
        rect(
          (_cx + r * math.cos(a)).roundToDouble(),
          (_cy + r * math.sin(a)).roundToDouble(),
          1,
          1,
          r == _r ? pc(P.green) : line,
        );
      }
    }
    rect(_cx - _r, _cy, _r * 2, 1, line);
    rect(_cx, _cy - _r, 1, _r * 2, line);

    // The hand and its fading tail.
    final tail = v.scope.reduceMotion ? 1 : 9;
    for (var k = tail - 1; k >= 0; k--) {
      final a = (v.watch.sweep - k * 0.007) * 2 * math.pi - math.pi / 2;
      final c = pc(P.green).withValues(alpha: k == 0 ? 0.9 : 0.28 * (1 - k / tail));
      for (var r = 2; r < _r - 1; r += 2) {
        rect((_cx + r * math.cos(a)).roundToDouble(), (_cy + r * math.sin(a)).roundToDouble(), 2, 2, c);
      }
    }
    final b = v.watch.current;
    if (b != null) {
      final a = b.angle * 2 * math.pi - math.pi / 2;
      drawTinted(
        canvas,
        SignalSprites.blips[b.kind]!,
        (_cx + b.radius * math.cos(a) - 5).roundToDouble(),
        (_cy + b.radius * math.sin(a) - 5).roundToDouble(),
        pc(P.white),
      );
    }
  }

  @override
  bool shouldRepaint(_ScopePainter old) => true;
}
