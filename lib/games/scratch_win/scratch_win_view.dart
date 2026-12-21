import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_table.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/casino/result_summary.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_game.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_logic.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_painter.dart';

class ScratchWinView extends StatefulWidget {
  const ScratchWinView({required this.game, required this.config, required this.onFinish, super.key});

  final ScratchWinGame game;
  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<ScratchWinView> createState() => _ScratchWinViewState();
}

class _ScratchWinViewState extends CasinoTableState<ScratchWinView> {
  @override
  ScratchWinGame get game => widget.game;
  @override
  LevelConfig get config => widget.config;
  @override
  FinishCallback get onFinish => widget.onFinish;
  @override
  String get actionLabel => 'BUY CARD';

  ScratchTheme _theme = ScratchTheme.garden;
  ScratchCard? _card;
  ScratchFoil _foil = ScratchFoil();
  Offset? _last;
  bool _auto = false;
  double _autoT = 0;
  double _settle = 0;

  static const Offset _origin = Offset(28, 62);

  @override
  void onAction() {
    if (mission.finished(stats)) return;
    late ScratchCard drawn;
    final r = playRound((bet) {
      drawn = ScratchModel.draw(rng, _theme, bet);
      return drawn.outcome;
    });
    if (r == null) return;
    _card = drawn;
    _foil = ScratchFoil();
    _last = null;
    _auto = false;
    _autoT = 0;
    _settle = 0;
    scope.sfx(Sfx.whoosh);
  }

  @override
  void tick(double dt) {
    super.tick(dt);
    if (!rolling) {
      if (!scope.reduceMotion && (_card?.outcome.won ?? false)) setState(() {});
      return;
    }
    if (_foil.nextClosed < 0) {
      _settle += dt;
      if (_settle >= (scope.reduceMotion ? 0.1 : 0.25)) revealRound();
      return;
    }
    if (!_auto) return;
    _autoT += dt;
    final gap = scope.reduceMotion ? 0.03 : 0.1;
    if (_autoT < gap) return;
    _autoT -= gap;
    _foil.openCell(_foil.nextClosed);
    scope.sfx(Sfx.tick);
    setState(() {});
  }

  void _down(Offset p) {
    _last = p;
    _scratch(p);
  }

  void _move(Offset p) {
    final from = _last ?? p;
    final steps = ((p - from).distance / 4).ceil().clamp(1, 60);
    for (var i = 1; i <= steps; i++) {
      _scratch(Offset.lerp(from, p, i / steps)!);
    }
    _last = p;
  }

  void _scratch(Offset p) {
    if (!rolling || _auto) return;
    final opened = _foil.scratch(p.dx - _origin.dx, p.dy - _origin.dy);
    if (opened > 0) {
      scope
        ..sfx(Sfx.tick)
        ..haptic(Haptic.light);
      if (_foil.openCells >= ScratchFoil.enough) _auto = true;
    }
    setState(() {});
  }

  void _pick(ScratchTheme t) {
    if (rolling || t == _theme || mission.finished(stats)) return;
    scope.sfx(Sfx.tick);
    setState(() {
      _theme = t;
      _card = null;
      _foil = ScratchFoil();
    });
  }

  String get _message {
    final c = _card;
    if (c == null) return '3 ALIKE WIN';
    if (c.prize < 0) return 'NO PRIZE';
    return 'x${c.theme.prizes[c.prize].pays} PAYS ${c.outcome.payout}';
  }

  @override
  Widget buildSummary(BuildContext context, RoundOutcome round) {
    final c = _card!;
    final art = ScratchPainter.art(c.theme);
    return ResultSummary(
      picture: ResultSprites(
        columns: 3,
        cell: 2,
        sprites: [for (final i in c.cells) art[i]],
        highlight: {
          if (c.prize >= 0)
            for (final (i, cell) in c.cells.indexed)
              if (cell == c.prize) i,
        },
      ),
      lines: [
        if (c.prize >= 0)
          '3 ${c.theme.prizes[c.prize].name} pays x${c.theme.prizes[c.prize].pays}'
        else
          'No three alike',
      ],
    );
  }

  @override
  Widget buildTable(BuildContext context) => Stack(
    children: [
      Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => _down(e.localPosition),
        onPointerMove: (e) => _move(e.localPosition),
        child: CustomPaint(
          size: const Size(180, CasinoTableState.tableHeight),
          painter: ScratchPainter(
            theme: _theme,
            card: _card,
            foil: _foil,
            origin: _origin,
            showWin: !rolling,
            bright: scope.reduceMotion || (loopTime * 2).floor().isEven,
          ),
        ),
      ),
      for (final t in ScratchTheme.values)
        Positioned(left: 4 + t.index * 58, top: 2, width: 56, height: 24, child: _tab(t)),
      for (final (i, p) in _theme.prizes.indexed)
        Positioned(left: 13 + (i % 4) * 44, top: 30 + (i ~/ 4) * 13, child: PixelText('x${p.pays}')),
      Positioned(
        left: 4,
        right: 4,
        top: 198,
        height: 32,
        child: rolling
            ? TableButton(
                label: 'REVEAL',
                color: pc(P.blue),
                onTap: _auto || _foil.nextClosed < 0
                    ? null
                    : () {
                        scope.sfx(Sfx.whoosh);
                        setState(() => _auto = true);
                      },
              )
            : Center(
                child: PixelText(_message, color: pc((_card?.outcome.won ?? false) ? P.yellow : P.grey), maxLines: 1),
              ),
      ),
    ],
  );

  Widget _tab(ScratchTheme t) {
    final on = t == _theme;
    return Semantics(
      button: true,
      selected: on,
      label: '${t.label} cards',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _pick(t),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? pc(ScratchPainter.themeColor(t)) : pc(P.ink),
            border: Border.all(color: on ? pc(P.white) : pc(P.slate)),
          ),
          child: PixelText(t.label, color: on ? pc(P.navy) : pc(P.grey), maxLines: 1),
        ),
      ),
    );
  }
}
