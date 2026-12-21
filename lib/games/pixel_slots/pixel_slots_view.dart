import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_table.dart';
import 'package:pocket_pixels/casino/result_summary.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/pixel_slots/pixel_slots_game.dart';
import 'package:pocket_pixels/games/pixel_slots/pixel_slots_logic.dart';
import 'package:pocket_pixels/games/pixel_slots/pixel_slots_sprites.dart';

class PixelSlotsView extends StatefulWidget {
  const PixelSlotsView({required this.game, required this.config, required this.onFinish, super.key});

  final PixelSlotsGame game;
  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<PixelSlotsView> createState() => _PixelSlotsViewState();
}

class _PixelSlotsViewState extends CasinoTableState<PixelSlotsView> {
  @override
  PixelSlotsGame get game => widget.game;
  @override
  LevelConfig get config => widget.config;
  @override
  FinishCallback get onFinish => widget.onFinish;
  @override
  String get actionLabel => 'SPIN';

  /// Resting stops: a plain line that pays nothing.
  List<int> _stops = [1, 2, 11];
  final List<double> _travel = [0, 0, 0];
  SlotSpin? _spin;
  bool _fresh = true;
  double _t = 0;
  int _stopped = 3;

  static const leverTime = 0.35;

  double _stopTime(int reel) => scope.reduceMotion ? 0.2 + reel * 0.15 : 0.8 + reel * 0.4;

  @override
  void onAction() {
    if (mission.finished(stats)) return;
    late SlotSpin drawn;
    final r = playRound((bet) {
      drawn = SlotModel.spin(rng, bet);
      return drawn.outcome;
    });
    if (r == null) return;
    // Whole turns are added until the reel has far enough to roll; it always
    // rolls from where it rests to exactly the drawn stop.
    for (var i = 0; i < 3; i++) {
      var d = (_stops[i] - drawn.stops[i]) % SlotModel.stops;
      while (d < 12 + 8 * i) {
        d += SlotModel.stops;
      }
      _travel[i] = d.toDouble();
    }
    _spin = drawn;
    _fresh = false;
    _t = 0;
    _stopped = 0;
    scope
      ..sfx(Sfx.whoosh)
      ..haptic(Haptic.select);
  }

  @override
  void tick(double dt) {
    super.tick(dt);
    if (!rolling) {
      // Only the win marker moves between spins.
      if (!scope.reduceMotion && (_spin?.outcome.won ?? false)) setState(() {});
      return;
    }
    _t += dt;
    while (_stopped < 3 && _t >= _stopTime(_stopped)) {
      _stopped++;
      scope
        ..sfx(Sfx.tick)
        ..haptic(Haptic.light);
    }
    if (_stopped == 3 && _t >= _stopTime(2) + 0.15) {
      _stops = _spin!.stops;
      revealRound();
    }
    setState(() {});
  }

  /// The strip position on the line, falling towards the drawn stop.
  double position(int reel) {
    final spin = _spin;
    if (spin == null || !rolling) return _stops[reel].toDouble();
    final end = _stopTime(reel);
    if (_t >= end) return spin.stops[reel].toDouble();
    if (scope.reduceMotion) return _stops[reel].toDouble();
    return spin.stops[reel] + _travel[reel] * (1 - _t / end);
  }

  /// 0 = up, 1 = fully pulled.
  double get lever {
    if (!rolling || _t >= leverTime || scope.reduceMotion) return 0;
    final f = _t / leverTime;
    return f < 0.5 ? f * 2 : 2 - f * 2;
  }

  /// Reels whose line symbol belongs to the win just shown.
  Set<int> get winners {
    if (rolling || _spin == null) return const {};
    final line = SlotModel.line(_stops);
    return switch (SlotModel.winOf(line)) {
      SlotWin.triple => const {0, 1, 2},
      SlotWin.twoCherries => {
        for (var i = 0; i < 3; i++)
          if (line[i] == SlotSymbol.cherry) i,
      },
      SlotWin.none => const {},
    };
  }

  String get _message {
    if (_fresh) return 'READY';
    if (rolling) return '';
    final r = _spin!.outcome;
    return r.won ? 'PAYS ${r.payout}' : 'NO WIN';
  }

  @override
  Widget buildSummary(BuildContext context, RoundOutcome round) {
    final line = SlotModel.line(_spin!.stops);
    return ResultSummary(
      picture: ResultSprites(sprites: [for (final s in line) SlotSprites.symbols[s.index]], highlight: winners),
      lines: [
        switch (SlotModel.winOf(line)) {
          SlotWin.triple => '3 ${line.first.label} pays x${line.first.triple}',
          SlotWin.twoCherries => '2 CHERRIES pay x${SlotModel.twoCherryPay}',
          SlotWin.none => 'No winning line',
        },
      ],
    );
  }

  @override
  Widget buildTable(BuildContext context) => Stack(
    children: [
      CustomPaint(size: const Size(180, CasinoTableState.tableHeight), painter: _SlotsPainter(this)),
      Positioned(
        left: 0,
        right: 34,
        top: 10,
        child: PixelText('PIXEL SLOTS', color: pc(P.white), align: TextAlign.center),
      ),
      Positioned(
        left: 0,
        right: 34,
        top: 152,
        child: PixelText(
          _message,
          color: pc(!rolling && (_spin?.outcome.won ?? false) ? P.yellow : P.grey),
          align: TextAlign.center,
        ),
      ),
      for (final s in SlotSymbol.values)
        Positioned(left: 22 + (s.index % 3) * 58, top: 182 + (s.index ~/ 3) * 17, child: PixelText('x${s.triple}')),
      Positioned(left: 36, top: 216, child: PixelText('2 CHERRIES x${SlotModel.twoCherryPay}', color: pc(P.grey))),
      Positioned(
        left: 146,
        top: 28,
        width: 34,
        height: 120,
        child: Semantics(
          button: true,
          label: 'Pull the lever',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAction,
            onVerticalDragEnd: (_) => onAction(),
          ),
        ),
      ),
    ],
  );
}

class _SlotsPainter extends CustomPainter {
  _SlotsPainter(this.s);

  final _PixelSlotsViewState s;

  static final Paint _fill = pixelPaint();

  static const double cell = 38;
  static const double top = 30;
  static const double left = 9;
  static const double pitch = 43;

  void _rect(Canvas c, double x, double y, double w, double h, int color) =>
      c.drawRect(Rect.fromLTWH(x, y, w, h), _fill..color = pc(color));

  @override
  void paint(Canvas canvas, Size size) {
    // Cabinet.
    _rect(canvas, 0, 4, 146, 166, P.pink);
    _rect(canvas, 2, 6, 142, 162, P.slate);
    _rect(canvas, 4, 8, 138, 16, P.ink);
    _rect(canvas, 5, top - 4, 136, cell * 3 + 8, P.sand);
    _rect(canvas, 4, 149, 138, 17, P.ink);
    for (var i = 0; i < 3; i++) {
      _reel(canvas, i);
    }
    // Line markers in the frame.
    const mid = top + cell * 1.5;
    for (var k = 0; k < 4; k++) {
      _rect(canvas, 5.0 + k, mid - 4 + k, 1, 8 - 2.0 * k, P.red);
      _rect(canvas, 140.0 - k, mid - 4 + k, 1, 8 - 2.0 * k, P.red);
    }
    _lever(canvas);
    _rect(canvas, 0, 174, 180, 1, P.slate);
    for (final sym in SlotSymbol.values) {
      SpriteAtlas.instance.draw(
        canvas,
        SlotSprites.symbols[sym.index],
        7 + (sym.index % 3) * 58,
        180 + (sym.index ~/ 3) * 17,
      );
    }
    SpriteAtlas.instance
      ..draw(canvas, SlotSprites.cherry, 7, 214)
      ..draw(canvas, SlotSprites.cherry, 21, 214);
  }

  void _reel(Canvas canvas, int i) {
    final x = left + i * pitch;
    final r = Rect.fromLTWH(x, top, 42, cell * 3);
    _rect(canvas, r.left, r.top, r.width, r.height, P.ink);
    canvas
      ..save()
      ..clipRect(r);
    final pos = s.position(i);
    final base = pos.floor();
    for (var k = -1; k <= 2; k++) {
      final y = (top + cell + (base + k - pos) * cell).roundToDouble();
      SpriteAtlas.instance.draw(canvas, SlotSprites.symbols[SlotModel.at(i, base, k).index], x + 3, y + 1, scale: 3);
      _rect(canvas, x, y - 1, 42, 1, P.navy);
    }
    canvas.restore();
    if (s.winners.contains(i)) {
      final bright = s.scope.reduceMotion || (s.loopTime * 2).floor().isEven;
      final box = Rect.fromLTWH(x, top + cell - 1, 42, cell + 1);
      strokeRectPx(canvas, box, _fill..color = pc(bright ? P.yellow : P.orange));
      strokeRectPx(canvas, box.deflate(1), _fill);
    }
  }

  void _lever(Canvas canvas) {
    final y = (36 + s.lever * 72).roundToDouble();
    const pivot = 92.0;
    _rect(canvas, 146, pivot - 8, 8, 18, P.grey);
    _rect(canvas, 154, pivot - 4, 10, 10, P.slate);
    final a = y + 8 < pivot ? y + 8 : pivot;
    final b = y + 8 < pivot ? pivot : y + 8;
    _rect(canvas, 160, a, 4, b - a, P.grey);
    _rect(canvas, 156, y, 12, 14, P.red);
    _rect(canvas, 154, y + 2, 16, 10, P.red);
    _rect(canvas, 157, y + 3, 3, 3, P.white);
  }

  @override
  bool shouldRepaint(_SlotsPainter old) => true;
}
