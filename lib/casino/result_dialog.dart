import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/casino_widgets.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';

/// What the player chose in the result pop-up. Closing it is `null`.
enum ResultChoice { again, changeBet, finish }

/// `+30`, `0`, `-10`.
String signed(int n) => n > 0 ? '+$n' : '$n';

Color netColor(int net) => pc(net > 0 ? P.green : (net < 0 ? P.red : P.sand));

/// The pop-up every casino game shows after a round.
class CasinoResultDialog extends StatelessWidget {
  const CasinoResultDialog({
    required this.outcome,
    required this.balance,
    required this.chipSkin,
    required this.summary,
    required this.onOdds,
    required this.reduceMotion,
    super.key,
    this.bonusTotal,
    this.tableDone = false,
    this.canRepeat = true,
  });

  final RoundOutcome outcome;

  /// Chips after the round.
  final int balance;
  final String chipSkin;

  /// The game's own picture of what happened.
  final Widget summary;
  final VoidCallback onOdds;
  final bool reduceMotion;

  /// Total paid by free spins, when the round had any.
  final int? bonusTotal;

  /// The table goal is settled, so the only way on is the table result.
  final bool tableDone;

  /// False when the same bet is no longer affordable.
  final bool canRepeat;

  String get headline => switch (outcome.net) {
    > 0 => 'WIN',
    0 => 'PUSH',
    _ => 'LOSS',
  };

  String? get _note {
    if (outcome.net == 0) return 'Bet returned';
    if (outcome.net < 0 && outcome.payout > 0) return 'Returned ${outcome.payout} of ${outcome.bet}';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final note = _note;
    void close([ResultChoice? c]) => Navigator.of(context).pop(c);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Material(
            type: MaterialType.transparency,
            child: PixelPanel(
              shadow: true,
              border: netColor(outcome.net),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 44),
                        Expanded(
                          child: PixelText(
                            headline,
                            size: 20,
                            color: netColor(outcome.net),
                            align: TextAlign.center,
                            shadow: true,
                          ),
                        ),
                        SizedBox(
                          width: 44,
                          height: 44,
                          child: Semantics(
                            button: true,
                            label: 'Close',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => close(tableDone ? ResultChoice.finish : null),
                              child: const Center(child: PixelText('X', size: 10)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (note != null) ...[
                      PixelText(note, color: pc(P.sand), align: TextAlign.center),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 4),
                    Center(child: summary),
                    const SizedBox(height: 12),
                    if (bonusTotal != null) _row('BONUS TOTAL', '$bonusTotal', pc(P.yellow)),
                    for (final l in outcome.lines) _betLine(l),
                    if (outcome.lines.length > 1) ...[
                      const SizedBox(height: 4),
                      Container(height: 2, color: pc(P.slate)),
                      const SizedBox(height: 4),
                    ],
                    _row(outcome.lines.length > 1 ? 'TOTAL BET' : 'BET', '${outcome.bet}'),
                    _row('PAYOUT', '${outcome.payout}'),
                    _row('NET', signed(outcome.net), netColor(outcome.net)),
                    _balance(),
                    if (balance == 0) ...[
                      const SizedBox(height: 6),
                      PixelText(
                        'You have no chips left. Refill in ${BankrollRules.refillAfter.inDays} days',
                        color: pc(P.sand),
                        align: TextAlign.center,
                        height: 1.6,
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (tableDone)
                      PixelButton(
                        label: 'TABLE RESULT',
                        color: pc(P.pink),
                        expand: true,
                        onPressed: () => close(ResultChoice.finish),
                      )
                    else ...[
                      PixelButton(
                        label: 'PLAY AGAIN',
                        color: pc(P.pink),
                        expand: true,
                        onPressed: canRepeat ? () => close(ResultChoice.again) : null,
                      ),
                      const SizedBox(height: 8),
                      PixelButton(label: 'CHANGE BET', expand: true, onPressed: () => close(ResultChoice.changeBet)),
                    ],
                    const SizedBox(height: 8),
                    PixelButton(label: 'ODDS & PAYOUTS', color: pc(P.slate), expand: true, onPressed: onOdds),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, [Color? color]) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: PixelText(label, color: pc(P.grey))),
        PixelText(value, color: color),
      ],
    ),
  );

  Widget _betLine(BetLine l) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: PixelText(l.label, size: 7)),
        const SizedBox(width: 6),
        PixelText('${l.bet} > ${l.payout}', size: 7, color: pc(P.grey)),
        const SizedBox(width: 6),
        PixelText(signed(l.net), size: 7, color: netColor(l.net)),
      ],
    ),
  );

  Widget _balance() => TweenAnimationBuilder<double>(
    tween: Tween(begin: (balance - outcome.net).toDouble(), end: balance.toDouble()),
    duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 700),
    builder: (context, v, _) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: PixelText('BALANCE', color: pc(P.grey))),
          SpriteView(chipSprite(chipSkin), cell: 1),
          const SizedBox(width: 6),
          PixelText('${v.round()}', color: pc(P.sand)),
        ],
      ),
    ),
  );
}

/// Shows [dialog]. It slides in from below, or appears at once with reduce
/// motion on.
Future<ResultChoice?> showCasinoResult(BuildContext context, CasinoResultDialog dialog) =>
    showGeneralDialog<ResultChoice>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close result',
      barrierColor: pc(P.navy).withValues(alpha: 0.6),
      transitionDuration: dialog.reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
      pageBuilder: (context, _, _) => SafeArea(child: dialog),
      transitionBuilder: (context, animation, _, child) => dialog.reduceMotion
          ? child
          : SlideTransition(
              position: Tween(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
              child: child,
            ),
    );

/// What a visit to one casino game added up to. Shown on the way out.
Future<void> showSessionSummary(BuildContext context, CasinoVisit visit) {
  Widget row(String k, String v, [Color? color]) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: PixelText(k, color: pc(P.grey))),
        PixelText(v, color: color),
      ],
    ),
  );
  return showPixelDialog<void>(
    context,
    title: 'SESSION SUMMARY',
    body: Column(
      children: [
        row('ROUNDS', '${visit.rounds}'),
        row('TOTAL BET', '${visit.bet}'),
        row('TOTAL WON', '${visit.won}'),
        row('NET', signed(visit.net), netColor(visit.net)),
        row('TIME', formatDuration(visit.time)),
      ],
    ),
    actions: [PixelButton(label: 'OK', onPressed: () => Navigator.of(context).pop())],
  );
}

/// Shows the summary of [bank]'s current visit, if any round was played.
Future<void> leaveCasinoGame(BuildContext context, BankrollService bank) async {
  final visit = bank.endVisit();
  if (visit != null) await showSessionSummary(context, visit);
}
