import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/n_back_blocks/n_back_blocks_logic.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

enum _Feedback { none, hit, falseAlarm, miss }

class NBackBlocksView extends StatefulWidget {
  const NBackBlocksView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<NBackBlocksView> createState() => _NBackBlocksViewState();
}

class _NBackBlocksViewState extends GameLoopState<NBackBlocksView> {
  late final NBackLogic logic = NBackLogic(NBackGenerator.generate(widget.config));
  _Feedback _feedback = _Feedback.none;
  double _feedbackTime = 0;
  double _finishTimer = -1;
  bool _wasVisible = false;

  static const cell = 42.0;
  static const double gridLeft = (180 - cell * 3) / 2;
  static const gridTop = 72.0;
  static const button = Rect.fromLTWH(20, 248, 140, 44);

  static Rect cellRect(int i) => Rect.fromLTWH(gridLeft + (i % 3) * cell, gridTop + (i ~/ 3) * cell, cell, cell);

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    final event = logic.tick(dt);
    var dirty = logic.blockVisible != _wasVisible || shakeOffset != Offset.zero;
    _wasVisible = logic.blockVisible;
    if (event == NBackEvent.newStep) {
      scope.sfx(Sfx.tick);
      if (logic.lastWasMiss) _show(_Feedback.miss);
      final level = logic.level;
      scope.progress.value = logic.step / level.length;
      dirty = true;
    } else if (event == NBackEvent.finished) {
      if (logic.lastWasMiss) _show(_Feedback.miss);
      scope.progress.value = 1;
      _finishTimer = 0.6;
      dirty = true;
    }
    if (_feedbackTime > 0) {
      _feedbackTime -= dt;
      if (_feedbackTime <= 0) {
        _feedback = _Feedback.none;
        dirty = true;
      }
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) _finish();
    }
    if (dirty) setState(() {});
  }

  void _show(_Feedback f) {
    _feedback = f;
    _feedbackTime = 0.6;
  }

  void _finish() {
    stopLoop();
    final acc = logic.accuracy;
    final stars = NBackLogic.stars(acc);
    final time = scope.elapsed;
    widget.onFinish(
      LevelResult(
        completed: stars > 0,
        stars: stars,
        score: stars > 0 ? NBackLogic.score(logic.level, acc) : 0,
        time: time,
        stats: {
          'accuracy': acc,
          'hits': logic.hits,
          'misses': logic.misses,
          'falseAlarms': logic.falseAlarms,
          if (logic.level.n == 3 && acc == 100) 'nbackPerfect3': 1,
        },
      ),
    );
  }

  void _tap(Offset p) {
    if (!button.inflate(6).contains(p)) return;
    switch (logic.press()) {
      case NBackPress.ignored:
        return;
      case NBackPress.hit:
        scope
          ..sfx(Sfx.chime3)
          ..haptic(Haptic.light);
        _show(_Feedback.hit);
      case NBackPress.falseAlarm:
        scope
          ..sfx(Sfx.bump)
          ..haptic(Haptic.heavy);
        _show(_Feedback.falseAlarm);
        shake(1);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final n = logic.level.n;
    final scoring = logic.scoring && !logic.finished;
    final banner = logic.step < 0 ? 'GET READY' : (scoring ? 'MATCH?' : 'WATCH');
    final (fbText, fbColor) = switch (_feedback) {
      _Feedback.hit => ('MATCH!', P.green),
      _Feedback.falseAlarm => ('NOT A MATCH', P.red),
      _Feedback.miss => ('MISSED ONE', P.orange),
      _Feedback.none => ('', P.white),
    };
    final shown = (logic.step + 1).clamp(0, logic.level.length);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: Stack(
        children: [
          CustomPaint(size: kGameSize, painter: _NBackPainter(logic, _feedback, shakeOffset)),
          Positioned(
            top: 14,
            left: 0,
            right: 0,
            child: PixelText(banner, align: TextAlign.center, color: pc(scoring ? P.white : P.lilac)),
          ),
          Positioned(top: 44, left: 10, child: PixelText('$n-BACK', color: pc(P.lilac))),
          Positioned(top: 44, right: 10, child: PixelText('$shown/${logic.level.length}', color: pc(P.grey))),
          Positioned(
            top: 214,
            left: 0,
            right: 0,
            child: PixelText(fbText, align: TextAlign.center, color: pc(fbColor)),
          ),
          Positioned.fromRect(
            rect: button,
            child: Center(child: PixelText('MATCH', color: pc(scoring ? P.navy : P.grey))),
          ),
        ],
      ),
    );
  }
}

class _NBackPainter extends CustomPainter {
  _NBackPainter(this.logic, this.feedback, this.shake);

  final NBackLogic logic;
  final _Feedback feedback;
  final Offset shake;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    final scoring = logic.scoring && !logic.finished;
    canvas.drawRect(const Rect.fromLTWH(40, 30, 100, 2), pixelPaint(pc(scoring ? P.white : P.lilac)));
    final empty = pixelPaint(pc(P.ink));
    final edge = pixelPaint(pc(P.slate));
    final lilac = pixelPaint(pc(P.lilac));
    final white = pixelPaint(pc(P.white));
    final lit = logic.visibleCell;
    for (var i = 0; i < 9; i++) {
      final r = _NBackBlocksViewState.cellRect(i).deflate(2);
      canvas.drawRect(r, empty);
      strokeRectPx(canvas, r, edge);
      if (i == logic.visibleGhost) {
        strokeRectPx(canvas, r.deflate(3), lilac);
        strokeRectPx(canvas, r.deflate(4), lilac);
      }
      if (i == lit) {
        final b = r.deflate(3);
        canvas.drawRect(b, lilac);
        strokeRectPx(canvas, b, white);
        // Bevel so the block reads as a solid piece.
        canvas.drawRect(Rect.fromLTWH(b.left + 3, b.top + 3, b.width - 6, 3), white);
      }
    }
    // MATCH button: colour and border change with feedback; text says it too.
    const btn = _NBackBlocksViewState.button;
    final fill = switch (feedback) {
      _Feedback.hit => P.green,
      _Feedback.falseAlarm => P.red,
      _ => scoring ? P.lilac : P.ink,
    };
    canvas.drawRect(btn, pixelPaint(pc(fill)));
    strokeRectPx(canvas, btn, scoring ? white : edge);
    strokeRectPx(canvas, btn.deflate(1), scoring ? white : edge);
  }

  @override
  bool shouldRepaint(_NBackPainter old) => true;
}
