import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/view_flip.dart';
import 'package:pocket_pixels/games/depth/level_modifier.dart';

/// Lays the view modifiers of a level over a running game. [child] is 180x320.
class ModifierLayer extends StatefulWidget {
  const ModifierLayer({required this.modifiers, required this.reduceMotion, required this.child, super.key});

  final List<LevelModifier> modifiers;
  final bool reduceMotion;
  final Widget child;

  @override
  State<ModifierLayer> createState() => _ModifierLayerState();
}

class _ModifierLayerState extends State<ModifierLayer> with SingleTickerProviderStateMixin {
  static const _loop = 24.0;
  AnimationController? _time;

  bool _has(LevelModifier m) => widget.modifiers.contains(m);
  bool get _moves => widget.modifiers.any((m) => m.isWeather || m == LevelModifier.fog || m == LevelModifier.sway);

  @override
  void initState() {
    super.initState();
    if (_moves && !widget.reduceMotion) {
      _time = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
    }
  }

  @override
  void dispose() {
    _time?.dispose();
    super.dispose();
  }

  /// Light and dark swapped, colours kept apart.
  static const _negative = ColorFilter.matrix([
    -1, 0, 0, 0, 255, //
    0, -1, 0, 0, 255,
    0, 0, -1, 0, 255,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    var child = widget.child;
    if (widget.modifiers.isEmpty) return child;
    if (_has(LevelModifier.upsideDown)) {
      child = Transform.flip(flipY: true, child: ViewFlip(y: true, child: child));
    }
    if (_has(LevelModifier.negative)) {
      // With its own backdrop, or see-through games would keep a dark one.
      child = ColorFiltered(
        colorFilter: _negative,
        child: ColoredBox(color: pc(P.navy), child: child),
      );
    }
    if (_has(LevelModifier.sway) && _time != null) {
      child = AnimatedBuilder(
        animation: _time!,
        builder: (context, child) {
          final a = _time!.value * math.pi * 2;
          return Transform.translate(
            offset: Offset((math.sin(a * 7) * 3).roundToDouble(), (math.sin(a * 5) * 4).roundToDouble()),
            child: child,
          );
        },
        child: child,
      );
    }
    final tint = [
      for (final m in widget.modifiers)
        if (m.isLight) pc(m.color).withValues(alpha: 0.14),
    ];
    final paints = widget.modifiers.any((m) => m.isWeather || m == LevelModifier.fog);
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        for (final c in tint) IgnorePointer(child: ColoredBox(color: c)),
        if (paints)
          IgnorePointer(
            child: RepaintBoundary(child: CustomPaint(painter: _SkyPainter(widget.modifiers, _time))),
          ),
      ],
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.modifiers, this.time) : super(repaint: time);

  final List<LevelModifier> modifiers;
  final Animation<double>? time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = (time?.value ?? 0.25) * _ModifierLayerState._loop;
    for (final m in modifiers) {
      switch (m) {
        case LevelModifier.fog:
          _fog(canvas, t);
        case LevelModifier.rain:
          _drops(canvas, t, pixelPaint(pc(P.blue).withValues(alpha: 0.45)), 200, 5);
        case LevelModifier.snow:
          _drops(canvas, t, pixelPaint(pc(P.white).withValues(alpha: 0.5)), 20, 2);
        case _:
          break;
      }
    }
  }

  /// Every drop crosses the picture a whole number of times per loop.
  void _drops(Canvas canvas, double t, Paint paint, int speed, double length) {
    const h = 330;
    final laps = (speed * _ModifierLayerState._loop / h).round();
    for (var i = 0; i < 26; i++) {
      final y = (i * 97 % h + t / _ModifierLayerState._loop * laps * h) % h - 5;
      final x = (i * 53 + (length == 2 ? math.sin(t * math.pi / 3 + i) * 4 : 0)) % 180;
      canvas.drawRect(Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), length == 2 ? 2 : 1, length), paint);
    }
  }

  /// Four banks of cloud, light enough to guess what is behind them.
  void _fog(Canvas canvas, double t) {
    final paint = pixelPaint(pc(P.grey).withValues(alpha: 0.42));
    for (var i = 0; i < 4; i++) {
      final way = i.isEven ? 1 : -1;
      final x = ((i * 90 + way * t / _ModifierLayerState._loop * 520) % 260 - 80).roundToDouble();
      final y = 60.0 + i * 62;
      canvas
        ..drawRect(Rect.fromLTWH(x + 12, y, 44, 8), paint)
        ..drawRect(Rect.fromLTWH(x, y + 8, 76, 12), paint)
        ..drawRect(Rect.fromLTWH(x + 8, y + 20, 56, 6), paint);
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.modifiers != modifiers;
}
