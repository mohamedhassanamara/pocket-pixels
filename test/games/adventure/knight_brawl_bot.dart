import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_boss.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

const _jump = StagePad(held: 4, pressed: 4);

StagePad _flip(BrawlSim s) => StagePad(y: s.lane == 0 ? 1 : -1);

/// What a careful player does against a boss, seen only from what is on
/// screen. Null when nothing threatens right now.
StagePad? _hazards(BrawlSim s, BrawlBoss b) {
  // Shocks: jump when they are close.
  for (final (x, lane, dir) in b.shocks) {
    final gap = (s.x - x) * dir;
    if ((lane == 2 || lane == s.lane) && gap > 0 && gap < 26 && s.z == 0) return _jump;
  }
  // Something falls here: to the nearest free spot.
  if (b.falling.isNotEmpty) {
    double? best;
    var least = double.infinity;
    for (final lane in [s.lane, 1 - s.lane]) {
      for (var to = s.camera + 10; to <= s.camera + 170; to += 2) {
        final far = (to - s.x).abs();
        var cost = far + (lane == s.lane ? 0 : 6);
        for (final (x, at, left) in b.falling) {
          if (at != lane) continue;
          // Where the hero is on the way when it lands.
          final here = far <= left * s.speed / 60 ? to : s.x + (to - s.x).sign * left * s.speed / 60;
          if ((x - here).abs() < 16) cost += 400 + 400 / left;
        }
        if (cost < least) {
          least = cost;
          best = lane == s.lane ? to : -1;
        }
      }
    }
    if (best! < 0) return _flip(s);
    return (best - s.x).abs() < 2 ? null : StagePad(x: (best - s.x).sign);
  }
  for (final p in b.patches) {
    if (p.lane == s.lane && s.x > p.from - 4 && s.x < p.to + 4) return _flip(s);
  }
  if (b.hotLane >= 0) return s.lane == b.hotLane && !b.burning ? _flip(s) : StagePad.none;
  return null;
}

StagePad dodge(BrawlSim s, BrawlBoss b) {
  if (_hazards(s, b) case final pad?) return pad;
  final d = s.x - b.x;
  final away = d >= 0 ? 1.0 : -1.0;
  final middle = s.camera + 90 - s.x;
  // Helpers are beaten off or left behind.
  for (final f in s.foes) {
    if (f.lane == s.lane && f.state == FoeState.windup && f.timer > 8) return _flip(s);
  }
  final acting = b.mode == BrawlMode.act || (b.mode == BrawlMode.tell && b.timer > b.tellSteps - 12);
  switch (b.attack) {
    case BrawlAttack.swing || BrawlAttack.charge:
      if (acting && s.lane == b.lane) return _flip(s);
    case BrawlAttack.whirl:
      if (b.mode == BrawlMode.act || b.mode == BrawlMode.tell) {
        final wall = away > 0 ? s.x > s.camera + 160 : s.x < s.camera + 20;
        // Cornered: over the top, and on.
        if (wall && d.abs() < 41 && s.z == 0) return StagePad(x: -away, held: 4, pressed: 4);
        if (s.z > 0) return StagePad(x: s.face.toDouble());
        return wall ? StagePad.none : StagePad(x: away);
      }
    case BrawlAttack.leap:
      if (b.mode == BrawlMode.act && b.timer > 40 && b.timer < 76) {
        return b.timer < 60 ? StagePad(x: middle.sign) : (s.lane == b.lane ? _flip(s) : StagePad.none);
      }
    case BrawlAttack.pincer:
      // In the middle both shocks arrive at once.
      if (middle.abs() > 3 && s.z == 0) return StagePad(x: middle.sign);
    case _:
      break;
  }
  return StagePad.none;
}

/// How the bot likes to fight.
enum BrawlStyle { fists, heavies, grabs, kicks }

/// Plays Knight Brawl fairly: sees the screen, reacts to warnings, uses the
/// buttons it may use.
class BrawlBot {
  BrawlBot(this.s, {this.style = BrawlStyle.fists, this.crates = false, this.weapons = false, this.pages = false});

  final BrawlSim s;
  final BrawlStyle style;

  /// What it breaks crates for.
  final bool crates;
  final bool weapons;
  final bool pages;

  bool _may(int button) => s.run.rule.banned & button == 0;

  /// Plays until the end or for [seconds].
  void play([double seconds = 400]) {
    while (!s.won && !s.failed && s.time < seconds) {
      s
        ..advance(next())
        ..cues.clear();
    }
  }

  /// Whether standing at ([x], [lane]) hurts within [soon] steps.
  bool _danger(double x, int lane, int soon, {Bruiser? but}) {
    for (final f in s.foes) {
      if (f.lane != lane || identical(f, but)) continue;
      final winding = f.state == FoeState.windup && f.rules.windup - f.timer <= soon;
      final striking = f.state == FoeState.strike;
      if (!winding && !striking) continue;
      final d = x - f.x;
      final front = d * f.face;
      switch (f.kind) {
        case BruiserKind.runner:
          if (front > -14 && front < 110) return true;
        case BruiserKind.leaper:
          if (winding && d.abs() < 92) return true;
          if (striking && (f.x + f.vx * (34 - f.timer) / 60 - x).abs() < 22) return true;
        case BruiserKind.thrower:
          if (winding && front > 0 && front < 60) return true;
        case _:
          if ((winding || f.timer < 7) && front > -12 && front < f.rules.reach + 8) return true;
      }
    }
    for (final m in s.missiles) {
      final gap = (x - m.x) * m.vx.sign;
      if (m.lane == lane && gap > -9 && gap - 10 < m.vx.abs() / 60 * soon) return true;
    }
    for (final t in s.traps) {
      if (t.lane != lane || (t.x - x).abs() > 15) continue;
      if (t.bites(s.frame) || t.bites(s.frame + soon) || t.bites(s.frame + soon ~/ 2)) return true;
    }
    return false;
  }

  bool _hits(Bruiser f, {bool heavy = false}) {
    if (f.state == FoeState.down || f.state == FoeState.thrown || f.lane != s.lane) return false;
    final d = (f.x - s.x) * s.face;
    return d > -7 && d < (heavy ? 29 : 23);
  }

  StagePad next() {
    final b = s.fight;
    if (s.move == Move.hold) {
      if (style != BrawlStyle.grabs) return _press(1);
      return _may(2) ? StagePad(x: _throwTo(), held: 2, pressed: 2) : _press(1);
    }
    if (s.z > 0) {
      // Over a blow or a shot; with a kick when somebody is there.
      if (s.move == Move.free && _may(1) && s.z > 6 && b == null) {
        for (final f in s.foes) {
          final d = (f.x - s.x) * s.face;
          if (f.lane == s.lane && f.state != FoeState.down && d > 0 && d < 60) return _press(1);
        }
      }
      return b != null && b.attack == BrawlAttack.whirl ? dodge(s, b) : StagePad.none;
    }
    if (s.move == Move.light && s.timer > 3) return _combo();
    if (s.move != Move.free) return StagePad.none;
    if (b != null) {
      if (b.mode != BrawlMode.enter && _hazards(s, b) != null) return _hazards(s, b)!;
      if (b.weak && b.shocks.isEmpty) return _punish(b);
      if (s.foes.isEmpty || b.attack == BrawlAttack.whirl) return dodge(s, b);
      if (b.mode == BrawlMode.tell || b.mode == BrawlMode.act) {
        final pad = dodge(s, b);
        if (pad != StagePad.none) return pad;
      }
    }
    return _brawl();
  }

  StagePad _press(int button, [double x = 0]) => StagePad(x: x, held: button, pressed: button);

  /// Towards the crowd.
  double _throwTo() {
    var sum = 0.0;
    for (final f in s.foes) {
      if (!identical(f, s.holding) && f.lane == s.lane) sum += (f.x - s.x).sign;
    }
    return sum == 0 ? s.face.toDouble() : sum.sign;
  }

  StagePad _combo() {
    if (!_may(1) || s.timer < 9) return StagePad.none;
    final b = s.fight;
    if (b != null && b.weak && s.lane == b.lane && (b.x - s.x) * s.face < 34) return _press(1);
    if (_danger(s.x, s.lane, 22)) return StagePad.none;
    if (style == BrawlStyle.grabs && s.foes.any((f) => _hits(f) && f.kind != BruiserKind.brute)) return StagePad.none;
    return s.foes.any(_hits) ? _press(1) : StagePad.none;
  }

  StagePad _punish(BrawlBoss b) {
    if (s.lane != b.lane) return _flip(s);
    final d = b.x - s.x;
    if (d.abs() > 26 || d.sign != s.face) return StagePad(x: d == 0 ? 1 : d.sign);
    // A last blow must not last into the next attack.
    if (!_may(1) || (style == BrawlStyle.heavies && _may(2))) return _press(2);
    return _press(1);
  }

  StagePad _brawl() {
    const soon = 14;
    if (_danger(s.x, s.lane, soon)) {
      // Somebody about to strike can be stopped by a quick punch.
      for (final f in s.foes) {
        final left = f.rules.windup - f.timer;
        if (f.state != FoeState.windup || left < 7 || f.kind == BruiserKind.brute || f.kind == BruiserKind.guard) {
          continue;
        }
        if (_may(1) && _hits(f) && !_danger(s.x, s.lane, 20, but: f)) return _press(1);
      }
      if (!_danger(s.x, 1 - s.lane, soon + 6)) return _flip(s);
      for (final dir in [-s.face.toDouble(), s.face.toDouble()]) {
        final to = s.x + dir * soon;
        if (to > s.camera + 10 && to < s.camera + 170 && !_danger(to, s.lane, soon)) return StagePad(x: dir);
      }
      if (_danger(s.x, s.lane, 6) && _may(4)) return _jump;
    }
    Bruiser? prey;
    var near = double.infinity;
    for (final f in s.foes) {
      if (f.state == FoeState.thrown || f.x < s.camera + 2 || f.x > s.camera + 178) continue;
      final cost = (f.x - s.x).abs() + (f.lane == s.lane ? 0 : 14) + (f.state == FoeState.down ? 40 - f.timer / 2 : 0);
      if (cost < near) {
        near = cost;
        prey = f;
      }
    }
    if (prey == null) return s.foes.isEmpty ? _onwards() : StagePad.none;
    final d = prey.x - s.x;
    if (prey.lane != s.lane) {
      if (d.abs() > 30) return _go(d.sign);
      return _danger(s.x, prey.lane, 22) ? StagePad.none : _flip(s);
    }
    if (prey.state == FoeState.down) {
      return d.abs() > 22 ? _go(d.sign) : (d.sign == s.face || d == 0 ? StagePad.none : StagePad(x: d.sign));
    }
    if (style == BrawlStyle.kicks && _may(4)) {
      if (d.sign != s.face && d != 0) return StagePad(x: d.sign);
      if (d.abs() > 34 && d.abs() < 62 && !_danger(prey.x, s.lane, 30)) return _jump;
    }
    if (style == BrawlStyle.grabs && prey.state == FoeState.dazed && prey.kind != BruiserKind.brute) {
      return StagePad(x: d == 0 ? 1 : d.sign);
    }
    // Nearly on the same spot a blow reaches both sides.
    if (d.abs() > 20 || (d.abs() > 6 && d.sign != s.face)) return _go(d.sign);
    final busy = prey.state == FoeState.strike || prey.state == FoeState.dazed || prey.state == FoeState.recover;
    final heavy = !_may(1) || style == BrawlStyle.heavies || (prey.kind == BruiserKind.guard && !busy);
    if (heavy && _may(2)) return _danger(s.x, s.lane, 34) ? _step(prey) : _press(2);
    if (!_may(1)) return StagePad.none;
    return _danger(s.x, s.lane, 20, but: prey.kind == BruiserKind.brute ? null : prey) ? _step(prey) : _press(1);
  }

  /// Out of the way until the blow is over.
  StagePad _step(Bruiser prey) => _danger(s.x, 1 - s.lane, 22) ? StagePad(x: -(prey.x - s.x).sign) : _flip(s);

  /// Walks, but not into a trap or a blow.
  StagePad _go(double dir) {
    final to = s.x + dir * 9;
    if (!_danger(to, s.lane, 10)) return StagePad(x: dir);
    return _danger(to, 1 - s.lane, 16) || _danger(s.x, 1 - s.lane, 16) ? StagePad.none : _flip(s);
  }

  StagePad _onwards() {
    final things =
        [
            for (final c in s.crates)
              if (crates || (weapons && c.loot == Loot.weapon && s.arm == null) || (pages && c.loot == Loot.page))
                (c.x, c.lane, 20.0),
            for (final d in s.drops)
              if (d.loot != Loot.weapon || weapons || crates) (d.x, d.lane, 3.0),
          ].where((t) => t.$1 > s.camera + 6 && t.$1 < s.camera + 174).toList()
          ..sort((a, b) => (a.$1 - s.x).abs().compareTo((b.$1 - s.x).abs()));
    if (things.isEmpty) return _go(1);
    final (x, lane, reach) = things.first;
    if (lane != s.lane) return _danger(s.x, lane, 14) ? StagePad.none : _flip(s);
    final d = x - s.x;
    if (d.abs() > reach || (d != 0 && d.sign != s.face)) return _go(d == 0 ? 1 : d.sign);
    if (reach < 5) return StagePad.none;
    return _press(_may(1) ? 1 : 2);
  }
}
