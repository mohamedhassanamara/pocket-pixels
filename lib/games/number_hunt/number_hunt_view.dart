import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/number_hunt/number_hunt_logic.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class NumberHuntView extends StatefulWidget {
  const NumberHuntView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<NumberHuntView> createState() => _NumberHuntViewState();
}

class _NumberHuntViewState extends GameLoopState<NumberHuntView> {
  late final NumberHuntLogic logic = NumberHuntLogic(NumberHuntGenerator.generate(widget.config));
  late final NumberHuntLayout layout = NumberHuntLayout(logic.level.size);
  late final List<TextPainter> _digits;
  late final List<TextPainter> _shadows;
  late final List<TextPainter> _headers;
  int _wrongCell = -1;
  double _wrongTimer = 0;
  double _popTimer = 0;
  int _popCell = -1;
  double _finishTimer = -1;

  @override
  void initState() {
    super.initState();
    final level = logic.level;
    final fontSize = layout.cell >= 40 ? 16.0 : 8.0;
    _digits = [
      for (var i = 0; i < level.count; i++)
        _text('${level.label(level.numbers[i])}', fontSize, pc(_digitColor(level.tileColors[i], level.textColors[i]))),
    ];
    _shadows = [for (var i = 0; i < level.count; i++) _text('${level.label(level.numbers[i])}', fontSize, pc(P.navy))];
    _headers = [for (var n = 1; n <= level.count; n++) _text('${level.label(n)}', 16, pc(P.orange))];
    startLoop();
  }

  static int _digitColor(int tile, int text) {
    if (text >= 0) return text;
    if (tile == P.yellow || tile == P.green || tile == P.teal || tile == P.pink || tile == P.lilac) return P.navy;
    return P.white;
  }

  static TextPainter _text(String s, double size, Color color) => TextPainter(
    text: TextSpan(
      text: s,
      style: pixelStyle(size: size, color: color, height: 1),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void dispose() {
    for (final t in [..._digits, ..._shadows, ..._headers]) {
      t.dispose();
    }
    super.dispose();
  }

  @override
  void tick(double dt) {
    var dirty = shakeOffset != Offset.zero;
    if (_wrongTimer > 0) {
      _wrongTimer -= dt;
      dirty = true;
    }
    if (_popTimer > 0) {
      _popTimer -= dt;
      dirty = true;
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) _finish();
    }
    if (dirty) setState(() {});
  }

  void _finish() {
    stopLoop();
    final time = scope.elapsed;
    final n = logic.level.count;
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: NumberHuntLogic.stars(time, logic.mistakes, n, tight: widget.config.tight(0.22) * widget.config.pace),
        score: NumberHuntLogic.score(time, logic.mistakes, n),
        time: time,
        stats: {'mistakes': logic.mistakes, 'timeMs': time.inMilliseconds},
      ),
    );
  }

  void _tap(Offset p) {
    final cell = layout.hit(p.dx, p.dy);
    if (cell == null) return;
    switch (logic.tap(cell)) {
      case HuntTap.ignored:
        return;
      case HuntTap.correct:
        scope.sfx(Sfx.tick);
        _popCell = cell;
        _popTimer = 0.12;
      case HuntTap.done:
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.light);
        _popCell = cell;
        _popTimer = 0.12;
        _finishTimer = 0.5;
      case HuntTap.wrong:
        scope
          ..sfx(Sfx.bump)
          ..haptic(Haptic.medium);
        _wrongCell = cell;
        _wrongTimer = 0.3;
        shake(2, 0.18);
    }
    scope.progress.value = logic.progress;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: CustomPaint(
        size: kGameSize,
        painter: _HuntPainter(
          logic: logic,
          layout: layout,
          digits: _digits,
          shadows: _shadows,
          header: logic.done ? null : _headers[logic.next - 1],
          wrongCell: _wrongTimer > 0 ? _wrongCell : -1,
          popCell: _popTimer > 0 ? _popCell : -1,
          shake: shakeOffset,
        ),
      ),
    );
  }
}

class _HuntPainter extends CustomPainter {
  _HuntPainter({
    required this.logic,
    required this.layout,
    required this.digits,
    required this.shadows,
    required this.header,
    required this.wrongCell,
    required this.popCell,
    required this.shake,
  });

  final NumberHuntLogic logic;
  final NumberHuntLayout layout;
  final List<TextPainter> digits;
  final List<TextPainter> shadows;
  final TextPainter? header;
  final int wrongCell;
  final int popCell;
  final Offset shake;

  static final Paint _plain = pixelPaint();
  static final Paint _border = pixelPaint();
  static final Paint _fill = pixelPaint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    final h = header;
    if (h != null) {
      final label = pc(P.grey);
      _fill.color = label;
      // "FIND" marker: a small arrow, then the next number.
      canvas.drawRect(const Rect.fromLTWH(60, 22, 8, 2), _fill);
      canvas.drawRect(const Rect.fromLTWH(66, 20, 2, 6), _fill);
      canvas.drawRect(const Rect.fromLTWH(68, 21, 1, 4), _fill);
      h.paint(canvas, Offset(76, 16 + (16 - h.height) / 2));
    }
    final level = logic.level;
    final cell = layout.cell;
    for (var i = 0; i < level.count; i++) {
      final (x, y) = layout.origin(i);
      final inset = i == popCell ? 3.0 : 1.0;
      final r = Rect.fromLTWH(x + inset, y + inset, cell - inset * 2, cell - inset * 2);
      final isFound = logic.found[i];
      final tile = level.tileColors[i];
      _plain.color = isFound ? pc(P.navy) : pc(tile >= 0 ? tile : P.ink);
      canvas.drawRect(r, _plain);
      _border.color = i == wrongCell ? pc(P.red) : pc(isFound ? P.ink : P.slate);
      strokeRectPx(canvas, r, _border);
      if (i == wrongCell) strokeRectPx(canvas, r.deflate(1), _border);
      if (isFound) continue;
      final d = digits[i];
      final dx = (r.center.dx - d.width / 2).roundToDouble();
      final dy = (r.center.dy - d.height / 2).roundToDouble();
      shadows[i].paint(canvas, Offset(dx + 1, dy + 1));
      d.paint(canvas, Offset(dx, dy));
    }
  }

  @override
  bool shouldRepaint(_HuntPainter old) => true;
}
