import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_logic.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_sprites.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class ArrowFlankerView extends StatefulWidget {
  const ArrowFlankerView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<ArrowFlankerView> createState() => _ArrowFlankerViewState();
}

class _ArrowFlankerViewState extends GameLoopState<ArrowFlankerView> {
  late final FlankerLogic logic = FlankerLogic(FlankerGenerator.generate(widget.config));
  late final TextPainter _ready = TextPainter(
    text: TextSpan(text: 'READY', style: pixelStyle(size: 16, height: 1)),
    textDirection: TextDirection.ltr,
  )..layout();
  int _pressed = -1;
  double _pressTimer = 0;
  double _finishTimer = -1;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void dispose() {
    _ready.dispose();
    super.dispose();
  }

  @override
  void tick(double dt) {
    if (_pressTimer > 0) _pressTimer -= dt;
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) _finish();
      return;
    }
    switch (logic.update(dt)) {
      case FlankerEvent.trialStart:
        scope.sfx(Sfx.tick);
      case FlankerEvent.timeout:
        scope
          ..sfx(Sfx.bump)
          ..haptic(Haptic.medium);
        shake(2, 0.18);
      case FlankerEvent.finished:
        _finishTimer = 0.3;
      case FlankerEvent.none || FlankerEvent.correct || FlankerEvent.wrong:
        break;
    }
    scope.progress.value = logic.progress;
    setState(() {});
  }

  void _finish() {
    stopLoop();
    final avg = logic.avgReactionMs;
    final acc = logic.accuracy;
    final cost = logic.flankerCostMs;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: FlankerLogic.stars(acc, avg, widget.config.difficulty),
        score: FlankerLogic.score(logic.correct, avg),
        time: scope.elapsed,
        stats: {'reactionMs': ?avg, 'accuracy': (acc * 100).round(), 'flankerCostMs': ?cost},
      ),
    );
  }

  void _tap(Offset p) {
    final dir = FlankerLayout.hit(p.dx, p.dy, logic.level.directions);
    if (dir == null) return;
    _pressed = dir;
    _pressTimer = 0.1;
    final e = logic.answer(dir);
    if (e == FlankerEvent.correct) {
      scope
        ..sfx(Sfx.select)
        ..haptic(Haptic.light);
    } else if (e == FlankerEvent.wrong) {
      scope
        ..sfx(Sfx.fail)
        ..haptic(Haptic.medium);
      shake(2, 0.18);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: CustomPaint(
        size: kGameSize,
        painter: _FlankerPainter(
          logic: logic,
          ready: _ready,
          pressed: _pressTimer > 0 ? _pressed : -1,
          shake: shakeOffset,
        ),
      ),
    );
  }
}

class _FlankerPainter extends CustomPainter {
  _FlankerPainter({required this.logic, required this.ready, required this.pressed, required this.shake});

  final FlankerLogic logic;
  final TextPainter ready;
  final int pressed;
  final Offset shake;

  static final Paint _fill = pixelPaint();
  static final Paint _line = pixelPaint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    const card = Rect.fromLTWH(4, 64, 172, 92);
    _fill.color = pc(P.ink);
    canvas.drawRect(card, _fill);
    final phase = logic.phase;
    final feedback = phase == FlankerPhase.feedback;
    _line.color = feedback ? pc(logic.lastResult == FlankerEvent.correct ? P.green : P.red) : pc(P.slate);
    strokeRectPx(canvas, card, _line);
    if (feedback) strokeRectPx(canvas, card.deflate(1), _line);
    if (phase == FlankerPhase.ready) {
      ready.paint(canvas, Offset((90 - ready.width / 2).roundToDouble(), 102));
    }
    final trial = logic.trial;
    final left = 18.0 + trial.offsetX;
    final rowY = FlankerLayout.rowY + trial.offsetY;
    if (phase == FlankerPhase.trial || (feedback && logic.lastResult != FlankerEvent.timeout)) {
      final white = pc(P.white);
      for (var i = 0; i < 5; i++) {
        final x = left + i * 30;
        final sprite = i == 2
            ? FlankerSprites.arrows[trial.target]
            : (trial.flanker < 0 ? FlankerSprites.bar : FlankerSprites.arrows[trial.flanker]);
        drawTinted(canvas, sprite, x, rowY, white, scale: 2);
      }
    }
    // Marker under the middle arrow so the eye knows where to look.
    _fill.color = pc(logic.level.reverse ? P.red : P.orange);
    canvas.drawRect(Rect.fromLTWH(left + 60 + 4, rowY + 28, 16, 2), _fill);
    // Reversed levels carry a second line as a reminder.
    if (logic.level.reverse) canvas.drawRect(Rect.fromLTWH(left + 60 + 4, rowY - 4, 16, 2), _fill);
    final tl = logic.timeLeft;
    _fill.color = pc(P.slate);
    canvas.drawRect(const Rect.fromLTWH(14, 144, 152, 3), _fill);
    if (tl > 0) {
      _fill.color = pc(tl < 0.3 ? P.red : P.orange);
      canvas.drawRect(Rect.fromLTWH(14, 144, (152 * tl).roundToDouble(), 3), _fill);
    }
    // Buttons.
    final dirs = logic.level.directions;
    for (var d = 0; d < dirs; d++) {
      final (x, y, w, h) = FlankerLayout.button(d, dirs);
      final r = Rect.fromLTWH(x, y, w, h);
      _fill.color = pc(d == pressed ? P.orange : P.blue);
      canvas.drawRect(r, _fill);
      _line.color = pc(P.white);
      strokeRectPx(canvas, r, _line);
      _line.color = pc(P.navy);
      strokeRectPx(canvas, r.deflate(1), _line);
      drawTinted(
        canvas,
        FlankerSprites.arrows[d],
        (x + w / 2 - 12).roundToDouble(),
        (y + h / 2 - 12).roundToDouble(),
        pc(P.white),
        scale: 2,
      );
    }
  }

  @override
  bool shouldRepaint(_FlankerPainter old) => true;
}
