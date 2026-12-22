import 'dart:math' as math;

import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

/// The five segment colours. Each has its own symbol, so colour is never
/// needed to read the wheel.
enum WheelColor { heart, star, leaf, drop, moon }

/// The fixed wheel: 25 equal segments, each with a colour and a multiplier.
abstract final class Wheel {
  static const segments = 25;

  /// Multiplier printed on each segment, clockwise.
  static const List<int> multipliers = [
    24, 2, 3, 2, 6, 2, 3, 2, 3, 2, 6, 2, 3, //
    2, 3, 2, 6, 2, 3, 2, 3, 2, 6, 2, 3,
  ];

  static WheelColor colorAt(int segment) => WheelColor.values[segment % WheelColor.values.length];
}

/// Something the player can bet on: a colour or a multiplier.
class WheelBet {
  const WheelBet.color(WheelColor this.color) : multiplier = null;
  const WheelBet.multiplier(int this.multiplier) : color = null;

  final WheelColor? color;
  final int? multiplier;

  static const List<WheelBet> colors = [
    WheelBet.color(WheelColor.heart),
    WheelBet.color(WheelColor.star),
    WheelBet.color(WheelColor.leaf),
    WheelBet.color(WheelColor.drop),
    WheelBet.color(WheelColor.moon),
  ];
  static const List<WheelBet> multipliers = [
    WheelBet.multiplier(2),
    WheelBet.multiplier(3),
    WheelBet.multiplier(6),
    WheelBet.multiplier(24),
  ];
  static const List<WheelBet> all = [...colors, ...multipliers];

  /// Total return of a colour bet in fifths of the bet (x4.8), so every bet
  /// size pays whole chips.
  static const colorPaysFifths = 24;

  int get paysFifths => multiplier == null ? colorPaysFifths : multiplier! * 5;

  bool wins(int segment) => color == null ? Wheel.multipliers[segment] == multiplier : Wheel.colorAt(segment) == color;

  int get winningSegments => [for (var s = 0; s < Wheel.segments; s++) s].where(wins).length;

  double get chance => winningSegments / Wheel.segments;

  int payout(int bet, int segment) => wins(segment) ? bet * paysFifths ~/ 5 : 0;

  double rtp(int bet) {
    var total = 0;
    for (var s = 0; s < Wheel.segments; s++) {
      total += payout(bet, s);
    }
    return total / (Wheel.segments * bet);
  }

  /// `x2`, `x4.8`.
  String get paysText => paysFifths % 5 == 0 ? 'x${paysFifths ~/ 5}' : 'x${(paysFifths / 5).toStringAsFixed(1)}';

  String get tag => color == null ? 'win_x$multiplier' : 'win_color';
}

/// Where the wheel stops: a fair segment and a fair spot inside it.
class WheelStop {
  const WheelStop(this.segment, this.within);

  factory WheelStop.draw(SeededRng rng) => WheelStop(rng.nextInt(Wheel.segments), (rng.nextInt(_steps) + 0.5) / _steps);

  static const _steps = 1000;

  final int segment;

  /// Spot inside the segment, evenly spread over 0..1.
  final double within;

  /// Wheel coordinate under the pointer, in segments.
  double get position => segment + within;

  RoundOutcome outcome(WheelBet pick, int bet) {
    final payout = pick.payout(bet, segment);
    return RoundOutcome(
      bet: bet,
      payout: payout,
      tags: {'see_${Wheel.colorAt(segment).name}', if (payout > 0) pick.tag},
    );
  }
}

/// Constant-friction spin from one wheel position to a [WheelStop].
///
/// The stop is known, so the launch speed is solved from it:
/// `v0 = sqrt(2 * friction * travel)`. All values are in segments.
class WheelSpin {
  WheelSpin({required this.from, required this.to, int turns = 3, this.friction = 11})
    : travel = (from - to.position) % Wheel.segments + turns * Wheel.segments;

  final double from;
  final WheelStop to;
  final double friction;
  final double travel;

  late final double launchSpeed = math.sqrt(2 * friction * travel);
  late final double duration = launchSpeed / friction;

  /// Distance turned after [t] seconds.
  double travelled(double t) {
    if (t >= duration) return travel;
    return launchSpeed * t - friction * t * t / 2;
  }

  /// Wheel coordinate under the pointer after [t] seconds, 0..25.
  double positionAt(double t) => t >= duration ? to.position : (from - travelled(t)) % Wheel.segments;
}

abstract final class WheelTables {
  static final List<TableMission> all = [
    TableMission.play('Spin the wheel 10 times', rounds: 10),
    TableMission.wins('Win 3 spins', need: 3, rounds: 8),
    TableMission.collect('Win on x2, on x3 and on x6', const ['win_x2', 'win_x3', 'win_x6'], rounds: 14),
    TableMission.count('Win 2 bets on a colour', 'win_color', need: 2, rounds: 12),
    TableMission.collect('See all 5 colours come up', [for (final c in WheelColor.values) 'see_${c.name}'], rounds: 12),
    TableMission.streak('Win 3 spins in a row', need: 3, rounds: 15),
    TableMission.play('Spin the wheel 20 times', rounds: 20),
    TableMission.wins('Win 6 spins', need: 6, rounds: 14),
    TableMission.count('Win on x3 three times', 'win_x3', need: 3, rounds: 10),
    TableMission.count('Win on x6 twice', 'win_x6', need: 2, rounds: 12),
    TableMission.count('Win 4 bets on a colour', 'win_color', need: 4, rounds: 20),
    TableMission.collect('Win on a colour and on x6', const ['win_color', 'win_x6'], rounds: 10),
    TableMission.collect('See all 5 colours in 8 spins', [
      for (final c in WheelColor.values) 'see_${c.name}',
    ], rounds: 8),
    TableMission.streak('Win 4 spins in a row', need: 4, rounds: 25),
    TableMission.net('Be 10 chips up after 12 spins', need: 10, rounds: 12),
  ];
}
