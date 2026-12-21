import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

/// Base state for every casino game: header, bet picker, action button,
/// settling, mission tracking and the out-of-chips panel.
///
/// A round goes: [playRound] draws the result and saves it at once, the game
/// animates it, then calls [revealRound].
abstract class CasinoTableState<T extends StatefulWidget> extends GameLoopState<T> {
  CasinoGame get game;
  LevelConfig get config;
  FinishCallback get onFinish;

  /// The game's play area: 180 x [tableHeight], below the header.
  Widget buildTable(BuildContext context);

  /// Label of the main button, e.g. `SPIN`.
  String get actionLabel;

  /// Starts a round. Usually calls [playRound].
  void onAction();

  /// False while the player still has to choose something.
  bool get canAct => true;

  static const headerHeight = 44.0;
  static const footerHeight = 44.0;
  static const double tableHeight = 320 - headerHeight - footerHeight;

  late final SeededRng rng = scope.bankroll!.newRng();
  late final TableMission mission = game.tables[config.levelIndex.clamp(0, game.tables.length - 1)];
  final TableStats stats = TableStats();

  int bet = BankrollRules.minBet;
  List<int> _bets = BankrollRules.bets;

  /// True from [playRound] until [revealRound].
  bool get rolling => _pending != null;

  RoundOutcome? _pending;
  double _endIn = -1;
  bool _done = false;

  /// Chips as the player knows them: a hidden payout is not shown yet.
  int get shownChips => (scope.bankroll?.chips ?? 0) - (_pending?.payout ?? 0);

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  /// Draws a round with the current [bet] (or [stake]) and settles it.
  /// Returns null when the player cannot afford it.
  RoundOutcome? playRound(RoundOutcome Function(int bet) draw, {int? stake}) {
    final amount = stake ?? bet;
    final bank = scope.bankroll!;
    if (rolling || _endIn > 0 || _done || !bank.canBet(amount)) return null;
    final outcome = draw(amount);
    if (!bank.settle(bet: outcome.bet, payout: outcome.payout)) return null;
    setState(() => _pending = outcome);
    return outcome;
  }

  /// Ends the animation: shows the payout and checks the table goal.
  void revealRound() {
    final r = _pending;
    if (r == null) return;
    stats.add(r);
    scope
      ..sfx(r.won ? Sfx.select : Sfx.tap)
      ..haptic(r.won ? Haptic.medium : Haptic.light);
    scope.progress.value = mission.progress(stats);
    setState(() => _pending = null);
    if (mission.finished(stats)) _endIn = 1.2;
  }

  @override
  @mustCallSuper
  void tick(double dt) {
    if (_endIn > 0) {
      _endIn -= dt;
      if (_endIn <= 0) _finish();
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    stopLoop();
    final stars = mission.stars(stats);
    onFinish(
      LevelResult(
        completed: stars > 0,
        stars: stars,
        score: 0,
        time: scope.elapsed,
        stats: {'rounds': stats.rounds, 'net': stats.net, ...extraStats},
      ),
    );
  }

  /// Extra lifetime stats to report with the result.
  Map<String, num> get extraStats => const {};

  @override
  Widget build(BuildContext context) {
    final bank = scope.bankroll!;
    final waiting = rolling || _endIn > 0 || _done;
    if (!waiting) {
      _bets = BankrollRules.betsFor(bank.chips, lowStakes: game.lowStakes);
      if (!_bets.contains(bet)) bet = _bets.first;
      while (bet > _bets.first && !bank.canBet(bet)) {
        bet = _bets[_bets.indexOf(bet) - 1];
      }
    }
    final broke = !waiting && !bank.canBet(_bets.first);
    return Column(
      children: [
        SizedBox(
          height: headerHeight,
          child: TableHeader(chips: shownChips, chipSkin: bank.state.chipSkin, mission: mission, stats: stats),
        ),
        SizedBox(
          height: tableHeight,
          width: 180,
          child: broke ? NoBetPanel(bank: bank, onRefill: () => setState(() {})) : buildTable(context),
        ),
        SizedBox(
          height: footerHeight,
          child: Row(
            children: [
              const SizedBox(width: 4),
              for (final b in _bets)
                BetChip(
                  value: b,
                  skin: bank.state.chipSkin,
                  selected: b == bet,
                  onTap: waiting || !bank.canBet(b)
                      ? null
                      : () {
                          scope.sfx(Sfx.tick);
                          setState(() => bet = b);
                        },
                ),
              TableButton(
                label: 'i',
                width: 22,
                color: pc(P.slate),
                onTap: waiting ? null : () => showOddsDialog(context, game),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TableButton(
                  label: actionLabel,
                  color: pc(P.pink),
                  onTap: waiting || broke || !canAct ? null : onAction,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ],
    );
  }
}
