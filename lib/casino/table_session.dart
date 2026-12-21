import 'dart:math' as math;

/// One of several bets settled in the same round.
class BetLine {
  const BetLine(this.label, {required this.bet, required this.payout});

  final String label;
  final int bet;
  final int payout;

  int get net => payout - bet;
}

/// One settled round at a table. [tags] name what happened (e.g. `triple`).
class RoundOutcome {
  const RoundOutcome({required this.bet, required this.payout, this.tags = const {}, this.lines = const []});

  /// A round made of several bets.
  RoundOutcome.of(this.lines, {this.tags = const {}})
    : bet = lines.fold(0, (a, l) => a + l.bet),
      payout = lines.fold(0, (a, l) => a + l.payout);

  final int bet;
  final int payout;
  final Set<String> tags;

  /// Each bet of the round, for games that take several at once.
  final List<BetLine> lines;

  int get net => payout - bet;

  /// A win pays back more than the bet.
  bool get won => payout > bet;
}

/// Running totals for one attempt at a table.
class TableStats {
  int rounds = 0;
  int net = 0;
  int wins = 0;
  int streak = 0;
  int bestStreak = 0;
  final Map<String, int> _tags = {};
  final Map<String, int> _runs = {};
  final Map<String, int> _bestRuns = {};

  int tag(String t) => _tags[t] ?? 0;

  /// Most rounds in a row that had tag [t].
  int bestRun(String t) => _bestRuns[t] ?? 0;

  void add(RoundOutcome r) {
    rounds++;
    net += r.net;
    if (r.won) {
      wins++;
      streak++;
      bestStreak = math.max(bestStreak, streak);
    } else {
      streak = 0;
    }
    _runs.removeWhere((t, _) => !r.tags.contains(t));
    for (final t in r.tags) {
      _tags[t] = tag(t) + 1;
      final run = _runs[t] = (_runs[t] ?? 0) + 1;
      _bestRuns[t] = math.max(bestRun(t), run);
    }
  }
}

/// A table's goal: reach it within [rounds] rounds.
///
/// Counting goals end as soon as they are met and give more stars for fewer
/// rounds. Chip goals always play every round.
class TableMission {
  const TableMission._(
    this.goal,
    this.rounds,
    this._value,
    this.need, {
    required this.earlyEnd,
    this.alwaysThree = false,
  });

  /// Finish [rounds] rounds, whatever happens. Always 3 stars.
  factory TableMission.play(String goal, {required int rounds}) =>
      TableMission._(goal, rounds, (s) => s.rounds, rounds, earlyEnd: false, alwaysThree: true);

  /// See [tag] happen [need] times.
  factory TableMission.count(String goal, String tag, {required int need, required int rounds}) =>
      TableMission._(goal, rounds, (s) => s.tag(tag), need, earlyEnd: true);

  /// See each of [tags] at least once.
  factory TableMission.collect(String goal, List<String> tags, {required int rounds}) =>
      TableMission._(goal, rounds, (s) => tags.where((t) => s.tag(t) > 0).length, tags.length, earlyEnd: true);

  factory TableMission.wins(String goal, {required int need, required int rounds}) =>
      TableMission._(goal, rounds, (s) => s.wins, need, earlyEnd: true);

  factory TableMission.streak(String goal, {required int need, required int rounds}) =>
      TableMission._(goal, rounds, (s) => s.bestStreak, need, earlyEnd: true);

  /// See [tag] in [need] rounds in a row.
  factory TableMission.tagRun(String goal, String tag, {required int need, required int rounds}) =>
      TableMission._(goal, rounds, (s) => s.bestRun(tag), need, earlyEnd: true);

  /// Finish all [rounds] at least [need] chips up since sitting down.
  /// [need] may be negative ("lose no more than 100").
  factory TableMission.net(String goal, {required int need, required int rounds}) =>
      TableMission._(goal, rounds, (s) => s.net, need, earlyEnd: false);

  final String goal;
  final int rounds;
  final int need;
  final bool earlyEnd;
  final bool alwaysThree;
  final int Function(TableStats s) _value;

  bool met(TableStats s) => _value(s) >= need;

  bool finished(TableStats s) => s.rounds >= rounds || (earlyEnd && met(s));

  /// 0 when the goal was missed.
  int stars(TableStats s) {
    if (!met(s)) return 0;
    if (alwaysThree) return 3;
    if (!earlyEnd) return math.min(3, 1 + (_value(s) - need) ~/ _netStep);
    final used = s.rounds / rounds;
    return used <= 0.5 ? 3 : (used <= 0.8 ? 2 : 1);
  }

  /// Extra chips over a chip goal for each further star.
  static const _netStep = 50;

  /// 0..1 for the HUD bar.
  double progress(TableStats s) {
    if (!earlyEnd) return (s.rounds / rounds).clamp(0.0, 1.0);
    return (_value(s) / need).clamp(0.0, 1.0);
  }
}
