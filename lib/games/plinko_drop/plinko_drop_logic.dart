import 'dart:math' as math;

import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

/// Board geometry in art pixels, plus the slot odds.
abstract final class Board {
  static const rows = 8;
  static const int slots = rows + 1;
  static const width = 180.0;
  static const height = 204.0;
  static const spacing = 20.0;
  static const rowStep = 20.0;
  static const firstRowY = 24.0;
  static const centerX = 90.0;

  /// Chip centre when it rests in a slot, and when it waits at the top.
  static const restY = 184.0;
  static const startY = 7.0;

  /// Distance between chip centre and peg centre when they touch.
  static const contact = 7.0;

  /// X of peg [k] (counted from the left) in [row].
  static double pegX(int row, int k) => centerX + (k - row / 2) * spacing;
  static double pegY(int row) => firstRowY + row * rowStep;
  static double slotX(int slot) => pegX(rows, slot);

  /// Left/right paths that end in [slot]: the binomial coefficient.
  static int paths(int slot) {
    var c = 1;
    for (var i = 1; i <= slot; i++) {
      c = c * (rows - i + 1) ~/ i;
    }
    return c;
  }

  static const int allPaths = 1 << rows;

  static double chance(int slot) => paths(slot) / allPaths;
}

/// A payout table. [fifths] is the total return per slot in fifths of the
/// bet, so 10, 25 and 50 all pay whole chips.
enum PlinkoRisk {
  low('LOW', [20, 9, 6, 5, 2, 5, 6, 9, 20]),
  medium('MEDIUM', [60, 15, 6, 4, 1, 4, 6, 15, 60]),
  high('HIGH', [160, 30, 4, 1, 1, 1, 4, 30, 160]);

  PlinkoRisk(this.label, this.fifths);

  final String label;
  final List<int> fifths;

  int payout(int bet, int slot) => bet * fifths[slot] ~/ 5;

  double rtp(int bet) {
    var total = 0;
    for (var s = 0; s < Board.slots; s++) {
      total += Board.paths(s) * payout(bet, s);
    }
    return total / (Board.allPaths * bet);
  }

  /// `4`, `1.8`.
  String multiplier(int slot) {
    final f = fifths[slot];
    return f % 5 == 0 ? '${f ~/ 5}' : (f / 5).toStringAsFixed(1);
  }
}

/// One fair drop: an even left/right choice for every row.
class PlinkoDrop {
  const PlinkoDrop(this.rights);

  factory PlinkoDrop.draw(SeededRng rng) => PlinkoDrop([for (var r = 0; r < Board.rows; r++) rng.nextInt(2) == 1]);

  /// True where the chip goes right of the peg.
  final List<bool> rights;

  int get slot => rights.where((r) => r).length;

  RoundOutcome outcome(PlinkoRisk risk, int bet) {
    final s = slot;
    final payout = risk.payout(bet, s);
    return RoundOutcome(
      bet: bet,
      payout: payout,
      tags: {'slot_$s', if (s <= 1 || s >= Board.slots - 2) 'outer', if (payout > bet) 'win_${risk.name}'},
    );
  }
}

/// Moves a chip along a drawn [PlinkoDrop].
///
/// Every hop is a plain gravity arc from one peg to the next, so the chip
/// bounces freely in between but always takes the drawn side.
class PlinkoMotion {
  static const gravity = 520.0;
  static const _settleSpeed = 34.0;

  final List<bool> _rights = List.filled(Board.rows, false);
  final List<double> _bounce = List.filled(Board.rows, 0);

  /// -1 falls to the first peg, 0..7 leaves that row, 8 settles in the slot.
  int _hop = -1;
  int _k = 0;
  double _t = 0;
  double _hopTime = 1;
  double _x0 = Board.centerX;
  double _x1 = Board.centerX;
  double _y0 = Board.startY;
  double _vy = 0;

  double x = Board.centerX;
  double y = Board.startY;
  bool active = false;
  bool resting = false;

  /// Row of the last peg touched during the latest [step], or -1.
  int hitRow = -1;
  int hitPeg = 0;

  /// Slot under the resting chip, read from where it really is.
  int get slotAtX => ((x - (Board.slotX(0) - Board.spacing / 2)) / Board.spacing).floor();

  /// [look] only varies bounce heights; it has no say in the path.
  void start(PlinkoDrop drop, SeededRng look) {
    for (var r = 0; r < Board.rows; r++) {
      _rights[r] = drop.rights[r];
      _bounce[r] = 42 + look.nextDouble() * 32;
    }
    _hop = -1;
    _k = 0;
    _t = 0;
    _x0 = _x1 = x = Board.centerX;
    _y0 = y = Board.startY;
    _vy = 0;
    _hopTime = _fallTime(0, Board.pegY(0) - Board.contact - Board.startY);
    hitRow = -1;
    active = true;
    resting = false;
  }

  /// Time to end up [drop] px lower when launched upwards at [up] px/s.
  static double _fallTime(double up, double drop) => (up + math.sqrt(up * up + 2 * gravity * drop)) / gravity;

  void step(double dt) {
    hitRow = -1;
    if (!active) return;
    _t += dt;
    while (_t >= _hopTime) {
      _t -= _hopTime;
      if (_hop == Board.rows) {
        active = false;
        resting = true;
        x = _x1;
        y = Board.restY;
        return;
      }
      _nextHop();
    }
    x = _x0 + (_x1 - _x0) * _t / _hopTime;
    y = _y0 + _vy * _t + gravity * _t * _t / 2;
  }

  void _nextHop() {
    _hop++;
    _x0 = _x1;
    if (_hop == Board.rows) {
      _y0 = Board.restY;
      _vy = -_settleSpeed;
      _hopTime = 2 * _settleSpeed / gravity;
      return;
    }
    hitRow = _hop;
    hitPeg = _k;
    if (_rights[_hop]) _k++;
    _y0 = Board.pegY(_hop) - Board.contact;
    _x1 = Board.pegX(_hop + 1, _k);
    final end = _hop + 1 == Board.rows ? Board.restY : Board.pegY(_hop + 1) - Board.contact;
    _vy = -_bounce[_hop];
    _hopTime = _fallTime(_bounce[_hop], end - _y0);
  }
}

abstract final class PlinkoTables {
  static final List<TableMission> all = [
    TableMission.play('Drop 10 chips', rounds: 10),
    TableMission.count('Land in an edge slot or next to it', 'outer', need: 1, rounds: 20),
    TableMission.wins('Win 3 drops', need: 3, rounds: 12),
    TableMission.collect('Land in each of the 3 middle slots', const ['slot_3', 'slot_4', 'slot_5'], rounds: 8),
    TableMission.collect('Win on low, medium and high risk', [
      for (final r in PlinkoRisk.values) 'win_${r.name}',
    ], rounds: 25),
    TableMission.streak('Win 2 drops in a row', need: 2, rounds: 12),
    TableMission.play('Drop 20 chips', rounds: 20),
    TableMission.wins('Win 6 drops', need: 6, rounds: 20),
    TableMission.count('Land in the middle slot 4 times', 'slot_4', need: 4, rounds: 14),
    TableMission.collect('Land in slot 3 and in slot 7', const ['slot_2', 'slot_6'], rounds: 12),
    TableMission.streak('Win 3 drops in a row', need: 3, rounds: 25),
    TableMission.count('Win 2 drops at high risk', 'win_high', need: 2, rounds: 20),
    TableMission.count('Land in or next to an edge slot twice', 'outer', need: 2, rounds: 25),
    TableMission.collect('Land in each of the 5 middle slots', const [
      'slot_2',
      'slot_3',
      'slot_4',
      'slot_5',
      'slot_6',
    ], rounds: 14),
    TableMission.net('Be level or ahead after 12 drops', need: 0, rounds: 12),
  ];
}
