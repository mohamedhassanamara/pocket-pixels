import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/echo_tones/echo_tones_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

/// 12x12 white masks, one per pad, so pads differ without colour.
abstract final class EchoShapes {
  static const List<Sprite> masks = [
    [
      '....4444....',
      '..44444444..',
      '.4444444444.',
      '.4444444444.',
      '444444444444',
      '444444444444',
      '444444444444',
      '444444444444',
      '.4444444444.',
      '.4444444444.',
      '..44444444..',
      '....4444....',
    ], // circle
    [
      '.....44.....',
      '.....44.....',
      '....4444....',
      '....4444....',
      '...444444...',
      '...444444...',
      '..44444444..',
      '..44444444..',
      '.4444444444.',
      '.4444444444.',
      '444444444444',
      '444444444444',
    ], // triangle
    [
      '444444444444',
      '444444444444',
      '44........44',
      '44........44',
      '44..4444..44',
      '44..4444..44',
      '44..4444..44',
      '44..4444..44',
      '44........44',
      '44........44',
      '444444444444',
      '444444444444',
    ], // framed square
    [
      '44........44',
      '444......444',
      '.444....444.',
      '..444..444..',
      '...444444...',
      '....4444....',
      '....4444....',
      '...444444...',
      '..444..444..',
      '.444....444.',
      '444......444',
      '44........44',
    ], // cross
  ];

  static const List<int> colors = [P.teal, P.pink, P.yellow, P.blue];
}

class EchoTonesView extends StatefulWidget {
  const EchoTonesView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<EchoTonesView> createState() => _EchoTonesViewState();
}

class _EchoTonesViewState extends GameLoopState<EchoTonesView> {
  late final EchoLogic logic = EchoLogic(EchoGenerator.generate(widget.config));
  int? _pressed;
  double _pressTime = 0;
  double _finishTimer = -1;
  String _banner = 'WATCH';

  static const padSize = 76.0;
  static const gap = 6.0;
  static const double left = (180 - padSize * 2 - gap) / 2;
  static const top = 92.0;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  static Rect padRect(int i) =>
      Rect.fromLTWH(left + (i % 2) * (padSize + gap), top + (i ~/ 2) * (padSize + gap), padSize, padSize);

  @override
  void tick(double dt) {
    final before = logic.playbackLit;
    final event = logic.tick(dt);
    var dirty = before != logic.playbackLit || shakeOffset != Offset.zero;
    switch (event) {
      case EchoEvent.playPad:
        scope.sfx(chimes[logic.eventPad]);
      case EchoEvent.startInput:
        _banner = logic.level.backwards ? 'BACKWARDS!' : 'YOUR TURN';
        dirty = true;
      case EchoEvent.startWatch:
        _banner = 'WATCH';
        dirty = true;
      case EchoEvent.none:
        break;
    }
    if (_pressed != null) {
      _pressTime -= dt;
      if (_pressTime <= 0) {
        _pressed = null;
        dirty = true;
      }
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) _finish();
    }
    if (dirty) setState(() {});
  }

  void _finish() {
    stopLoop();
    final ok = logic.phase == EchoPhase.done;
    final time = scope.elapsed;
    widget.onFinish(
      LevelResult(
        completed: ok,
        stars: ok ? EchoLogic.stars(logic.mistakes) : 0,
        score: ok ? EchoLogic.score(logic.best, logic.mistakes, time) : 0,
        time: time,
        stats: {'sequence': logic.best, 'mistakes': logic.mistakes},
      ),
    );
  }

  void _tap(Offset p) {
    var pad = -1;
    for (var i = 0; i < 4; i++) {
      if (padRect(i).contains(p)) pad = i;
    }
    if (pad < 0) return;
    final outcome = logic.press(pad);
    if (outcome == PressOutcome.ignored) return;
    _pressed = pad;
    _pressTime = 0.22;
    switch (outcome) {
      case PressOutcome.correct:
        scope
          ..sfx(chimes[pad])
          ..haptic(Haptic.light);
      case PressOutcome.roundClear:
        scope
          ..sfx(chimes[pad])
          ..haptic(Haptic.light);
        _banner = 'NICE!';
      case PressOutcome.levelClear:
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.medium);
        _banner = 'CLEAR!';
        _finishTimer = 0.9;
      case PressOutcome.mistake:
        scope
          ..sfx(Sfx.fail)
          ..haptic(Haptic.heavy);
        _banner = 'TRY AGAIN';
        shake(1.5);
      case PressOutcome.failed:
        scope
          ..sfx(Sfx.fail)
          ..haptic(Haptic.heavy);
        _banner = 'OUT OF LIVES';
        shake(1.5);
        _finishTimer = 0.9;
      case PressOutcome.ignored:
        break;
    }
    scope.progress.value = logic.best / logic.level.target;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final input = logic.phase == EchoPhase.input;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: Stack(
        children: [
          CustomPaint(size: kGameSize, painter: _EchoPainter(logic, _pressed, shakeOffset)),
          Positioned(
            top: 18,
            left: 0,
            right: 0,
            child: PixelText(_banner, align: TextAlign.center, color: pc(input ? P.white : P.lilac)),
          ),
          Positioned(top: 58, right: 10, child: PixelText('${logic.length}/${logic.level.target}', color: pc(P.grey))),
        ],
      ),
    );
  }
}

class _EchoPainter extends CustomPainter {
  _EchoPainter(this.logic, this.pressed, this.shake);

  final EchoLogic logic;
  final int? pressed;
  final Offset shake;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    final ink = pixelPaint(pc(P.ink));
    final white = pixelPaint(pc(P.white));
    // Phase strip under the banner.
    final input = logic.phase == EchoPhase.input;
    canvas.drawRect(const Rect.fromLTWH(40, 34, 100, 2), pixelPaint(pc(input ? P.white : P.lilac)));
    // Lives.
    for (var i = 0; i < logic.level.lives; i++) {
      if (i < logic.lives) {
        SpriteAtlas.instance.draw(canvas, Sprites.heart, 10 + i * 10, 59);
      } else {
        canvas.drawRect(Rect.fromLTWH(11 + i * 10.0, 61, 5, 2), pixelPaint(pc(P.slate)));
      }
    }
    for (var i = 0; i < 4; i++) {
      final r = _EchoTonesViewState.padRect(i);
      final color = pc(EchoShapes.colors[i]);
      final lit = logic.playbackLit == i || pressed == i;
      canvas.drawRect(r, lit ? pixelPaint(color) : ink);
      final edge = pixelPaint(lit ? pc(P.white) : color);
      strokeRectPx(canvas, r, edge);
      strokeRectPx(canvas, r.deflate(1), edge);
      drawTinted(canvas, EchoShapes.masks[i], r.center.dx - 12, r.center.dy - 12, lit ? pc(P.white) : color, scale: 2);
    }
    // Input progress dots.
    final n = logic.length;
    final w = n * 9 - 2;
    final x0 = ((180 - w) / 2).floorToDouble();
    final done = pixelPaint(pc(P.lilac));
    final todo = pixelPaint(pc(P.slate));
    for (var i = 0; i < n; i++) {
      final filled = input ? i < logic.inputIndex : (logic.phase == EchoPhase.done || i < logic.best);
      final r = Rect.fromLTWH(x0 + i * 9, 270, 7, 7);
      canvas.drawRect(r, filled ? done : todo);
      if (filled) strokeRectPx(canvas, r, white);
    }
  }

  @override
  bool shouldRepaint(_EchoPainter old) => true;
}
