import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

/// Fresh randomness for a casino table. Overridden in tests.
final casinoSeedProvider = Provider<int Function()>(
  (ref) =>
      () => DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF,
);

final bankrollServiceProvider = Provider<BankrollService>(BankrollService.new);

/// The only way casino games touch chips.
class BankrollService {
  BankrollService(this._ref);

  final Ref _ref;

  BankrollState get state => _ref.read(progressProvider).bankroll;
  int get chips => state.chips;
  DateTime get _now => _ref.read(clockProvider)();

  SeededRng newRng() => SeededRng(_ref.read(casinoSeedProvider)());

  bool canBet(int bet) => BankrollRules.canBet(state, bet);

  CasinoVisit? _visit;

  /// Called when a table of [gameId] opens. Further tables of the same game
  /// belong to the same visit.
  void enterGame(String gameId) {
    if (_visit?.gameId != gameId) _visit = CasinoVisit(gameId);
  }

  void addVisitTime(Duration d) => _visit?.time += d;

  /// Ends the visit and returns it, or null when nothing was played.
  CasinoVisit? endVisit() {
    final v = _visit;
    _visit = null;
    return v == null || v.rounds == 0 ? null : v;
  }

  /// Takes [bet] and adds [payout] in one saved step.
  bool settle({required int bet, required int payout}) {
    if (!canBet(bet)) return false;
    final ok = _ref
        .read(progressProvider.notifier)
        .update((p) => BankrollRules.settle(p.bankroll, bet: bet, payout: payout, now: _now));
    if (ok) _visit?.add(bet: bet, payout: payout);
    return ok;
  }

  /// Time until an empty balance is refilled, or null while there are chips.
  Duration? get refillWait => BankrollRules.refillWait(state, _now);

  /// Refills the balance if its seven days are over.
  bool checkRefill() {
    if (refillWait != Duration.zero) return false;
    return _ref.read(progressProvider.notifier).update((p) => BankrollRules.refill(p.bankroll, _now));
  }

  void useChipSkin(String id) => _ref.read(progressProvider.notifier).update((p) => p.bankroll.chipSkin = id);
}

/// Everything played between opening a casino game and leaving it.
class CasinoVisit {
  CasinoVisit(this.gameId);

  final String gameId;
  int rounds = 0;
  int bet = 0;
  int won = 0;
  Duration time = Duration.zero;

  int get net => won - bet;

  void add({required int bet, required int payout}) {
    rounds++;
    this.bet += bet;
    won += payout;
  }
}

/// Counts casino play time in this app session for the gentle reminder.
class CasinoSessionClock {
  static const interval = Duration(minutes: 15);

  Duration _played = Duration.zero;
  Duration get played => _played;

  /// Adds play time. Returns the minutes to mention each time another
  /// [interval] has passed, otherwise null.
  int? add(Duration d) {
    final before = _played.inMicroseconds ~/ interval.inMicroseconds;
    _played += d;
    final after = _played.inMicroseconds ~/ interval.inMicroseconds;
    return after > before ? after * interval.inMinutes : null;
  }
}

final casinoSessionProvider = Provider<CasinoSessionClock>((ref) => CasinoSessionClock());
