import 'dart:math' as math;

import 'package:pocket_pixels/core/rng/seeded_rng.dart';

/// Something the ticker talks about. [side] is 0 for home, 1 for away.
class MatchEvent {
  const MatchEvent(this.minute, this.side, {required this.goal});

  final int minute;
  final int side;

  /// False for a save.
  final bool goal;
}

/// The ball moving from one player to another, or at goal.
class _Leg {
  const _Leg(this.t0, this.t1, this.side, this.from, this.to, this.push0, this.push1, {this.shot});

  final double t0;
  final double t1;
  final int side;
  final int from;

  /// Receiving player, or -1 for a shot.
  final int to;

  /// How far play leans towards the right goal, -1 to 1.
  final double push0;
  final double push1;
  final MatchEvent? shot;
}

/// A little film of a match that is already decided.
///
/// The final score comes in from the model. Goal minutes, passes and saves
/// are drawn from a separate generator and arranged around it.
class MatchFilm {
  MatchFilm(this.homeGoals, this.awayGoals, SeededRng rng) {
    final goals = homeGoals + awayGoals;
    // Even the wildest score leaves time to celebrate between goals.
    final gap = goals < 2 ? 0 : math.min<int>(7, 84 ~/ (goals - 1));
    final room = 84 - gap * (goals < 2 ? 0 : goals - 1);
    final minutes = [for (var i = 0; i < goals; i++) 4 + rng.nextInt(room + 1)]..sort();
    for (var i = 0; i < goals; i++) {
      minutes[i] += i * gap;
    }
    final sides = [for (var i = 0; i < homeGoals; i++) 0, for (var i = 0; i < awayGoals; i++) 1];
    rng.shuffle(sides);
    for (var i = 0; i < goals; i++) {
      events.add(MatchEvent(minutes[i], sides[i], goal: true));
    }
    for (var i = 0; i < 3; i++) {
      final m = rng.range(5, 86);
      if (events.every((e) => (e.minute - m).abs() >= 7)) {
        events.add(MatchEvent(m, rng.nextInt(2), goal: false));
      }
    }
    events.sort((a, b) => a.minute.compareTo(b.minute));
    _choreograph(rng);
  }

  /// Seconds for 90 minutes.
  static const duration = 24.0;
  static const width = 172.0;
  static const height = 112.0;
  static const players = 6;

  final int homeGoals;
  final int awayGoals;
  final List<MatchEvent> events = [];
  final List<_Leg> _legs = [];

  static double timeOf(int minute) => minute / 90 * duration;

  int minuteAt(double t) => (t / duration * 90).floor().clamp(0, 90);

  /// Goals shown at time [t] for [side].
  int goalsAt(double t, int side) =>
      events.where((e) => e.goal && e.side == side && timeOf(e.minute) <= t + 1e-9).length;

  /// The latest event at time [t].
  MatchEvent? eventAt(double t) {
    MatchEvent? last;
    for (final e in events) {
      if (timeOf(e.minute) <= t + 1e-9) last = e;
    }
    return last;
  }

  void _choreograph(SeededRng rng) {
    var t = 0.0;
    var push = 0.0;
    var side = rng.nextInt(2);
    var holder = 3;
    int other(int not) {
      final p = rng.range(1, players - 2);
      return p >= not ? p + 1 : p;
    }

    void pass(double t1, double toPush) {
      final to = other(holder);
      _legs.add(_Leg(t, t1, side, holder, to, push, toPush));
      t = t1;
      push = toPush;
      holder = to;
    }

    // Plays short passes until [end], leaning towards [goal] near the end.
    void playUntil(double end, double? goal) {
      final n = math.max(1, ((end - t) / 0.55).round());
      final step = (end - t) / n;
      for (var i = 0; i < n; i++) {
        final left = n - i;
        if (left > 3 && rng.chance(0.3)) {
          side = 1 - side;
        }
        final aim = goal != null && left <= 4 ? goal : (rng.nextDouble() - 0.5) * 1.2;
        pass(i == n - 1 ? end : t + step, push + (aim - push) * 0.6);
      }
    }

    for (final e in events) {
      const shotTime = 0.35;
      final at = timeOf(e.minute);
      final dir = e.side == 0 ? 1.0 : -1.0;
      // The attacking side takes over for the last passes before the shot.
      final build = math.max(t, at - shotTime - 1.7);
      if (build > t + 0.3) playUntil(build, null);
      side = e.side;
      if (at - shotTime > t + 0.05) playUntilKeeping(rng, at - shotTime, dir * 0.9, pass, () => t);
      _legs.add(_Leg(t, at, side, holder, -1, push, dir, shot: e));
      t = at;
      push = dir;
      if (e.goal) {
        // Celebration, then the other side kicks off.
        _legs.add(_Leg(t, t + 0.9, side, 4, 4, push, 0, shot: e));
        t += 0.9;
        push = 0;
      }
      side = 1 - e.side;
      holder = e.goal ? 3 : 0;
    }
    if (t < duration) playUntil(duration, null);
  }

  static void playUntilKeeping(
    SeededRng rng,
    double end,
    double aim,
    void Function(double t1, double push) pass,
    double Function() now,
  ) {
    final n = math.max(1, ((end - now()) / 0.5).round());
    final step = (end - now()) / n;
    for (var i = 0; i < n; i++) {
      pass(i == n - 1 ? end : now() + step, aim * (i + 1) / n);
    }
  }

  _Leg _legAt(double t) => _legs.lastWhere((l) => l.t0 <= t, orElse: () => _legs.first);

  static const List<(double, double)> _formation = [(8, 56), (38, 30), (38, 82), (62, 56), (78, 28), (78, 84)];

  double _pushAt(double t) {
    final l = _legAt(t);
    final f = ((t - l.t0) / (l.t1 - l.t0)).clamp(0.0, 1.0);
    return l.push0 + (l.push1 - l.push0) * f;
  }

  /// Where player [i] of [side] stands at [t].
  (double, double) playerAt(int side, int i, double t) {
    final (fx, fy) = _formation[i];
    final push = _pushAt(t);
    final keeper = i == 0;
    final sway = math.sin(t * (1.3 + i * 0.27) + i * 2.1 + side * 1.7);
    final sway2 = math.cos(t * (1.1 + i * 0.31) + i + side * 2.9);
    final lean = (side == 0 ? push : -push) * (keeper ? 3 : 46);
    final x = (fx + lean + sway * (keeper ? 1 : 6)).clamp(5.0, width - 12);
    final y = (fy + sway2 * (keeper ? 9 : 8)).clamp(7.0, height - 7);
    return (side == 0 ? x : width - x, y);
  }

  (double, double) ballAt(double t) {
    final l = _legAt(t);
    final f = ((t - l.t0) / (l.t1 - l.t0)).clamp(0.0, 1.0);
    final shot = l.shot;
    if (shot != null) {
      final right = shot.side == 0;
      final deep = shot.goal ? 1.0 : 9.0;
      final net = (right ? width - deep : deep, 56.0 + (shot.minute % 5 - 2) * (shot.goal ? 4 : 6));
      if (l.to >= 0) return net; // lying in the net
      final (x, y) = playerAt(l.side, l.from, l.t0);
      return (x + (net.$1 - x) * f, y + (net.$2 - y) * f);
    }
    final (x0, y0) = playerAt(l.side, l.from, l.t0);
    final (x1, y1) = playerAt(l.side, l.to, l.t1);
    return (x0 + (x1 - x0) * f, y0 + (y1 - y0) * f);
  }

  /// True for the moment after a goal.
  bool celebratingAt(double t) {
    final l = _legAt(t);
    return l.shot != null && l.to >= 0 && t < l.t1;
  }
}
