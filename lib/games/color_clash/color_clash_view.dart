import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/color_clash/color_clash_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class ColorClashView extends StatefulWidget {
  const ColorClashView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<ColorClashView> createState() => _ColorClashViewState();
}

class _ColorClashViewState extends GameLoopState<ColorClashView> {
  late final ColorClashLogic logic = ColorClashLogic(ColorClashGenerator.generate(widget.config));
  final Map<int, TextPainter> _words = {};
  late final TextPainter _ready = _text('READY', 16, pc(P.white));
  late final TextPainter _askInk = _text('TAP THE INK', 8, pc(P.grey));
  late final TextPainter _askWord = _text('TAP THE WORD', 8, pc(P.navy));
  late final TextPainter _late = _text('TOO SLOW', 8, pc(P.yellow));
  double _finishTimer = -1;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  static TextPainter _text(String s, double size, Color color) => TextPainter(
    text: TextSpan(
      text: s,
      style: pixelStyle(size: size, color: color, height: 1),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  TextPainter _word(ClashTrial t) =>
      _words.putIfAbsent(t.word * 16 + t.ink, () => _text(kClashInks[t.word].word, 16, pc(kClashInks[t.ink].palette)));

  @override
  void dispose() {
    for (final t in [..._words.values, _ready, _late, _askInk, _askWord]) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  void tick(double dt) {
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) _finish();
      return;
    }
    final e = logic.update(dt);
    switch (e) {
      case ClashEvent.trialStart:
        scope.sfx(Sfx.tick);
      case ClashEvent.timeout:
        _onMiss(timeout: true);
      case ClashEvent.finished:
        _finishTimer = 0.3;
      case ClashEvent.none || ClashEvent.correct || ClashEvent.wrong:
        break;
    }
    scope.progress.value = logic.progress;
    setState(() {});
  }

  void _onMiss({required bool timeout}) {
    scope
      ..sfx(timeout ? Sfx.bump : Sfx.fail)
      ..haptic(Haptic.medium);
    shake(2, 0.18);
  }

  void _finish() {
    stopLoop();
    final time = scope.elapsed;
    final avg = logic.avgReactionMs;
    final acc = logic.accuracy;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: ColorClashLogic.stars(acc, avg, widget.config.difficulty),
        score: ColorClashLogic.score(logic.correct, avg),
        time: time,
        stats: {'reactionMs': ?avg, 'accuracy': (acc * 100).round(), 'mistakes': logic.wrong + logic.missed},
      ),
    );
  }

  void _tap(Offset p) {
    final i = ClashLayout.hit(p.dx, p.dy, logic.level.colorCount);
    if (i == null) return;
    final e = logic.answer(i);
    if (e == ClashEvent.correct) {
      scope
        ..sfx(Sfx.select)
        ..haptic(Haptic.light);
    } else if (e == ClashEvent.wrong) {
      _onMiss(timeout: false);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final showWord = logic.phase == ClashPhase.trial || logic.phase == ClashPhase.feedback;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: CustomPaint(
        size: kGameSize,
        painter: _ClashPainter(
          logic: logic,
          word: showWord ? _word(logic.trial) : null,
          ready: logic.phase == ClashPhase.ready ? _ready : null,
          late: _late,
          rule: !logic.level.showsRule ? null : (logic.trial.askWord ? _askWord : _askInk),
          shapeMode: scope.shapeMode,
          shake: shakeOffset,
        ),
      ),
    );
  }
}

class _ClashPainter extends CustomPainter {
  _ClashPainter({
    required this.logic,
    required this.word,
    required this.ready,
    required this.late,
    required this.rule,
    required this.shapeMode,
    required this.shake,
  });

  final ColorClashLogic logic;
  final TextPainter? word;
  final TextPainter? ready;
  final TextPainter late;

  /// What this trial asks for, when that changes within the level.
  final TextPainter? rule;
  final bool shapeMode;
  final Offset shake;

  static final Paint _fill = pixelPaint();
  static final Paint _line = pixelPaint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    // Word card.
    const card = Rect.fromLTWH(14, 56, 152, 100);
    _fill.color = pc(P.ink);
    canvas.drawRect(card, _fill);
    _line.color = pc(P.slate);
    strokeRectPx(canvas, card, _line);
    final r = ready;
    if (r != null) {
      r.paint(canvas, Offset((90 - r.width / 2).roundToDouble(), 98));
    }
    final w = word;
    final feedback = logic.phase == ClashPhase.feedback;
    if (w != null) {
      final trial = logic.trial;
      final ask = rule;
      if (ask != null) {
        // The word rule comes on a bright strip, so it can't be missed.
        if (trial.askWord) {
          _fill.color = pc(P.sand);
          canvas.drawRect(const Rect.fromLTWH(16, 58, 148, 14), _fill);
        }
        ask.paint(canvas, Offset((90 - ask.width / 2).roundToDouble(), 61));
      }
      final wordY = shapeMode ? 80.0 : 96.0;
      if (!feedback || logic.lastResult != ClashEvent.timeout) {
        w.paint(canvas, Offset((90 - w.width / 2).roundToDouble(), wordY));
        if (shapeMode) drawSymbol(canvas, kClashInks[trial.ink].symbol, 82, 104, scale: 2, color: w.text!.style!.color);
      } else {
        late.paint(canvas, Offset((90 - late.width / 2).roundToDouble(), 102));
      }
      // Time bar.
      final left = logic.timeLeft;
      _fill.color = pc(P.slate);
      canvas.drawRect(const Rect.fromLTWH(22, 144, 136, 4), _fill);
      if (left > 0) {
        _fill.color = pc(left < 0.3 ? P.red : P.orange);
        canvas.drawRect(Rect.fromLTWH(22, 144, (136 * left).roundToDouble(), 4), _fill);
      }
      if (feedback) {
        final ok = logic.lastResult == ClashEvent.correct;
        final good = ok ? pc(P.green) : pc(P.red);
        _line.color = good;
        strokeRectPx(canvas, card, _line);
        strokeRectPx(canvas, card.deflate(1), _line);
        SpriteAtlas.instance.draw(canvas, ok ? Sprites.check : Sprites.cross, 84, 166, scale: 2);
      }
    }
    // Answer buttons.
    final count = logic.level.colorCount;
    for (var i = 0; i < count; i++) {
      final (x, y, bw, bh) = ClashLayout.button(i, count);
      final rect = Rect.fromLTWH(x, y, bw, bh);
      _fill.color = pc(kClashInks[i].palette);
      canvas.drawRect(rect, _fill);
      _line.color = pc(P.white);
      strokeRectPx(canvas, rect, _line);
      _line.color = pc(P.navy);
      strokeRectPx(canvas, rect.deflate(1), _line);
      if (shapeMode) {
        drawSymbol(
          canvas,
          kClashInks[i].symbol,
          (x + bw / 2 - 8).roundToDouble(),
          (y + bh / 2 - 8).roundToDouble(),
          scale: 2,
          color: pc(P.navy),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ClashPainter old) => true;
}
