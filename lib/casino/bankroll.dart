import 'dart:math' as math;

import 'package:pocket_pixels/core/utils/date_utils.dart';

/// Saved play chips. They have no value, cannot be bought and never convert
/// into anything else in the app.
class BankrollState {
  BankrollState({
    this.chips = BankrollRules.start,
    this.dailyRefillKey = 0,
    this.luckyReadyAtMs = 0,
    this.rounds = 0,
    this.net = 0,
    this.chipSkin = 'chip_classic',
  });

  factory BankrollState.fromJson(Map<String, dynamic> j) => BankrollState(
    chips: (j['chips'] as num?)?.toInt() ?? BankrollRules.start,
    dailyRefillKey: (j['daily'] as num?)?.toInt() ?? 0,
    luckyReadyAtMs: (j['lucky'] as num?)?.toInt() ?? 0,
    rounds: (j['rounds'] as num?)?.toInt() ?? 0,
    net: (j['net'] as num?)?.toInt() ?? 0,
    chipSkin: j['chipSkin'] as String? ?? 'chip_classic',
  );

  int chips;
  int dailyRefillKey;

  /// When the Lucky Refill opens, or 0 while no cooldown is running.
  int luckyReadyAtMs;
  int rounds;

  /// Total won minus total bet. Refills are not counted.
  int net;
  String chipSkin;

  bool get broke => chips < BankrollRules.minBet;

  Map<String, dynamic> toJson() => {
    'chips': chips,
    'daily': dailyRefillKey,
    'lucky': luckyReadyAtMs,
    'rounds': rounds,
    'net': net,
    'chipSkin': chipSkin,
  };
}

/// Pure bankroll rules.
abstract final class BankrollRules {
  static const start = 1000;
  static const luckyAmount = 500;
  static const luckyCooldown = Duration(minutes: 3);
  static const bets = [10, 25, 50];
  static const minBet = 10;

  static bool canBet(BankrollState b, int bet) => bet >= minBet && b.chips >= bet;

  /// Applies one finished round. Returns false, changing nothing, when the
  /// bet is not affordable.
  static bool settle(BankrollState b, {required int bet, required int payout, required DateTime now}) {
    if (!canBet(b, bet) || payout < 0) return false;
    b
      ..chips += payout - bet
      ..net += payout - bet
      ..rounds += 1;
    if (b.broke) b.luckyReadyAtMs = now.add(luckyCooldown).millisecondsSinceEpoch;
    return true;
  }

  static bool canDailyRefill(BankrollState b, DateTime now) => b.chips < start && b.dailyRefillKey != dateKey(now);

  /// Tops up to [start], once per local day.
  static bool dailyRefill(BankrollState b, DateTime now) {
    if (!canDailyRefill(b, now)) return false;
    b
      ..chips = start
      ..dailyRefillKey = dateKey(now)
      ..luckyReadyAtMs = 0;
    return true;
  }

  /// Time until the Lucky Refill opens, or null when it is not on offer.
  static Duration? luckyWait(BankrollState b, DateTime now) {
    if (!b.broke) return null;
    // A clock set backwards never makes the wait longer than the cooldown.
    final ms = math.min(b.luckyReadyAtMs - now.millisecondsSinceEpoch, luckyCooldown.inMilliseconds);
    return Duration(milliseconds: math.max(0, ms));
  }

  static bool luckyRefill(BankrollState b, DateTime now) {
    if (luckyWait(b, now) != Duration.zero) return false;
    b
      ..chips += luckyAmount
      ..luckyReadyAtMs = 0;
    return true;
  }
}
