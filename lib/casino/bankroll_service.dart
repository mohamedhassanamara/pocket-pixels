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

  /// Takes [bet] and adds [payout] in one saved step.
  bool settle({required int bet, required int payout}) {
    if (!canBet(bet)) return false;
    return _ref
        .read(progressProvider.notifier)
        .update((p) => BankrollRules.settle(p.bankroll, bet: bet, payout: payout, now: _now));
  }

  bool get canDailyRefill => BankrollRules.canDailyRefill(state, _now);
  Duration? get luckyWait => BankrollRules.luckyWait(state, _now);

  bool dailyRefill() =>
      canDailyRefill && _ref.read(progressProvider.notifier).update((p) => BankrollRules.dailyRefill(p.bankroll, _now));

  bool luckyRefill() =>
      luckyWait == Duration.zero &&
      _ref.read(progressProvider.notifier).update((p) => BankrollRules.luckyRefill(p.bankroll, _now));

  void useChipSkin(String id) => _ref.read(progressProvider.notifier).update((p) => p.bankroll.chipSkin = id);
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
