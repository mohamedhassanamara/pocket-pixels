import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_boss.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_courier_game.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sim.dart';

const starGame = StarCourierGame();

/// Columns the ship can be in, row by row, when it may shoot rocks.
List<Set<int>> starWays(List<String> rows) {
  var now = {for (var c = 0; c < 9; c++) c};
  final out = <Set<int>>[];
  for (final r in rows) {
    final next = <int>{};
    // Straight on, then along this row, at most three columns.
    for (final c in now) {
      if (r[c] == '#') continue;
      for (final dir in const [-1, 1]) {
        for (var k = 0; k <= 3; k++) {
          final n = c + dir * k;
          if (n < 0 || n > 8 || r[n] == '#') break;
          next.add(n);
        }
      }
    }
    out.add(next);
    now = next;
  }
  return out;
}

/// Flies by looking ahead: it marks where everything on screen will be, then
/// takes the cheapest way through. Never moves faster than a calm finger.
class StarPilot {
  StarPilot(
    this.s, {
    this.parcels = false,
    this.weapon,
    this.rocks = false,
    this.layers = 15,
    this.bombBoss = false,
    this.capsules = true,
  });

  final StarSim s;

  /// Goes for the lost parcels.
  final bool parcels;

  /// The weapon it wants; null takes any.
  final Weapon? weapon;

  /// Looks for rocks to shoot.
  final bool rocks;
  final int layers;

  /// Drops its bombs on the boss.
  final bool bombBoss;

  /// Whether capsules are welcome; if not, it flies around them.
  final bool capsules;

  static const _cell = 6.0;
  static const _w = 28;
  static const _h = 46;
  static const _every = 4;
  static const _hit = 1000.0;

  final Map<Foe, (double, double)> _was = {};
  double _dx = 0;
  double _dy = 0;

  double _px(int i) => 9 + i * _cell;
  double _py(int j) => 35 + j * _cell;

  StagePad next() {
    if (s.frame % _every == 0) {
      _plan();
      for (final f in s.foes) {
        _was[f] = (f.x, f.y);
      }
      _was.removeWhere((f, _) => !s.foes.contains(f));
    }
    final b = s.fight;
    final bomb =
        bombBoss && b != null && s.bombs > 0 && s.flash == 0 && (b.weak || !b.second && b.mode == StarMode.wait);
    return StagePad(drag: Offset(_dx / _every / 1.15, _dy / _every / 1.15), pressed: bomb ? 1 : 0, held: bomb ? 1 : 0);
  }

  /// Marks a box as bad in one layer.
  void _mark(Float64List g, double x, double y, double rx, double ry, double cost) {
    final i0 = math.max(0, ((x - rx - 9) / _cell).ceil());
    final i1 = math.min(_w - 1, ((x + rx - 9) / _cell).floor());
    final j0 = math.max(0, ((y - ry - 35) / _cell).ceil());
    final j1 = math.min(_h - 1, ((y + ry - 35) / _cell).floor());
    for (var j = j0; j <= j1; j++) {
      for (var i = i0; i <= i1; i++) {
        g[j * _w + i] += cost;
      }
    }
  }

  void _box(Float64List g, double x, double y, double r, double fade) {
    _mark(g, x, y, r + 2.2, r + 2.2, _hit * fade);
    _mark(g, x, y, r + 6, r + 6, 4);
  }

  void _dangers(Float64List g, int t) {
    final fade = 1 - t / 200;
    for (final p in s.pellets) {
      final r = p.size / 2 + 2.5;
      final left = p.splitAt - p.age;
      if (p.splitAt > 0 && t > left) {
        final x = p.x + p.vx * left / 60;
        final y = p.y + p.vy * left / 60;
        for (final a in const [-0.5, 0.0, 0.5]) {
          _box(
            g,
            x + math.cos(math.pi / 2 + a) * s.pace * (t - left) / 60,
            y + math.sin(math.pi / 2 + a) * s.pace * (t - left) / 60,
            5,
            fade,
          );
        }
        continue;
      }
      var y = p.y + p.vy * t / 60;
      if (p.returns && y > kSkyH - 12) y = 2 * (kSkyH - 12) - y;
      _box(g, p.x + p.vx * t / 60, y, r, fade);
    }
    for (final f in s.foes) {
      final (ox, oy) = _was[f] ?? (f.x, f.y - 3);
      final x = f.x + (f.x - ox) / _every * t;
      var y = f.y + (f.y - oy) / _every * t;
      if (f.kind == FoeKind.swoop && !f.big) y = f.y + 80 * f.up.speed * t / 60;
      _box(g, x, y, f.half + 2, fade);
      if (f.kind == FoeKind.mine) {
        final left = f.wait(260) - f.timer;
        if (t > left) _box(g, f.x, y, 8 + (t - left) * 1.1, fade);
      }
    }
    for (final b in s.blocks) {
      _box(g, b.x, b.y + kScroll * t / 60, 12, fade);
    }
    if (!capsules) {
      for (final i in s.items.where((i) => i.loot == Loot.capsule)) {
        _mark(g, i.x, i.y + 32 * t / 60, 18, 18, _hit * fade);
      }
    }
    final b = s.fight;
    if (b == null) return;
    _mark(g, b.x, b.y, 30, 20, _hit * fade);
    if (b.attack == StarAttack.dive && (b.mode == StarMode.tell || b.mode == StarMode.act)) {
      _mark(g, b.x, 170, 29, 200, b.mode == StarMode.act ? 300 : 60);
    }
    final lit = b.beamOn ? 0 : (b.mode == StarMode.tell ? b.tellSteps - b.timer : 12);
    if (b.beamX >= 0) _mark(g, b.beamX, 170, StarBoss.beamHalf + 5, 200, t >= lit ? _hit * fade : 15);
    if (b.bandY >= 0) _mark(g, 90, b.bandY, 200, StarBoss.bandHalf + 5, t >= lit ? _hit * fade : 15);
    for (final (x, y) in b.marks) {
      _mark(g, x, y, 22, 14, 60);
    }
  }

  /// Where it would like to be, and how much.
  (double, double, double) _goal() {
    for (final i in s.items) {
      final good = switch (i.loot) {
        Loot.parcel => parcels,
        Loot.capsule => capsules && (weapon == null || (s.capsule(i) == weapon)),
        Loot.heart => s.hearts < s.maxHearts,
        Loot.bomb => s.bombs < 4,
        Loot.bit => false,
      };
      if (i.loot == Loot.parcel && good && i.y < 300) return (i.x, i.y.clamp(150, 260), 0.25);
      if (good && i.y > 20 && i.y < 290) return (i.x, i.y.clamp(120, 270), 0.12);
    }
    final b = s.fight;
    if (b != null) {
      final at = b.targets.toList()..sort((p, q) => (p.$1 - s.x).abs().compareTo((q.$1 - s.x).abs()));
      return (at.isEmpty ? b.x : at.first.$1, 215, 0.05);
    }
    if (rocks) {
      final r = s.blocks.where((b) => !b.solid && b.y < s.y - 20).toList()..sort((p, q) => q.y.compareTo(p.y));
      if (r.isNotEmpty) return (r.first.x, 230, 0.06);
    }
    final up = s.foes.where((f) => f.y < s.y - 16 && f.y > -8).toList()..sort((p, q) => q.y.compareTo(p.y));
    if (up.isNotEmpty) return (up.first.x, 235, 0.06);
    return (90, 240, 0.02);
  }

  void _plan() {
    final (gx, gy, pull) = _goal();
    final like = Float64List(_w * _h);
    for (var j = 0; j < _h; j++) {
      for (var i = 0; i < _w; i++) {
        like[j * _w + i] = ((_px(i) - gx).abs() + (_py(j) - gy).abs() * 0.5) * pull;
      }
    }
    var next = Float64List(_w * _h);
    final row = Float64List(_w * _h);
    for (var k = layers; k >= 1; k--) {
      final g = Float64List.fromList(like);
      _dangers(g, k * _every);
      _dangers(g, k * _every - 2);
      if (k < layers) {
        // The best of the cells within two steps each way.
        for (var j = 0; j < _h; j++) {
          for (var i = 0; i < _w; i++) {
            var m = double.infinity;
            for (var n = math.max(0, i - 2); n <= math.min(_w - 1, i + 2); n++) {
              m = math.min(m, next[j * _w + n]);
            }
            row[j * _w + i] = m;
          }
        }
        for (var j = 0; j < _h; j++) {
          for (var i = 0; i < _w; i++) {
            var m = double.infinity;
            for (var n = math.max(0, j - 2); n <= math.min(_h - 1, j + 2); n++) {
              m = math.min(m, row[n * _w + i]);
            }
            g[j * _w + i] += m;
          }
        }
      }
      next = g;
    }
    // The first move, to any cell a finger reaches in time.
    var best = double.infinity;
    _dx = _dy = 0;
    for (var j = 0; j < _h; j++) {
      for (var i = 0; i < _w; i++) {
        final dx = _px(i) - s.x;
        final dy = _py(j) - s.y;
        if (dx.abs() > 12.5 || dy.abs() > 12.5) continue;
        final v = next[j * _w + i] + (dx.abs() + dy.abs()) * 0.002;
        if (v < best) {
          best = v;
          _dx = dx;
          _dy = dy;
        }
      }
    }
  }
}

/// Flies [s] to its end, at most [seconds].
void fly(StarSim s, StarPilot pilot, {double seconds = 300}) {
  while (!s.won && !s.failed && s.frame * kStep < seconds) {
    s
      ..advance(pilot.next())
      ..cues.clear();
  }
}
