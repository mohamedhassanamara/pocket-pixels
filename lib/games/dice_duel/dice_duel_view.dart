import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/casino_table.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/casino/result_summary.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_logic.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_sprites.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class DiceDuelView extends StatefulWidget {
  const DiceDuelView({required this.game, required this.config, required this.onFinish, super.key});

  final CasinoGame game;
  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<DiceDuelView> createState() => DiceDuelViewState();
}

@visibleForTesting
class DiceDuelViewState extends CasinoTableState<DiceDuelView> {
  /// Chips on the table, by spot.
  final Map<DiceSpot, int> bets = {};
  DiceRoll? roll;
  double _t = 0;
  int _landed = 3;

  /// Faces and spots shown while the dice tumble. Decoration only.
  SeededRng _show = SeededRng(1);
  final List<int> _faces = [1, 2, 3];
  double _swap = 0;

  @override
  CasinoGame get game => widget.game;
  @override
  LevelConfig get config => widget.config;
  @override
  FinishCallback get onFinish => widget.onFinish;
  @override
  String get actionLabel => 'ROLL';

  int get stake => bets.values.fold(0, (a, b) => a + b);
  @override
  int get nextStake => stake;
  @override
  bool get canAct => stake > 0 && stake <= shownChips;

  double _landTime(int die) => scope.reduceMotion ? 0.2 + die * 0.1 : 0.9 + die * 0.35;

  void tapSpot(DiceSpot s) {
    if (busy) return;
    if (bets.remove(s) == null) {
      if (stake + bet > shownChips) {
        scope.sfx(Sfx.bump);
        return;
      }
      bets[s] = bet;
    }
    scope.sfx(Sfx.tick);
    setState(() {});
  }

  @override
  void onAction() {
    DiceRoll? drawn;
    final r = playRound((_) => (drawn = DiceRoll.draw(rng)).settle(bets), stake: stake);
    if (r == null) return;
    roll = drawn;
    _show = SeededRng(rng.nextInt(1 << 30));
    _t = 0;
    _landed = 0;
    scope
      ..sfx(Sfx.whoosh)
      ..haptic(Haptic.select);
  }

  @override
  void tick(double dt) {
    super.tick(dt);
    if (!rolling) return;
    _t += dt;
    _swap -= dt;
    if (_swap <= 0) {
      _swap = 0.07;
      for (var i = _landed; i < 3; i++) {
        _faces[i] = _show.nextInt(7); // 0 is the die on its corner
      }
      if (!scope.reduceMotion) scope.sfx(Sfx.tick);
    }
    while (_landed < 3 && _t >= _landTime(_landed)) {
      _faces[_landed] = roll!.faces[_landed];
      _landed++;
      scope
        ..sfx(Sfx.bump)
        ..haptic(Haptic.light);
    }
    if (_landed == 3 && _t >= _landTime(2) + 0.2) revealRound();
    setState(() {});
  }

  /// Top left of die [i] in the tray.
  Offset dieAt(int i) {
    final rest = Offset(34.0 + i * 46, 26);
    if (i < _landed || scope.reduceMotion) return rest;
    final left = (_landTime(i) - _t).clamp(0.0, 2.0);
    final hop = (left * 5) % 1.0;
    return Offset((rest.dx - left * 70).roundToDouble(), (rest.dy - 60 * hop * (1 - hop) * left).roundToDouble());
  }

  @override
  Widget buildSummary(BuildContext context, RoundOutcome round) => ResultSummary(
    picture: ResultSprites(sprites: [for (final f in roll!.faces) DiceSprites.faces[f - 1]], cell: 2),
    lines: [
      'Total ${roll!.total}${roll!.isTriple
          ? ', a triple'
          : roll!.isDouble
          ? ', a double'
          : ''}',
    ],
  );

  @override
  Widget buildTable(BuildContext context) {
    Widget row(double y, double h, List<DiceSpot> spots) {
      final w = 180 ~/ spots.length;
      final left = (180 - w * spots.length) / 2;
      return Positioned(
        left: left,
        top: y,
        child: Row(children: [for (final s in spots) _spot(s, w.toDouble(), h)]),
      );
    }

    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _TrayPainter(this))),
        row(68, 26, const [DiceSpot.small, DiceSpot.anyDouble, DiceSpot.anyTriple, DiceSpot.big]),
        row(95, 25, DiceSpot.totals.sublist(0, 7)),
        row(120, 25, DiceSpot.totals.sublist(7)),
        row(146, 26, DiceSpot.singles),
        row(173, 26, DiceSpot.triples),
        Positioned(
          left: 4,
          top: 202,
          width: 116,
          height: 28,
          child: Align(
            alignment: Alignment.centerLeft,
            child: PixelText(
              stake == 0 ? 'Tap spots to bet' : 'Bets $stake',
              color: pc(stake > shownChips && !busy ? P.red : P.sand),
              maxLines: 2,
              height: 1.2,
            ),
          ),
        ),
        Positioned(
          left: 124,
          top: 201,
          width: 52,
          height: 29,
          child: TableButton(
            label: 'CLEAR',
            color: pc(P.slate),
            onTap: busy || bets.isEmpty
                ? null
                : () {
                    scope.sfx(Sfx.tick);
                    setState(bets.clear);
                  },
          ),
        ),
      ],
    );
  }

  Widget _spot(DiceSpot s, double w, double h) {
    final placed = bets[s];
    final hit = !rolling && roll != null && placed != null && s.payout(roll!, 10) > 0;
    return Semantics(
      button: true,
      selected: placed != null,
      label: '${s.label}, pays ${s.pays}${placed == null ? '' : ', $placed bet'}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => tapSpot(s),
        child: SizedBox(
          width: w,
          height: h,
          child: CustomPaint(painter: _SpotPainter(s, placed, chipSprite(scope.bankroll!.state.chipSkin), hit: hit)),
        ),
      ),
    );
  }
}

class _TrayPainter extends CustomPainter {
  _TrayPainter(this.s);

  final DiceDuelViewState s;

  @override
  void paint(Canvas canvas, Size size) {
    const tray = Rect.fromLTWH(4, 4, 172, 60);
    canvas
      ..drawRect(tray, pixelPaint(pc(P.brown)))
      ..drawRect(tray.deflate(3), pixelPaint(pc(P.forest)));
    for (var x = 12; x < 170; x += 12) {
      canvas.drawRect(Rect.fromLTWH(x.toDouble(), 12.0 + (x % 5) * 9, 2, 1), pixelPaint(pc(P.green)));
    }
    canvas
      ..save()
      ..clipRect(tray.deflate(3));
    for (var i = 0; i < 3; i++) {
      final at = s.dieAt(i);
      final f = s._faces[i];
      canvas.drawRect(Rect.fromLTWH(at.dx + 2, 45, 18, 3), pixelPaint(pc(P.navy)));
      SpriteAtlas.instance.draw(canvas, f == 0 ? DiceSprites.tumble : DiceSprites.faces[f - 1], at.dx, at.dy);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TrayPainter old) => true;
}

class _SpotPainter extends CustomPainter {
  const _SpotPainter(this.spot, this.placed, this.chip, {required this.hit});

  final DiceSpot spot;
  final int? placed;
  final Sprite chip;
  final bool hit;

  static const _glyphs = <DiceKind, Sprite>{
    DiceKind.small: [
      '.44.4...4..44..4...4..',
      '4...44.44.4..4.4...4..',
      '.4..4.4.4.4444.4...4..',
      '..4.4...4.4..4.4...4..',
      '44..4...4.4..4.444.444',
    ],
    DiceKind.big: ['444..4..44.', '4..4.4.4...', '444..4.4.44', '4..4.4.4..4', '444..4..44.'],
    DiceKind.anyDouble: ['44444.44444', '4...4.4...4', '4.4.4.4.4.4', '4...4.4...4', '44444.44444'],
    DiceKind.anyTriple: [
      '44444.44444.44444',
      '4...4.4...4.4...4',
      '4.4.4.4.4.4.4.4.4',
      '4...4.4...4.4...4',
      '44444.44444.44444',
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    final on = placed != null;
    canvas.drawRect(r, pixelPaint(pc(hit ? P.forest : (on ? P.slate : P.ink))));
    strokeRectPx(canvas, r, pixelPaint(pc(on ? P.yellow : P.slate)));
    final cx = (size.width / 2).floorToDouble();
    final w = pc(P.white);
    switch (spot.kind) {
      case DiceKind.small || DiceKind.big || DiceKind.anyDouble || DiceKind.anyTriple:
        final g = _glyphs[spot.kind]!;
        drawTinted(canvas, g, (cx - g.spriteWidth / 2).floorToDouble(), 5, w);
      case DiceKind.total:
        TinyDigits.draw(canvas, '${spot.n}', cx, 5, w);
      case DiceKind.single:
        _die(canvas, spot.n, cx - 4, 3);
      case DiceKind.triple:
        for (var i = 0; i < 3; i++) {
          _die(canvas, spot.n, cx - 13 + i * 9, 3);
        }
    }
    if (on) {
      canvas.drawRect(Rect.fromLTWH(cx - 7, size.height - 12, 14, 9), pixelPaint(pc(P.yellow)));
      TinyDigits.draw(canvas, '$placed', cx, size.height - 10, pc(P.navy));
    } else {
      TinyDigits.draw(canvas, spot.pays, cx, size.height - 10, pc(P.sand));
    }
  }

  /// A tiny 8x8 die.
  void _die(Canvas canvas, int n, double x, double y) {
    canvas.drawRect(Rect.fromLTWH(x, y, 8, 8), pixelPaint(pc(P.white)));
    const places = [
      [4],
      [0, 8],
      [0, 4, 8],
      [0, 2, 6, 8],
      [0, 2, 4, 6, 8],
      [0, 2, 3, 5, 6, 8],
    ];
    final pip = pixelPaint(pc(P.navy));
    for (final p in places[n - 1]) {
      canvas.drawRect(Rect.fromLTWH(x + 1 + (p % 3) * 2.5.floorToDouble(), y + 1 + (p ~/ 3) * 2, 1, 1), pip);
    }
  }

  @override
  bool shouldRepaint(_SpotPainter old) => true;
}
