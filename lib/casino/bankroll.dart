/// Saved play chips. They have no value, cannot be bought and never convert
/// into anything else in the app.
class BankrollState {
  BankrollState({
    this.chips = BankrollRules.start,
    this.bankruptAtMs = 0,
    this.rounds = 0,
    this.net = 0,
    this.chipSkin = 'chip_classic',
  });

  factory BankrollState.fromJson(Map<String, dynamic> j) => BankrollState(
    chips: (j['chips'] as num?)?.toInt() ?? BankrollRules.start,
    bankruptAtMs: (j['bankruptAt'] as num?)?.toInt() ?? 0,
    rounds: (j['rounds'] as num?)?.toInt() ?? 0,
    net: (j['net'] as num?)?.toInt() ?? 0,
    chipSkin: j['chipSkin'] as String? ?? 'chip_classic',
  );

  int chips;

  /// When the balance reached exactly 0, or 0 while there are chips.
  int bankruptAtMs;
  int rounds;

  /// Total won minus total bet. The refill is not counted.
  int net;
  String chipSkin;

  bool get empty => chips == 0;

  Map<String, dynamic> toJson() => {
    'chips': chips,
    'bankruptAt': bankruptAtMs,
    'rounds': rounds,
    'net': net,
    'chipSkin': chipSkin,
  };
}

/// Pure bankroll rules. Only bets and payouts change the balance, with one
/// exception: [refillAfter] after reaching exactly 0 it becomes [start].
abstract final class BankrollRules {
  static const start = 1000;
  static const refillAfter = Duration(days: 7);
  static const bets = [10, 25, 50];
  static const minBet = 10;

  /// The bet low-stakes games take from players with fewer than [minBet]
  /// chips, so that every balance above 0 can still be played.
  static const lowBet = 1;

  static bool canBet(BankrollState b, int bet) => bet >= lowBet && b.chips >= bet;

  /// The bets on offer with [chips] at a game that is [lowStakes] or not.
  static List<int> betsFor(int chips, {required bool lowStakes}) => lowStakes && chips < minBet ? const [lowBet] : bets;

  /// Applies one finished round. Returns false, changing nothing, when the
  /// bet is not affordable.
  static bool settle(BankrollState b, {required int bet, required int payout, required DateTime now}) {
    if (!canBet(b, bet) || payout < 0) return false;
    b
      ..chips += payout - bet
      ..net += payout - bet
      ..rounds += 1;
    if (b.empty) b.bankruptAtMs = now.millisecondsSinceEpoch;
    return true;
  }

  /// Time left until the refill, or null while there are chips. A clock set
  /// back before the balance hit 0 shows the full wait.
  static Duration? refillWait(BankrollState b, DateTime now) {
    if (!b.empty) return null;
    final left = b.bankruptAtMs + refillAfter.inMilliseconds - now.millisecondsSinceEpoch;
    return Duration(milliseconds: left.clamp(0, refillAfter.inMilliseconds));
  }

  /// Refills an empty balance once the wait is over. Returns true if it did.
  static bool refill(BankrollState b, DateTime now) {
    if (refillWait(b, now) != Duration.zero) return false;
    b
      ..chips = start
      ..bankruptAtMs = 0;
    return true;
  }
}

/// `6d 14h`, `14h 20m`, `20m 05s`.
String formatRefillWait(Duration d) {
  if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h';
  if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
  return '${d.inMinutes}m ${(d.inSeconds % 60).toString().padLeft(2, '0')}s';
}
