import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/casino_table.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/casino/result_summary.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/plinko_drop/plinko_drop_flame.dart';
import 'package:pocket_pixels/games/plinko_drop/plinko_drop_logic.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';

class PlinkoDropView extends StatefulWidget {
  const PlinkoDropView({required this.game, required this.config, required this.onFinish, super.key});

  final CasinoGame game;
  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<PlinkoDropView> createState() => PlinkoDropViewState();
}

@visibleForTesting
class PlinkoDropViewState extends CasinoTableState<PlinkoDropView> {
  PlinkoRisk risk = PlinkoRisk.low;
  PlinkoFlame? board;
  ValueListenable<bool>? _paused;
  RoundOutcome? _last;

  @override
  CasinoGame get game => widget.game;
  @override
  LevelConfig get config => widget.config;
  @override
  FinishCallback get onFinish => widget.onFinish;
  @override
  String get actionLabel => 'DROP';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = GameScope.of(context);
    if (!identical(scope.paused, _paused)) {
      _paused?.removeListener(_onPaused);
      _paused = scope.paused..addListener(_onPaused);
    }
    board ??= PlinkoFlame(
      chip: chipSprite(scope.bankroll!.state.chipSkin),
      reduceMotion: scope.reduceMotion,
      onPeg: (row) => scope.sfx(row.isEven ? Sfx.tick : Sfx.tap),
      onLanded: revealRound,
    );
  }

  void _onPaused() => _paused!.value ? board?.pauseEngine() : board?.resumeEngine();

  @override
  void onAction() {
    PlinkoDrop? drop;
    final round = playRound((bet) => (drop = PlinkoDrop.draw(rng)).outcome(risk, bet));
    if (round == null) return;
    _last = round;
    scope.sfx(Sfx.whoosh);
    // Bounce heights get their own generator, drawn after the result.
    board!.drop(drop!, SeededRng(rng.nextInt(1 << 30)));
  }

  void _setRisk(PlinkoRisk r) {
    if (rolling) return;
    scope.sfx(Sfx.tick);
    setState(() => risk = r);
    board!.risk = r;
  }

  @override
  Widget buildSummary(BuildContext context, RoundOutcome round) {
    final slot = board!.landed;
    return ResultSummary(
      picture: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var s = 0; s < Board.slots; s++)
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: pc(s == slot ? P.forest : P.navy),
                border: Border.all(color: pc(s == slot ? P.white : P.slate), width: 2),
              ),
              child: PixelText(risk.multiplier(s), size: 6),
            ),
        ],
      ),
      lines: ['Slot ${slot + 1} of ${Board.slots}, ${risk.label} risk', 'Pays x${risk.multiplier(slot)}'],
    );
  }

  @override
  void dispose() {
    _paused?.removeListener(_onPaused);
    super.dispose();
  }

  @override
  Widget buildTable(BuildContext context) {
    final last = rolling ? null : _last;
    return Column(
      children: [
        SizedBox(
          width: Board.width,
          height: Board.height,
          child: Stack(
            children: [
              Positioned.fill(child: GameWidget(game: board!)),
              if (last != null) ...[
                Positioned(left: 4, top: 4, child: PixelText('Paid', color: pc(P.grey))),
                Positioned(
                  left: 4,
                  top: 17,
                  child: PixelText('${last.payout}', color: pc(last.won ? P.yellow : P.white)),
                ),
              ],
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (final r in PlinkoRisk.values)
              _RiskButton(risk: r, selected: r == risk, onTap: rolling ? null : () => _setRisk(r)),
          ],
        ),
      ],
    );
  }
}

class _RiskButton extends StatelessWidget {
  const _RiskButton({required this.risk, required this.selected, required this.onTap});

  final PlinkoRisk risk;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${risk.label} risk',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 56,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pc(selected ? P.forest : P.ink),
          border: Border.all(color: pc(selected ? P.white : P.slate)),
        ),
        child: PixelText(risk.label, color: pc(selected ? P.white : P.grey), height: 1),
      ),
    ),
  );
}
