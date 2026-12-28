import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_boss.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sim.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sprites.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_wardrobe.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/ghost.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_hud.dart';

/// Colours and scenery of a depth of the mine.
class RunnerLook {
  const RunnerLook(this.back, this.far, this.rock, this.top, this.speck, this.decor, this.decorScale);

  final int back;
  final int far;
  final int rock;
  final int top;
  final int speck;
  final Sprite decor;
  final double decorScale;
}

final List<RunnerLook> kRunnerLooks = [
  const RunnerLook(1, 15, 15, 14, 6, RunnerSprites.prop, 6),
  RunnerLook(0, 9, 9, 10, 10, RunnerSprites.mushroom, 4),
  const RunnerLook(1, 12, 2, 12, 13, RunnerSprites.crystal, 4),
  const RunnerLook(0, 5, 2, 6, 7, RunnerSprites.furnace, 5),
  const RunnerLook(0, 11, 11, 8, 10, RunnerSprites.reed, 5),
  RunnerLook(1, 5, 3, 4, 5, RunnerSprites.heart, 4),
];

class RunnerArtist extends StageArtist {
  RunnerArtist(this.sim)
    : _body = dressed(RunnerSprites.body, sim.outfit),
      _pump = dressed(RunnerSprites.bodyPump, sim.outfit),
      _legs = [for (final l in RunnerSprites.legs) dressed(l, sim.outfit)],
      _legsJump = dressed(RunnerSprites.legsJump, sim.outfit),
      _slide = dressed(RunnerSprites.slide, sim.outfit),
      _swing = dressed(RunnerSprites.swing, sim.outfit),
      _cart = kCarts[sim.cart] ?? RunnerSprites.cart;

  final RunnerSim sim;
  final Sprite _body;
  final Sprite _pump;
  final List<Sprite> _legs;
  final Sprite _legsJump;
  final Sprite _slide;
  final Sprite _swing;
  final Sprite _cart;
  final StageHud hud = StageHud(secret: RunnerSprites.miniFossil, secretGone: RunnerSprites.miniFossilGone);
  static final Paint _p = pixelPaint();
  static final Paint _bright = Paint()
    ..isAntiAlias = false
    ..colorFilter = ColorFilter.mode(pc(4), BlendMode.srcATop);

  /// Top of the tunnel on screen.
  static const double topY = 56;
  static const double _end = 244;

  void _rect(Canvas c, double x, double y, double w, double h, int color, [double alpha = 1]) {
    _p.color = alpha == 1 ? pc(color) : pc(color).withValues(alpha: alpha);
    c.drawRect(Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), w, h), _p);
  }

  void _put(Canvas c, Sprite s, double cx, double bottom, {double scale = 1, Paint? paint}) =>
      SpriteAtlas.instance.draw(
        c,
        s,
        (cx - s.spriteWidth * scale / 2).roundToDouble(),
        (bottom - s.spriteHeight * scale).roundToDouble(),
        scale: scale,
        paint: paint,
      );

  @override
  void paint(Canvas canvas, StageLook s) {
    final k = kRunnerLooks[sim.world];
    final cam = sim.camera.roundToDouble();
    canvas
      ..save()
      ..clipRect(const Rect.fromLTWH(0, 0, 180, _end), doAntiAlias: false);
    _behind(canvas, k, cam);
    canvas
      ..save()
      ..translate(-cam, topY);
    _tunnel(canvas, k, cam, s);
    final boss = sim.fight;
    if (boss != null) _boss(canvas, boss, cam, s);
    if (sim.chase && boss == null) _pursuer(canvas, cam, s);
    if (s.ghost case final ghost?) _ghost(canvas, ghost);
    if (sim.dash > 0.15) _wind(canvas);
    _hero(canvas, s);
    s.fx.paint(canvas);
    canvas
      ..restore()
      ..restore();
    if (sim.run.options.containsKey('dark')) _dark(canvas);
    _rect(canvas, 0, _end, 180, 320 - _end, 1);
    _rect(canvas, 0, _end, 180, 2, k.top);
    Mirror.whole(canvas, () => _hud(canvas));
  }

  // --- scenery -------------------------------------------------------------------

  void _behind(Canvas c, RunnerLook k, double cam) {
    _rect(c, 0, 0, 180, _end, k.back);
    // Far rock teeth hang from the ceiling and grow from the ground.
    for (var i = 0; i < 9; i++) {
      final x = (i * 26 - cam * 0.25) % 234 - 30;
      final h = 18.0 + (i * 37) % 30;
      _rect(c, x, 0, 20, 26 + h, k.far, 0.32);
      _rect(c, x + 5, 26 + h, 10, 9, k.far, 0.32);
      _rect(c, x + 3, 200 - h, 20, 60 + h, k.far, 0.24);
    }
    _p.color = Colors.white.withValues(alpha: 0.55);
    for (var i = 0; i < 3; i++) {
      final x = (i * 90 - cam * 0.5) % 270 - 45;
      _put(c, k.decor, x, topY + kFloorY, scale: k.decorScale, paint: _p);
    }
    for (var i = 0; i < 3; i++) {
      final x = (i * 84 + 30 - cam * 0.7) % 252 - 20;
      _rect(c, x, 26, 1, 22, 2);
      _rect(c, x - 11, 42, 23, 23, 7, 0.10);
      _rect(c, x - 6, 47, 13, 13, 7, 0.16);
      _put(c, RunnerSprites.lamp, x, 57);
    }
  }

  void _tunnel(Canvas c, RunnerLook k, double cam, StageLook s) {
    final from = (cam / kMine).floor() - 1;
    // Thin things first, then everything that stands on them.
    for (var x = from; x < from + 18; x++) {
      if (sim.map.isRail(x)) {
        _rails(c, x);
        continue;
      }
      for (var y = 0; y < kMineRows; y++) {
        if (sim.map.solid(x, y)) _rock(c, k, x, y);
      }
    }
    for (final (i, check) in sim.map.checks.indexed) {
      final x = check * kMine;
      if (x < cam - 20 || x > cam + 200) continue;
      final on = sim.checksPassed > i;
      _rect(c, x, kFloorY - 34, 2, 34, 3);
      _rect(c, x + 2, kFloorY - 34, 14, 9, on ? 8 : 5);
      _rect(c, x + 5, kFloorY - 31, 5, 3, 4);
    }
    for (var x = from; x < from + 18; x++) {
      if (x < 0 || x >= sim.map.length) continue;
      final onRail = sim.map.isRail(x);
      final col = sim.map.columns[x];
      for (var y = 0; y < col.length; y++) {
        final g = col[y];
        if (g == '.' || g == '#' || g == '-') continue;
        final cx = (x + 0.5) * kMine;
        final bottom = onRail ? kRailY[y] : (y + 1) * kMine;
        _thing(c, g, x, y, cx, bottom, s, onRail: onRail);
      }
    }
  }

  void _rock(Canvas c, RunnerLook k, int x, int y) {
    final l = x * kMine;
    final t = y * kMine;
    final bottom = y == kMineRows - 1 ? _end - topY - t : kMine;
    _rect(c, l, t, kMine, bottom, k.rock);
    _rect(c, l + (x * 5 + y * 3) % 8, t + 6, 3, 2, 0, 0.28);
    if ((x * 7 + y * 5) % 11 == 0) _rect(c, l + 5, t + 7, 2, 2, k.speck);
    if (!sim.map.solid(x, y - 1)) {
      _rect(c, l, t, kMine, 3, k.top);
      if (x.isEven) _rect(c, l + 3, t + 3, 4, 1, k.top);
    }
    if (!sim.map.solid(x - 1, y)) _rect(c, l, t, 1, bottom, k.top, 0.5);
    if (!sim.map.solid(x + 1, y)) _rect(c, l + kMine - 1, t, 1, bottom, 0, 0.35);
  }

  void _rails(Canvas c, int x) {
    final l = x * kMine;
    _rect(c, l, kFloorY + 6, kMine, _end, 0, 0.45);
    for (final y in kRailY) {
      _rect(c, l + 4, y + 1, 4, 4, 15);
      _rect(c, l, y, kMine, 2, 3);
    }
    if (x % 6 == 0) _rect(c, l + 5, kRailY[0] + 5, 2, _end, 15, 0.5);
  }

  void _thing(Canvas c, String g, int x, int y, double cx, double bottom, StageLook s, {required bool onRail}) {
    final beat = (s.time * 6).floor();
    switch (g) {
      case '*':
        final lift = onRail ? 6.0 : 3.5;
        _put(c, RunnerSprites.gem, cx, bottom - lift - ((beat + x) % 4 == 0 ? 1 : 0));
      case 'S':
        final i = sim.map.fossils.indexOf((x, y));
        if (i < 0 || sim.secrets >> i & 1 == 1) return;
        if (sim.run.found >> i & 1 == 1) _p.color = Colors.white.withValues(alpha: 0.4);
        _put(
          c,
          RunnerSprites.fossil,
          cx,
          bottom - (onRail ? 4 : 0) - (beat % 4 == 0 ? 1 : 0),
          paint: sim.run.found >> i & 1 == 1 ? _p : null,
        );
      case '^':
        _put(c, RunnerSprites.spike, cx, bottom);
      case 'v':
        final top = y * kMine;
        _rect(c, x * kMine, top, kMine, kMine, 15);
        _rect(c, x * kMine + 1, top + 2, 2, 8, 14);
        _rect(c, x * kMine + 7, top + 1, 2, 9, 1, 0.35);
        if (sim.map.at(x, y + 1) != 'v') {
          _rect(c, x * kMine, top + 9, kMine, 3, 7);
          _rect(c, x * kMine + (x.isEven ? 0 : 6), top + 9, 6, 3, 1);
        }
        if (sim.map.at(x, y - 1) != 'v') _rect(c, x * kMine + 4, -topY, 4, topY + top, 2);
      case 'g':
        _rect(c, cx - 1, -topY, 2, topY + y * kMine + 2, 2);
        if (cx > sim.hero.x - 6 && cx < sim.hero.x + 50) _rect(c, cx - 7, bottom - 13, 14, 14, 7, 0.3);
        _put(c, RunnerSprites.ring, cx, bottom - 2);
      case 'm' || 'b' || 'o' || 'M' || 'B' || 'O':
        final (px, feet) = RunnerMap.creature(g, x, y, sim.hero.x);
        if (g == 'm' || g == 'M') {
          _put(c, RunnerSprites.mole, px, feet - (beat.isEven ? 0 : 1));
        } else if (g == 'b' || g == 'B') {
          _put(c, beat.isEven ? RunnerSprites.bat : RunnerSprites.batUp, px, feet);
        } else {
          _roll(c, px, feet - 5, px / 5);
        }
        // The quick ones of the Master Quest pull a streak of dust.
        if (g == 'M' || g == 'O') _rect(c, px + 8 + beat % 3, feet - 3, 5, 2, 7, 0.7);
        if (g == 'B') _rect(c, px + 7, feet - 6 + beat % 2, 4, 1, 7, 0.7);
      case 'x':
        _put(c, RunnerSprites.barrier, cx, bottom, scale: 1.5);
    }
  }

  void _roll(Canvas c, double x, double y, double turn) {
    c
      ..save()
      ..translate(x.roundToDouble(), y.roundToDouble())
      ..rotate((turn * 2 / math.pi).floor() * math.pi / 2);
    SpriteAtlas.instance.draw(c, RunnerSprites.boulder, -5, -5);
    c.restore();
  }

  // --- the big ones ------------------------------------------------------------------

  void _pursuer(Canvas c, double cam, StageLook s) {
    final sprite = RunnerSprites.bosses[sim.world];
    final hop = (s.time * 7).floor().isEven ? 0.0 : 3.0;
    final x = cam - 8 + (1 - sim.lead) * 26;
    _rect(c, x - 30, kFloorY - 1, 56, 3, 0, 0.4);
    _put(c, sprite, x, kFloorY - hop, scale: 2);
    for (var i = 0; i < 3; i++) {
      _rect(c, cam + (sim.walked * 3 + i * 17) % 30, kFloorY - 4 - (sim.walked + i * 7) % 12, 3, 3, 3, 0.6);
    }
  }

  void _boss(Canvas c, RunnerBoss b, double cam, StageLook s) {
    final x = cam + b.x;
    final shake = b.mode == RunnerMode.tell && !s.reduceMotion && b.timer % 4 < 2 ? 1.0 : 0.0;
    final hop = (s.time * 5).floor().isEven ? 0.0 : 2.0;
    final lean = b.mode == RunnerMode.tell ? 4.0 : 0.0;
    _rect(c, x - 30, kFloorY - 1, 60, 3, 0, 0.4);
    if (b.mode != RunnerMode.beaten || b.timer < 96 || b.timer % 6 < 3) {
      _put(
        c,
        RunnerSprites.bosses[sim.world],
        x + shake + lean,
        kFloorY - hop + (b.mode == RunnerMode.open ? 4 : 0),
        scale: 2,
        paint: b.flash > 8 ? _bright : null,
      );
    }
    if (b.weak) {
      // Dizzy stars: now ore hurts it.
      for (var i = 0; i < 3; i++) {
        final a = s.time * 5 + i * 2.1;
        _rect(c, x + math.cos(a) * 20 - 1, kFloorY - 46 + math.sin(a) * 4, 3, 3, 7);
      }
    }
    if (b.mode == RunnerMode.tell) _sign(c, b, x);
    for (final h in b.hazards) {
      _hazard(c, h, cam, s);
    }
    for (final o in b.sparks) {
      final glow = (s.time * 6).floor().isEven;
      _rect(c, cam + o.x - 7, kFloorY - o.up - 7, 14, 14, 7, glow ? 0.35 : 0.2);
      _put(c, RunnerSprites.ore, cam + o.x, kFloorY - o.up + 4);
    }
  }

  /// Shows what to do: an arrow over it or under it, or a hole.
  void _sign(Canvas c, RunnerBoss b, double x) {
    final (bool high, bool low) = switch (b.attack) {
      RunnerAttack.beam || RunnerAttack.swarm => (false, true),
      RunnerAttack.mix || RunnerAttack.sweep || RunnerAttack.bounce => (true, true),
      RunnerAttack.lurch || RunnerAttack.stairs || RunnerAttack.bubbles || RunnerAttack.knock => (true, true),
      _ => (true, false),
    };
    const y = kFloorY - 62;
    _rect(c, x - 10, y - 2, 20, 16, 0);
    _rect(c, x - 9, y - 1, 18, 14, (b.timer ~/ 6).isEven ? 5 : 1);
    void arrow(double ax, {required bool up}) {
      for (var i = 0; i < 4; i++) {
        _rect(c, ax - i, up ? y + 1 + i : y + 10 - i, i * 2 + 1, 1, 4);
      }
      _rect(c, ax - 1, up ? y + 5 : y + 1, 3, 6, 4);
    }

    if (high) arrow(low ? x - 5 : x, up: true);
    if (low) arrow(high ? x + 5 : x, up: false);
  }

  void _hazard(Canvas c, Hazard h, double cam, StageLook s) {
    final x = cam + h.x;
    final up = h.up;
    final top = kFloorY - h.top - up;
    final bottom = kFloorY - h.bottom - up;
    final k = kRunnerLooks[sim.world];
    switch (h.look) {
      case 0:
        _rect(c, x - 5, kFloorY - 1, 10, 2, 0, 0.4);
        _roll(c, x, (top + bottom) / 2, -h.age / 6);
      case 1:
        _rect(c, x - h.wide, top, h.wide * 2, bottom - top, 15);
        _rect(c, x - h.wide + 2, top, 3, bottom - top, 14, 0.6);
        _rect(c, x - h.wide, bottom - 4, h.wide * 2, 4, 7);
        _rect(c, x - h.wide, bottom - 4, 5, 4, 1);
        _rect(c, x + 1, bottom - 4, 5, 4, 1);
      case 2:
        _rect(c, x - h.wide - 1, top, h.wide * 2 + 2, bottom - top, k.rock);
        _rect(c, x - h.wide - 1, top, h.wide * 2 + 2, 3, k.top);
        _rect(c, x - 1, top + 6, 2, 6, k.speck);
      case 3:
        _put(c, (h.age ~/ 8).isEven ? RunnerSprites.bat : RunnerSprites.batUp, x, bottom - 2);
      case 5:
        for (var i = 0; i < h.wide ~/ 3; i++) {
          final lick = (h.age ~/ 4 + i * 5) % 4;
          _rect(c, x - h.wide + i * 6, top + lick, 6, bottom - top - lick, i.isEven ? 6 : 5);
          _rect(c, x - h.wide + i * 6 + 2, bottom - 5 + lick / 2, 3, 5 - lick / 2, 7);
        }
      case 6:
        final y = (top + bottom) / 2;
        _rect(c, x - 5, y - 6, 10, 12, 10);
        _rect(c, x - 6, y - 5, 12, 10, 10);
        _rect(c, x - 4, y - 4, 8, 8, 11);
        _rect(c, x - 3, y - 4, 2, 3, 4);
      case _:
        // A fist, low or high.
        final low = h.bottom < 5;
        final fist = low ? bottom - 11 : bottom - 13;
        if (!low) _rect(c, x - 4, top - 60, 8, fist - top + 60, k.rock);
        _rect(c, x - h.wide, fist, h.wide * 2, low ? 11 : 13, k.top);
        _rect(c, x - h.wide + 2, fist + 2, h.wide * 2 - 4, low ? 7 : 9, k.rock);
        for (var i = 0; i < 3; i++) {
          _rect(c, x - h.wide + 4 + i * 6, fist + 3, 2, 5, k.top);
        }
    }
  }

  // --- Tilly ---------------------------------------------------------------------------

  void _hero(Canvas c, StageLook s) {
    final h = sim.hero;
    final paint = sim.safeSteps > 82 ? _bright : null;
    if (sim.safeSteps > 0 && sim.safeSteps <= 82 && (sim.safeSteps ~/ 4).isEven) return;
    final step = (h.x / 9).floor() % 4;
    if (h.onRail) {
      final bump = step == 0 ? 1.0 : 0.0;
      _put(c, _body, h.x + 1, h.y - 8 - bump, paint: paint);
      _put(c, _cart, h.x, h.y - bump, scale: _cart.spriteWidth > 16 ? 1 : 1.25, paint: paint);
    } else if (h.ring case final ring?) {
      final rx = (ring.$1 + 0.5) * kMine;
      final ry = (ring.$2 + 0.5) * kMine;
      final hx = h.x + 1;
      final hy = h.y - 19;
      for (var i = 1; i < 14; i++) {
        _rect(c, hx + (rx - hx) * i / 14 - 1, hy + (ry - hy) * i / 14 - 1, 2, 2, 14);
      }
      _put(c, _swing, h.x, h.y, paint: paint);
    } else if (sim.balloon > 0) {
      _rect(c, h.x, h.y - 34, 1, 16, 4);
      _rect(c, h.x - 7, h.y - 50, 15, 15, 5);
      _rect(c, h.x - 5, h.y - 52, 11, 19, 5);
      _rect(c, h.x - 4, h.y - 48, 3, 4, 13);
      _put(c, _legsJump, h.x, h.y, paint: paint);
      _put(c, _body, h.x, h.y - 7, paint: paint);
    } else if (h.slide > 0 && h.grounded) {
      _put(c, _slide, h.x + 2, h.y, paint: paint);
      _rect(c, h.x - 12 - step, h.y - 3, 3, 3, 3, 0.6);
    } else if (!h.grounded) {
      _put(c, _legsJump, h.x, h.y, paint: paint);
      _put(c, _pump, h.x, h.y - 7, paint: paint);
    } else {
      _put(c, _legs[step], h.x, h.y, paint: paint);
      _put(c, step.isEven ? _body : _pump, h.x, h.y - 7 + (step.isEven ? 1 : 0), paint: paint);
    }
    // Pip the canary flies along.
    final px = h.x - 16 + math.sin(s.time * 2) * 3;
    final py = h.y - 26 + math.sin(s.time * 3.4) * 3;
    _put(c, (s.time * 8).floor().isEven ? RunnerSprites.pip : RunnerSprites.pipUp, px, math.min(py, kFloorY - 18));
  }

  /// The best run of a time trial, see-through.
  void _ghost(Canvas c, GhostPose g) {
    if ((g.x - sim.camera - 90).abs() > 110) return;
    _p.color = Colors.white.withValues(alpha: 0.4);
    final step = (g.x / 9).floor() % 4;
    switch (g.pose) {
      case 0:
        _put(c, _body, g.x + 1, g.y - 8, paint: _p);
        _put(c, _cart, g.x, g.y, scale: _cart.spriteWidth > 16 ? 1 : 1.25, paint: _p);
      case 1:
        _put(c, _swing, g.x, g.y, paint: _p);
      case 2:
        _put(c, _slide, g.x + 2, g.y, paint: _p);
      case 3:
        _put(c, _legsJump, g.x, g.y, paint: _p);
        _put(c, _pump, g.x, g.y - 7, paint: _p);
      case _:
        _put(c, _legs[step], g.x, g.y, paint: _p);
        _put(c, step.isEven ? _body : _pump, g.x, g.y - 7 + (step.isEven ? 1 : 0), paint: _p);
    }
  }

  /// Streaks behind the runner: the more, the faster she is.
  void _wind(Canvas c) {
    for (var i = 0; i < (sim.dash * 5).ceil(); i++) {
      final x = sim.hero.x - 14 - (sim.walked * 3 + i * 13) % 26;
      _rect(c, x, sim.hero.y - 4 - i * 4, 7, 1, i.isEven ? 11 : 4, 0.7);
    }
  }

  /// A mine without lamps in a challenge room: only the one on the helmet.
  void _dark(Canvas c) {
    const reach = 76.0;
    const x = RunnerSim.heroScreen + 34;
    final y = (topY + sim.hero.y - 16).roundToDouble();
    for (var row = 0.0; row < _end; row += 4) {
      final up = (row + 2 - y).abs();
      final half = up >= reach ? 0.0 : (math.sqrt(reach * reach - up * up) / 4).round() * 4.0;
      _rect(c, 0, row, math.max(0, x - half), 4, 0, 0.94);
      _rect(c, x + half, row, math.max(0, 180 - x - half), 4, 0, 0.94);
    }
  }

  void _hud(Canvas c) {
    _rect(c, 0, 0, 180, sim.boss == null ? 13 : 32, 0, 0.6);
    hud.paint(c, sim);
    SpriteAtlas.instance.draw(c, RunnerSprites.gem, 64, 4);
    TinyDigits.draw(c, '${sim.gems}', 74 + TinyDigits.width('${sim.gems}') / 2, 4, pc(4));
    if (sim.endless) {
      final text = '${sim.metres}';
      TinyDigits.draw(c, text, 174 - TinyDigits.width(text) / 2, 4, pc(7));
    }
  }
}
