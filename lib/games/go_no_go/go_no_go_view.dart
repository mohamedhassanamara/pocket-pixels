import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_logic.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_sprites.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class GoNoGoView extends StatefulWidget {
  const GoNoGoView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<GoNoGoView> createState() => _GoNoGoViewState();
}

class _GoNoGoViewState extends GameLoopState<GoNoGoView> {
  late final GoNoGoLogic logic = GoNoGoLogic(GoNoGoGenerator.generate(widget.config));
  late final TextPainter _tapLabel = _text('TAP', pc(P.green));
  late final TextPainter _skipLabel = _text('SKIP', pc(P.red));
  int _fxSlot = -1;
  GoEvent _fx = GoEvent.none;
  double _fxTimer = 0;
  double _finishTimer = -1;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  static TextPainter _text(String s, Color color) => TextPainter(
    text: TextSpan(
      text: s,
      style: pixelStyle(color: color, height: 1),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void dispose() {
    _tapLabel.dispose();
    _skipLabel.dispose();
    super.dispose();
  }

  @override
  void tick(double dt) {
    if (_fxTimer > 0) _fxTimer -= dt;
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) _finish();
      setState(() {});
      return;
    }
    final slot = logic.current.slot;
    switch (logic.update(dt)) {
      case GoEvent.show:
        scope.sfx(Sfx.tick);
      case GoEvent.miss:
        scope.sfx(Sfx.bump);
        _setFx(slot, GoEvent.miss);
      case GoEvent.finished:
        _finishTimer = 0.3;
      case GoEvent.none || GoEvent.hit || GoEvent.falseAlarm || GoEvent.reject:
        break;
    }
    scope.progress.value = logic.progress;
    setState(() {});
  }

  void _setFx(int slot, GoEvent e) {
    _fxSlot = slot;
    _fx = e;
    _fxTimer = 0.3;
  }

  void _finish() {
    stopLoop();
    final avg = logic.avgReactionMs;
    final acc = logic.accuracy;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: GoNoGoLogic.stars(acc),
        score: GoNoGoLogic.score(logic.hits, logic.rejections, logic.falseAlarms, avg),
        time: scope.elapsed,
        stats: {
          'reactionMs': ?avg,
          'accuracy': (acc * 100).round(),
          'falseAlarms': logic.falseAlarms,
          'misses': logic.misses,
        },
      ),
    );
  }

  void _tap(Offset p) {
    if (!logic.showing) return;
    final slot = logic.current.slot;
    if (!GoNoGoLayout.hits(slot, p.dx, p.dy)) return;
    final e = logic.tap();
    if (e == GoEvent.hit) {
      scope
        ..sfx(Sfx.pop)
        ..haptic(Haptic.light);
    } else if (e == GoEvent.falseAlarm) {
      scope
        ..sfx(Sfx.fail)
        ..haptic(Haptic.heavy);
      shake(3);
    }
    _setFx(slot, e);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: CustomPaint(
        size: kGameSize,
        painter: _GoPainter(
          logic: logic,
          tapLabel: _tapLabel,
          skipLabel: _skipLabel,
          fxSlot: _fxTimer > 0 ? _fxSlot : -1,
          fx: _fx,
          fxTimer: _fxTimer,
          shake: shakeOffset,
        ),
      ),
    );
  }
}

class _GoPainter extends CustomPainter {
  _GoPainter({
    required this.logic,
    required this.tapLabel,
    required this.skipLabel,
    required this.fxSlot,
    required this.fx,
    required this.fxTimer,
    required this.shake,
  });

  final GoNoGoLogic logic;
  final TextPainter tapLabel;
  final TextPainter skipLabel;
  final int fxSlot;
  final GoEvent fx;
  final double fxTimer;
  final Offset shake;

  static final Paint _fill = pixelPaint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    final atlas = SpriteAtlas.instance;
    // Legend: TAP <good>   SKIP <bad> [<look-alike>]
    _fill.color = pc(P.ink);
    canvas.drawRect(const Rect.fromLTWH(4, 8, 172, 32), _fill);
    final reverse = logic.level.reverse;
    (reverse ? skipLabel : tapLabel).paint(canvas, Offset(reverse ? 6 : 10, 20));
    atlas.draw(canvas, GoNoGoSprites.good, reverse ? 42 : 38, 12, scale: 2);
    (reverse ? tapLabel : skipLabel).paint(canvas, Offset(reverse ? 82 : 78, 20));
    atlas.draw(canvas, GoNoGoSprites.urchin, 114, 12, scale: 2);
    if (logic.level.lookAlikeCount > 0) atlas.draw(canvas, GoNoGoSprites.lookAlike, 144, 12, scale: 2);
    // Faint slot dots.
    _fill.color = pc(P.ink);
    for (var s = 0; s < GoNoGoLayout.slots; s++) {
      final (cx, cy) = GoNoGoLayout.center(s);
      canvas.drawRect(Rect.fromLTWH(cx - 1, cy + 16, 2, 2), _fill);
    }
    if (logic.showing) {
      final stim = logic.current;
      final (cx, cy) = GoNoGoLayout.center(stim.slot);
      final sprite = switch (stim.kind) {
        StimKind.good => GoNoGoSprites.good,
        StimKind.bad => GoNoGoSprites.urchin,
        StimKind.lookAlike => GoNoGoSprites.lookAlike,
      };
      // Two-frame pop-in.
      final scale = logic.t < 0.05 ? 1.0 : 2.0;
      final half = 6 * scale;
      atlas.draw(canvas, sprite, cx - half, cy - half, scale: scale);
      final w = (28 * logic.timeLeft).roundToDouble();
      _fill.color = pc(P.slate);
      canvas.drawRect(Rect.fromLTWH(cx - 14, cy + 16, 28, 2), _fill);
      _fill.color = pc(P.orange);
      canvas.drawRect(Rect.fromLTWH(cx - 14, cy + 16, w, 2), _fill);
    }
    if (fxSlot >= 0) {
      final (cx, cy) = GoNoGoLayout.center(fxSlot);
      switch (fx) {
        case GoEvent.hit:
          // Expanding 4-point burst.
          final r = (6 + (0.3 - fxTimer) * 40).roundToDouble();
          _fill.color = pc(P.yellow);
          for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)]) {
            canvas.drawRect(Rect.fromLTWH(cx + dx * r - 1, cy + dy * r - 1, 2, 2), _fill);
          }
        case GoEvent.falseAlarm:
          atlas.draw(canvas, Sprites.cross, cx - 6, cy - 6, scale: 2);
        case GoEvent.miss:
          atlas.draw(canvas, Sprites.question, cx - 5, cy - 6, scale: 2);
        case GoEvent.none || GoEvent.show || GoEvent.reject || GoEvent.finished:
          break;
      }
    }
  }

  @override
  bool shouldRepaint(_GoPainter old) => true;
}
