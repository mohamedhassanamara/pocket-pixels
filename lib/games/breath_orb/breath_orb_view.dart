import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/breath_orb/breath_orb_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class BreathOrbView extends StatefulWidget {
  const BreathOrbView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<BreathOrbView> createState() => _BreathOrbViewState();
}

class _BreathOrbViewState extends GameLoopState<BreathOrbView> {
  late final BreathSession session = BreathSession(BreathOrbGenerator.generate(widget.config));
  double _finishIn = -1;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    if (_finishIn > 0) {
      _finishIn -= dt;
      if (_finishIn <= 0) _finish();
      return;
    }
    if (session.update(dt)) _onPhaseChange();
    scope.progress.value = session.progress;
    setState(() {});
  }

  void _onPhaseChange() {
    if (session.done) {
      scope.sfx(Sfx.chime5);
      _finishIn = 1.2;
      return;
    }
    final s = switch (session.phase) {
      BreathPhase.inhale => Sfx.chime3,
      BreathPhase.hold => Sfx.chime4,
      BreathPhase.exhale => Sfx.chime1,
      BreathPhase.rest => Sfx.chime2,
      null => null,
    };
    if (s != null) scope.sfx(s);
    scope.haptic(Haptic.select);
  }

  void _finish() {
    stopLoop();
    final cycles = session.mission.cycles;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: BreathOrbGenerator.stars(),
        score: BreathOrbGenerator.score(cycles),
        time: scope.elapsed,
        stats: {'cycles': cycles},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final phase = session.phase;
    final mission = session.mission;
    final label = session.done ? 'WELL DONE' : (phase?.label ?? 'GET READY');
    final cycle = math.min(session.cyclesDone + 1, mission.cycles);
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _OrbPainter(size: session.size, time: loopTime, extras: !scope.reduceMotion, phase: phase),
          ),
        ),
        Positioned(
          top: 12,
          left: 0,
          right: 0,
          child: PixelText(mission.pattern.name, align: TextAlign.center, color: pc(P.lilac)),
        ),
        Positioned(
          top: 236,
          left: 0,
          right: 0,
          child: PixelText(label, size: 16, align: TextAlign.center, color: pc(P.white)),
        ),
        Positioned(
          top: 262,
          left: 0,
          right: 0,
          child: PixelText(
            session.done ? '' : '${session.countdown}',
            size: 16,
            align: TextAlign.center,
            color: pc(P.sand),
          ),
        ),
        Positioned(
          top: 296,
          left: 0,
          right: 0,
          child: PixelText('CYCLE $cycle/${mission.cycles}', align: TextAlign.center, color: pc(P.grey)),
        ),
      ],
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({required this.size, required this.time, required this.extras, required this.phase});

  final double size;
  final double time;
  final bool extras;
  final BreathPhase? phase;

  static const cx = 90.0;
  static const cy = 128.0;
  static const minR = 18.0;
  static const maxR = 62.0;

  void _disc(Canvas canvas, double r, Paint paint) {
    final ri = r.round();
    for (var dy = -ri; dy <= ri; dy++) {
      final w = math.sqrt(math.max(0, r * r - dy * dy)).round();
      if (w == 0) continue;
      canvas.drawRect(Rect.fromLTWH(cx - w, cy + dy, w * 2.0, 1), paint);
    }
  }

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, pixelPaint(pc(P.navy)));
    final r = minR + (maxR - minR) * size;
    // Fixed faint guide ring at full size.
    final guide = pixelPaint(pc(P.ink));
    _disc(canvas, maxR + 2, guide);
    _disc(canvas, maxR, pixelPaint(pc(P.navy)));
    _disc(canvas, r + 2, pixelPaint(pc(P.lilac)));
    _disc(canvas, r, pixelPaint(pc(P.teal)));
    // Soft highlight.
    final h = pixelPaint(pc(P.white));
    final hs = math.max(2, (r / 6).round()).toDouble();
    canvas
      ..drawRect(Rect.fromLTWH((cx - r * 0.45).roundToDouble(), (cy - r * 0.5).roundToDouble(), hs, hs), h)
      ..drawRect(Rect.fromLTWH((cx - r * 0.45 + hs).roundToDouble(), (cy - r * 0.5 + hs).roundToDouble(), 2, 2), h);
    if (!extras) return;
    // Slowly orbiting motes; they glow a little brighter on holds.
    final mote = pixelPaint(pc(phase == BreathPhase.hold || phase == BreathPhase.rest ? P.sand : P.slate));
    for (var i = 0; i < 8; i++) {
      final a = time * 0.4 + i * math.pi / 4;
      final d = r + 10 + math.sin(time * 1.5 + i) * 2;
      canvas.drawRect(
        Rect.fromLTWH((cx + math.cos(a) * d).roundToDouble(), (cy + math.sin(a) * d).roundToDouble(), 2, 2),
        mote,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) => true;
}
