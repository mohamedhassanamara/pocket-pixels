import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/casino_table.dart';
import 'package:pocket_pixels/casino/result_summary.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/lucky_wheel/lucky_wheel_logic.dart';
import 'package:pocket_pixels/games/lucky_wheel/lucky_wheel_painter.dart';

class LuckyWheelView extends StatefulWidget {
  const LuckyWheelView({required this.game, required this.config, required this.onFinish, super.key});

  final CasinoGame game;
  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<LuckyWheelView> createState() => LuckyWheelViewState();
}

@visibleForTesting
class LuckyWheelViewState extends CasinoTableState<LuckyWheelView> {
  final WheelFace face = WheelFace();
  WheelSpin? _spin;
  double _spinTime = 0;
  double _tickGap = 0;
  double _leanTime = 0;
  String _message = '';

  @override
  CasinoGame get game => widget.game;
  @override
  LevelConfig get config => widget.config;
  @override
  FinishCallback get onFinish => widget.onFinish;
  @override
  String get actionLabel => 'SPIN';

  void _pick(WheelBet b) {
    if (rolling) return;
    scope.sfx(Sfx.tick);
    face
      ..pick = b
      ..changed();
    setState(() {});
  }

  @override
  void onAction() {
    WheelStop? stop;
    final round = playRound((bet) => (stop = WheelStop.draw(rng)).outcome(face.pick, bet));
    if (round == null) return;
    scope.sfx(Sfx.whoosh);
    _spin = WheelSpin(from: face.position, to: stop!, turns: scope.reduceMotion ? 1 : 3);
    _spinTime = 0;
    face
      ..landed = null
      ..changed();
    _message = round.payout > 0 ? 'Won ${round.payout}' : 'No win';
  }

  @override
  void tick(double dt) {
    super.tick(dt);
    if (_leanTime > 0) {
      _leanTime -= dt;
      if (_leanTime <= 0) {
        face
          ..lean = 0
          ..changed();
      } else if (_leanTime < 0.04 && face.lean == 2) {
        face
          ..lean = 1
          ..changed();
      }
    }
    final spin = _spin;
    if (spin == null) return;
    final before = spin.travelled(_spinTime);
    _spinTime += dt;
    _tickGap -= dt;
    final position = spin.positionAt(_spinTime);
    // Segment lines pass the pointer whenever the whole part of the position changes.
    if (_tickGap <= 0 && (spin.from - before).floor() != (spin.from - spin.travelled(_spinTime)).floor()) {
      _tickGap = 0.06;
      _leanTime = 0.08;
      face.lean = 2;
      scope.sfx(Sfx.tick);
    }
    face.position = position;
    if (_spinTime >= spin.duration) {
      _spin = null;
      face.landed = spin.to.segment;
      _message = '${Wheel.colorAt(spin.to.segment).label} x${Wheel.multipliers[spin.to.segment]}: $_message';
      revealRound();
    }
    face.changed();
  }

  @override
  void dispose() {
    face.dispose();
    super.dispose();
  }

  @override
  Widget buildSummary(BuildContext context, RoundOutcome round) {
    final landed = face.landed!;
    final color = Wheel.colorAt(landed);
    return ResultSummary(
      picture: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pc(color.paletteIndex),
          border: Border.all(color: pc(P.white), width: 2),
        ),
        child: PixelText('x${Wheel.multipliers[landed]}', size: 10, color: pc(P.navy)),
      ),
      lines: [
        'Landed on ${color.label} x${Wheel.multipliers[landed]}',
        'You bet on ${face.pick.color?.label ?? 'x${face.pick.multiplier}'}',
      ],
    );
  }

  Widget _tile(WheelBet b, double width) =>
      _BetTile(bet: b, width: width, selected: identical(b, face.pick), onTap: rolling ? null : () => _pick(b));

  @override
  Widget buildTable(BuildContext context) {
    final pick = face.pick;
    final landed = face.landed;
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: WheelPainter(face))),
        ),
        if (landed != null)
          Positioned(
            left: 60,
            top: 89,
            width: 60,
            child: PixelText('x${Wheel.multipliers[landed]}', align: TextAlign.center),
          ),
        Positioned(left: 2, top: 161, child: Row(children: [for (final b in WheelBet.colors) _tile(b, 35.2)])),
        Positioned(left: 2, top: 186, child: Row(children: [for (final b in WheelBet.multipliers) _tile(b, 44)])),
        Positioned(
          left: 0,
          top: 214,
          width: 180,
          child: PixelText(
            rolling
                ? ''
                : landed != null
                ? _message
                : 'Pays ${pick.paysText}, ${pick.winningSegments} of ${Wheel.segments}',
            align: TextAlign.center,
            maxLines: 1,
            color: pc(P.sand),
          ),
        ),
      ],
    );
  }
}

class _BetTile extends StatelessWidget {
  const _BetTile({required this.bet, required this.width, required this.selected, required this.onTap});

  final WheelBet bet;
  final double width;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Bet on ${bet.color?.label ?? 'times ${bet.multiplier}'}, pays ${bet.paysText}',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: width,
        height: 25,
        child: CustomPaint(
          painter: _TilePainter(bet, selected),
          child: bet.color == null ? Center(child: PixelText(bet.paysText, height: 1)) : null,
        ),
      ),
    ),
  );
}

class _TilePainter extends CustomPainter {
  const _TilePainter(this.bet, this.selected);

  final WheelBet bet;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(1, 1, size.width.floorToDouble() - 2, 23);
    final color = bet.color;
    canvas.drawRect(r, pixelPaint(pc(color?.paletteIndex ?? P.slate)));
    strokeRectPx(canvas, r, pixelPaint(pc(selected ? P.white : P.navy)));
    if (selected) {
      strokeRectPx(canvas, r.deflate(1), pixelPaint(pc(P.white)));
      strokeRectPx(canvas, r.deflate(2), pixelPaint(pc(P.navy)));
    }
    if (color != null) drawSymbol(canvas, color.symbol, (size.width / 2 - 4).floorToDouble(), 9, color: pc(P.navy));
  }

  @override
  bool shouldRepaint(_TilePainter old) => old.selected != selected || old.bet != bet;
}
