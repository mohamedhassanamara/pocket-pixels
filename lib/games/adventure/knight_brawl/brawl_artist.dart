import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_boss.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_sim.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_hud.dart';

class BrawlLook {
  const BrawlLook(this.sky, this.glow, this.hills, this.road, this.stripe, this.curb, this.big, this.small, this.hot);

  final int sky;
  final int glow;
  final int hills;
  final int road;
  final int stripe;
  final int curb;
  final Sprite big;
  final Sprite small;

  /// Colour of shocks, traps and burning lanes.
  final int hot;
}

final List<BrawlLook> kBrawlLooks = [
  BrawlLook(11, 10, 8, 14, 15, 15, BrawlSprites.house, BrawlSprites.stall, 6),
  BrawlLook(10, 4, 11, 14, 15, 15, BrawlSprites.ship, BrawlSprites.net, 11),
  BrawlLook(9, 8, 9, 2, 9, 8, BrawlSprites.tree, BrawlSprites.toadstool, 8),
  BrawlLook(12, 4, 11, 3, 4, 4, BrawlSprites.pine, BrawlSprites.pine, 11),
  BrawlLook(1, 13, 12, 6, 5, 7, BrawlSprites.tent, BrawlSprites.ring, 7),
  BrawlLook(0, 5, 2, 15, 1, 5, BrawlSprites.tower, BrawlSprites.banner, 5),
];

/// Arms, legs and head of one moment, in sprite pixels from the feet.
class Pose {
  const Pose({
    this.legs = (-2, 2),
    this.lift = (0, 0),
    this.front = (5, -8),
    this.back = (-4, -8),
    this.lean = 0,
    this.duck = 0,
  });

  final (double, double) legs;
  final (double, double) lift;

  /// Fists: before and behind the body.
  final (double, double) front;
  final (double, double) back;
  final double lean;
  final double duck;

  static const ready = Pose(front: (6, -10), back: (2, -10));

  factory Pose.walk(int n) {
    final s = math.sin(n / 4.5);
    return Pose(
      legs: (s * 3.4, -s * 3.4),
      lift: (s > 0.4 ? 1 : 0, s < -0.4 ? 1 : 0),
      front: (4 - s * 2, -8),
      back: (-2 + s * 2, -8),
    );
  }
}

class BrawlArtist extends StageArtist {
  BrawlArtist(this.sim);

  final BrawlSim sim;
  final StageHud hud = StageHud(secret: BrawlSprites.miniPage, secretGone: BrawlSprites.miniPageGone);
  static final Paint _p = pixelPaint();
  static const double _road = 160;

  void _rect(Canvas c, double x, double y, double w, double h, int color, [double alpha = 1]) {
    _p.color = alpha == 1 ? pc(color) : pc(color).withValues(alpha: alpha);
    c.drawRect(Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), w, h), _p);
  }

  void _put(Canvas c, Sprite s, double cx, double bottom, {double scale = 1}) => SpriteAtlas.instance.draw(
    c,
    s,
    (cx - s.spriteWidth * scale / 2).roundToDouble(),
    (bottom - s.spriteHeight * scale).roundToDouble(),
    scale: scale,
  );

  @override
  void paint(Canvas canvas, StageLook s) {
    final k = kBrawlLooks[sim.world];
    _street(canvas, k);
    canvas
      ..save()
      ..translate(-sim.camera.roundToDouble(), 0);
    _under(canvas, k, s);
    final draws = <(double, VoidCallback)>[
      for (final c in sim.crates)
        if ((c.x - sim.camera - 90).abs() < 110) (kLaneY[c.lane] - 1, () => _crate(canvas, c)),
      for (final d in sim.drops) (kLaneY[d.lane] - 0.5, () => _drop(canvas, d)),
      for (final f in sim.foes) (f.y, () => _bruiser(canvas, f)),
      for (final m in sim.missiles) (kLaneY[m.lane] + 1, () => _missile(canvas, m)),
      if (sim.fight != null) (sim.fight!.y - 0.2, () => _boss(canvas, sim.fight!)),
      (sim.y + 0.1, () => _hero(canvas)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, draw) in draws) {
      draw();
    }
    _over(canvas, k);
    s.fx.paint(canvas);
    canvas.restore();
    _hud(canvas, s);
  }

  // --- the street ----------------------------------------------------------------

  void _street(Canvas c, BrawlLook k) {
    _rect(c, 0, 0, 180, 320, k.sky);
    _rect(c, 0, 80, 180, 40, k.glow, 0.35);
    _rect(c, 0, 104, 180, 60, k.glow, 0.45);
    for (var i = 0; i < 5; i++) {
      // Clouds, or stars at night.
      final x = (i * 67 - sim.camera * 0.12) % 220 - 24;
      final y = 26.0 + i * 29 % 50;
      if (k.sky < 2) {
        for (var n = 0; n < 5; n++) {
          _rect(c, x + n * 23 % 60, y + n * 17 % 40, 2, 2, 4, 0.7);
        }
      } else {
        _rect(c, x, y, 26, 6, 4, 0.45);
        _rect(c, x + 6, y - 5, 13, 6, 4, 0.45);
      }
    }
    for (var i = -1; i < 5; i++) {
      final x = i * 58 - (sim.camera * 0.2) % 58;
      _rect(c, x, 112, 44, 50, k.hills, 0.6);
      _rect(c, x + 8, 104, 26, 10, k.hills, 0.6);
    }
    for (var i = 0; i < 6; i++) {
      final at = (sim.camera * 0.45 / 74).floor() + i;
      final x = at * 74 - sim.camera * 0.45;
      if (at.isEven) {
        _put(c, k.big, x, _road + 2, scale: 5);
      } else {
        _put(c, k.small, x, _road + 2, scale: 4);
      }
    }
    _rect(c, 0, _road, 180, 160, k.road);
    _rect(c, 0, _road, 180, 4, k.curb);
    final off = sim.camera % 45;
    for (var i = 0; i < 5; i++) {
      _rect(c, i * 45 - off, 202, 20, 2, k.stripe, 0.6);
      _rect(c, i * 45 - off + 17, 174, 9, 2, k.stripe, 0.35);
      _rect(c, i * 45 - off + 5, 226, 12, 2, k.stripe, 0.35);
    }
    _rect(c, 0, 234, 180, 86, 1);
    _rect(c, 0, 234, 180, 3, k.curb);
  }

  void _under(Canvas c, BrawlLook k, StageLook s) {
    for (final t in sim.traps) {
      final y = kLaneY[t.lane];
      _rect(c, t.x - 11, y - 3, 22, 5, 0);
      _rect(c, t.x - 9, y - 2, 18, 3, 2);
      if (t.warns(sim.frame) && sim.frame % 12 < 7) _rect(c, t.x - 9, y - 2, 18, 3, 7);
      if (t.bites(sim.frame)) {
        final h = 16.0 + sim.frame ~/ 3 % 3 * 3;
        _rect(c, t.x - 9, y - h, 18, h, k.hot);
        _rect(c, t.x - 5, y - h - 5, 10, h + 3, 4, 0.8);
      }
    }
    final b = sim.fight;
    if (b == null) return;
    if (b.hotLane >= 0) {
      final y = kLaneY[b.hotLane];
      if (b.burning) {
        _rect(c, sim.camera, y - 14, 180, 18, k.hot);
        _rect(c, sim.camera, y - 9, 180, 8, 4, 0.8);
      } else if (sim.frame % 12 < 7) {
        _rect(c, sim.camera, y - 10, 180, 14, 5, 0.45);
      }
    }
    for (final p in b.patches) {
      final y = kLaneY[p.lane];
      if (!p.bites) {
        if (sim.frame % 12 < 7) _rect(c, p.from, y - 3, p.to - p.from, 5, 7, 0.5);
        continue;
      }
      for (var x = p.from; x < p.to; x += 10) {
        final h = 12.0 + (x ~/ 10 + sim.frame ~/ 4) % 3 * 3;
        _rect(c, x + 2, y - h, 6, h, k.hot);
        _rect(c, x + 4, y - h - 4, 2, h, 4, 0.8);
      }
    }
    for (final (x, lane, left) in b.falling) {
      final y = kLaneY[lane];
      final w = 24.0 - left * 0.25;
      _rect(c, x - w / 2, y - 3, w, 5, sim.frame % 8 < 5 ? 5 : 0, 0.6);
    }
    for (final (x, lane, _) in b.shocks) {
      for (final l in lane == 2 ? const [0, 1] : [lane]) {
        final y = kLaneY[l];
        _rect(c, x - 7, y - 11, 14, 13, k.hot);
        _rect(c, x - 3, y - 16, 6, 16, 4);
      }
    }
  }

  void _over(Canvas c, BrawlLook k) {
    for (final (x, lane, left) in sim.fight?.falling ?? const <(double, int, int)>[]) {
      _put(c, BrawlSprites.missiles[sim.world], x, kLaneY[lane] - left * 4.2, scale: 3);
    }
  }

  void _crate(Canvas c, Crate b) {
    _rect(c, b.x - 11, kLaneY[b.lane], 22, 2, 0, 0.35);
    _put(
      c,
      b.loot == Loot.meal || b.loot == Loot.apple ? BrawlSprites.barrel : BrawlSprites.crate,
      b.x,
      kLaneY[b.lane] + 1,
      scale: b.hp > 1 ? 2 : 1.8,
    );
  }

  void _drop(Canvas c, Drop d) {
    final y = kLaneY[d.lane] - math.max(0, 14 - d.age) * 1.2 - (sim.frame ~/ 16 % 2);
    switch (d.loot) {
      case Loot.apple:
        _put(c, BrawlSprites.apple, d.x, y, scale: 2);
      case Loot.meal:
        _put(c, BrawlSprites.meal, d.x, y, scale: 2);
      case Loot.page:
        _put(c, BrawlSprites.page, d.x, y, scale: 2);
      case Loot.weapon:
        _arm(c, d.arm, d.x - 12, y - 4, 1);
      case Loot.coins:
        break;
    }
  }

  void _missile(Canvas c, Missile m) {
    _rect(c, m.x - 5, kLaneY[m.lane], 10, 2, 0, 0.35);
    _put(c, BrawlSprites.missiles[sim.world], m.x, kLaneY[m.lane] - m.z, scale: 2);
  }

  // --- fighters ----------------------------------------------------------------------

  void _arm(Canvas c, Arm arm, double x, double y, int face) {
    void bar(double ox, double oy, double w, double h, int color) =>
        _rect(c, face > 0 ? x + ox : x - ox - w, y + oy, w, h, color);
    switch (arm) {
      case Arm.ladle:
        bar(0, -1, 18, 3, 3);
        bar(16, -5, 10, 9, 3);
        bar(18, -3, 6, 4, 2);
      case Arm.club:
        bar(0, -1, 10, 3, 15);
        bar(9, -4, 15, 9, 15);
        bar(12, -3, 8, 2, 14);
      case Arm.lance:
        bar(-6, -1, 40, 3, 14);
        bar(4, -3, 4, 7, 5);
        bar(32, -2, 6, 5, 4);
    }
  }

  /// Draws a fighter with its feet at ([x], [y]).
  void _fighter(
    Canvas c,
    FighterLook l,
    double x,
    double y,
    int face,
    Pose p, {
    Arm? arm,
    bool lying = false,
    double shadowY = 0,
  }) {
    final u = l.unit;
    _rect(c, x - 6 * u, shadowY - 1, 12 * u, 3, 0, 0.35);
    c.save();
    if (lying) {
      // On its back: turned by a quarter.
      c
        ..translate(x.roundToDouble(), (y - 4 * u).roundToDouble())
        ..rotate(-face * math.pi / 2)
        ..translate(-x.roundToDouble(), -(y - 9 * u).roundToDouble());
    }
    void part(double ox, double oy, double w, double h, int color) =>
        _rect(c, face > 0 ? x + ox * u : x - (ox + w) * u, y + oy * u, w * u, h * u, color);
    void limb((double, double) from, (double, double) to, int color) {
      for (var i = 0; i < 4; i++) {
        final f = i / 4;
        part(from.$1 + (to.$1 - from.$1) * f - 1, from.$2 + (to.$2 - from.$2) * f - 1, 2.5, 2.5, color);
      }
    }

    final d = p.duck;
    final lean = p.lean;
    // The arm behind, the legs, the body, the head, the arm in front.
    limb((-2 + lean, -10 + d), p.back, l.sleeve);
    part(p.back.$1 - 1.5, p.back.$2 - 1.5, 3, 3, l.hand);
    for (final (lx, up) in [(p.legs.$1, p.lift.$1), (p.legs.$2, p.lift.$2)]) {
      part(lx * 0.5 - 1.5, -6 + d, 3, 3, l.leg);
      part(lx - 1.5, -4 + d * 0.5 - up, 3, 3, l.leg);
      part(lx - 1.5, -2 - up, 4, 2, l.boot);
    }
    final bx = x + lean * face * u;
    SpriteAtlas.instance.draw(
      c,
      l.torso,
      (bx - 4 * u).roundToDouble(),
      (y + (-12.5 + d) * u).roundToDouble(),
      scale: u,
    );
    final head = l.head.of(left: face < 0);
    SpriteAtlas.instance.draw(
      c,
      head,
      (bx + lean * face * u * 0.5 - head.spriteWidth * u / 2).roundToDouble(),
      (y + (-11.5 + d) * u - head.spriteHeight * u).roundToDouble(),
      scale: u,
    );
    if (arm != null) _arm(c, arm, x + p.front.$1 * u * face, y + p.front.$2 * u, face);
    limb((2 + lean, -10 + d), p.front, l.sleeve);
    part(p.front.$1 - 1.5, p.front.$2 - 1.5, 3.5, 3.5, l.hand);
    c.restore();
  }

  Pose _heroPose() {
    final t = sim.timer;
    switch (sim.move) {
      case Move.light:
        final out = t < 10;
        if (sim.combo == 2) {
          return Pose(legs: (-3, 6), lift: (0, out ? 6 : 1), front: const (2, -11), back: const (-5, -10), lean: -1);
        }
        return sim.combo == 0
            ? Pose(front: (out ? 12 : 7, -10), back: const (1, -10), lean: out ? 1 : 0)
            : Pose(front: const (3, -10), back: (out ? 12 : 4, -9), lean: out ? 1.5 : 0);
      case Move.heavy:
        if (t < 14) return const Pose(front: (-6, -16), back: (-3, -9), lean: -1.5, duck: 1);
        if (t < 22) return const Pose(legs: (-4, 5), front: (13, -8), back: (-2, -9), lean: 2);
        return const Pose(legs: (-3, 4), front: (9, -4), back: (-2, -8), lean: 1, duck: 1);
      case Move.airKick:
        return const Pose(legs: (8, 1), lift: (4, 3), front: (2, -12), back: (-6, -12), lean: -1);
      case Move.special:
        return const Pose(front: (11, -9), back: (-11, -9), legs: (-3, 3));
      case Move.hold:
        return Pose(front: const (7, -11), back: const (6, -9), lift: (0, t % 90 < 8 ? 3 : 0));
      case Move.hurt:
        return const Pose(front: (3, -14), back: (-6, -13), lean: -2);
      case Move.free:
        if (sim.z > 0) return const Pose(legs: (-3, 3), lift: (2, 4), front: (5, -13), back: (-5, -13));
        return sim.walked == _stood ? Pose.ready : Pose.walk(sim.walked);
    }
  }

  int _stood = 0;

  void _hero(Canvas c) {
    final pose = _heroPose();
    _stood = sim.walked;
    if (sim.safeSteps > 0 && sim.move != Move.special && sim.frame % 8 < 3) return;
    final spin = sim.move == Move.special && (sim.timer ~/ 5).isOdd;
    final l = BrawlSprites.heroes[sim.hero];
    _fighter(
      c,
      l,
      sim.x,
      sim.y - sim.z,
      spin ? -sim.face : sim.face,
      pose,
      arm: sim.move == Move.airKick ? null : sim.arm,
      shadowY: sim.y,
    );
    if (sim.move == Move.special) {
      for (var i = 0; i < 10; i++) {
        final a = sim.timer * 0.4 + i * 0.63;
        _rect(c, sim.x + math.cos(a) * 40 - 2, sim.y - 18 + math.sin(a) * 12, 5, 3, i.isEven ? 7 : 4);
      }
    }
  }

  void _bruiser(Canvas c, Bruiser f) {
    final l = BrawlSprites.foes[sim.world][f.type];
    final t = f.timer;
    final pose = switch (f.state) {
      FoeState.walk => f.wait > 0 && f.walked == 0 ? Pose.ready : Pose.walk(f.walked),
      FoeState.windup => switch (f.kind) {
        BruiserKind.runner => const Pose(front: (6, -8), back: (-5, -7), lean: 2, duck: 1.5),
        BruiserKind.leaper => const Pose(front: (3, -5), back: (-3, -5), duck: 3),
        _ => const Pose(front: (-5, -15), back: (2, -9), lean: -1.5),
      },
      FoeState.strike => switch (f.kind) {
        BruiserKind.runner => Pose.walk(t * 3),
        BruiserKind.leaper => const Pose(legs: (-3, 4), lift: (3, 3), front: (6, -13), back: (-6, -13)),
        _ => const Pose(legs: (-3, 4), front: (12, -9), back: (0, -9), lean: 1.5),
      },
      FoeState.recover => const Pose(front: (6, -5), back: (-3, -6), duck: 1),
      FoeState.dazed || FoeState.held => const Pose(front: (3, -4), back: (-3, -4), lean: -1.5, duck: 1),
      FoeState.down || FoeState.thrown => const Pose(legs: (-3, 3), front: (5, -13), back: (-5, -13)),
    };
    final shake = f.state == FoeState.windup ? (t % 4 < 2 ? -1.0 : 1.0) : (f.flash > 0 ? 1.0 : 0.0);
    if (f.flash > 0 && f.flash.isEven) {
      _rect(c, f.x - 12, f.y - f.z - 34, 24, 3, 4, 0.8);
    }
    _fighter(
      c,
      l,
      f.x + shake,
      f.y - f.z,
      f.face,
      pose,
      arm: f.kind == BruiserKind.lancer ? Arm.lance : null,
      lying: f.state == FoeState.down || f.state == FoeState.thrown,
      shadowY: f.y,
    );
    final top = f.y - f.z - 22 * l.unit;
    if (f.kind == BruiserKind.guard && f.state != FoeState.down && f.state != FoeState.thrown) {
      final sx = f.x + f.face * 11 - 5;
      _rect(c, sx - 1, f.y - f.z - 28, 11, 20, 0);
      _rect(c, sx, f.y - f.z - 27, 9, 18, 7);
      _rect(c, sx + 2, f.y - f.z - 23, 5, 9, 15);
    }
    if (f.state == FoeState.windup) _bang(c, f.x, top - 6);
    if (f.state == FoeState.dazed) {
      for (var i = 0; i < 2; i++) {
        final a = t / 5 + i * math.pi;
        _rect(c, f.x + math.cos(a) * 10, top + math.sin(a) * 3, 3, 3, 7);
      }
    }
    if (f.state != FoeState.down && f.hp < f.rules.hp) {
      _rect(c, f.x - 9, f.y + 3, 18, 3, 0);
      _rect(c, f.x - 8, f.y + 4, (16 * f.hp / (f.rules.hp * (1 + sim.world * 0.1))).clamp(1, 16), 1, 8);
    }
  }

  void _bang(Canvas c, double x, double y) {
    _rect(c, x - 3, y - 4, 6, 13, 0);
    _rect(c, x - 2, y - 3, 4, 7, 7);
    _rect(c, x - 2, y + 5, 4, 3, 7);
  }

  void _boss(Canvas c, BrawlBoss b) {
    if (b.flash > 4) return;
    final l = BrawlSprites.bosses[b.world];
    final t = b.timer;
    final pose = switch (b.mode) {
      BrawlMode.enter || BrawlMode.wait => Pose.walk(b.walked),
      BrawlMode.tell => switch (b.attack) {
        BrawlAttack.charge || BrawlAttack.leap => const Pose(front: (6, -7), back: (-5, -6), lean: 2, duck: 2),
        BrawlAttack.call ||
        BrawlAttack.rain ||
        BrawlAttack.broadside ||
        BrawlAttack.juggle => const Pose(front: (5, -17), back: (-5, -17)),
        _ => const Pose(front: (-6, -16), back: (2, -9), lean: -1.5),
      },
      BrawlMode.act => switch (b.attack) {
        BrawlAttack.charge => Pose.walk(b.walked),
        BrawlAttack.whirl => const Pose(front: (11, -9), back: (-11, -9)),
        BrawlAttack.leap when b.z > 0 => const Pose(lift: (3, 3), front: (6, -14), back: (-6, -14)),
        BrawlAttack.call ||
        BrawlAttack.rain ||
        BrawlAttack.broadside ||
        BrawlAttack.juggle => Pose(front: (5, (t ~/ 8).isEven ? -17 : -14), back: (-5, (t ~/ 8).isEven ? -14 : -17)),
        _ => const Pose(legs: (-4, 5), front: (12, -5), back: (0, -8), lean: 2, duck: 1),
      },
      BrawlMode.open => Pose(front: const (4, -4), back: const (-4, -4), lean: (t ~/ 12).isEven ? -1 : 0, duck: 2),
      BrawlMode.beaten => const Pose(front: (5, -13), back: (-5, -13)),
    };
    final shake = b.mode == BrawlMode.tell ? (t % 4 < 2 ? -1.0 : 1.0) : 0.0;
    _fighter(c, l, b.x + shake, b.y - b.z, b.face, pose, lying: b.mode == BrawlMode.beaten, shadowY: b.y);
    final top = b.y - b.z - 68;
    if (b.mode == BrawlMode.tell) _bang(c, b.x, top - 4);
    if (b.weak) {
      for (var i = 0; i < 3; i++) {
        final a = t / 7 + i * 2.1;
        _rect(c, b.x + math.cos(a) * 16, top + 4 + math.sin(a) * 4, 4, 4, 7);
      }
    }
  }

  void _hud(Canvas c, StageLook s) {
    _rect(c, 0, 0, 180, sim.boss == null ? 13 : 32, 0, 0.6);
    hud.paint(c, sim);
    Mirror.whole(c, () => _corner(c));
    if (sim.goSteps > 0 && sim.goSteps % 30 > 10) {
      for (var i = 0; i < 9; i++) {
        final h = i < 5 ? 6.0 : (9 - i) * 5.0;
        _rect(c, 146 + i * 3.0, 78 - h / 2, 3, h, 7);
      }
    }
  }

  /// The parts that stay where they are in a mirrored stage.
  void _corner(Canvas c) {
    if (sim.petraKnown && sim.fight == null) {
      _rect(c, 3, 18, 26, 22, 0, 0.7);
      _put(c, BrawlSprites.heroes[sim.hero].head.right, 16, 39, scale: 2);
    }
    if (sim.arm != null) TinyDigits.draw(c, 'x${sim.armUses}', 84, 4, pc(P.white));
    if (sim.survival) TinyDigits.draw(c, '${sim.score}', 150, 4, pc(P.white));
  }
}
