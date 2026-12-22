import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_boss.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_map.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sim.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sprites.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/ghost.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_hud.dart';
import 'package:pocket_pixels/games/adventure/shared/tile_world.dart';

/// Palette indices of a world.
class QuestLook {
  const QuestLook({
    required this.sky,
    required this.glow,
    required this.far,
    required this.near,
    required this.top,
    required this.topLight,
    required this.earth,
    required this.earthDark,
    required this.brick,
    required this.liquid,
  });

  final int sky;
  final int glow;
  final int far;
  final int near;
  final int top;
  final int topLight;
  final int earth;
  final int earthDark;
  final int brick;
  final int liquid;
}

const List<QuestLook> kLooks = [
  QuestLook(sky: 11, glow: 4, far: 10, near: 9, top: 9, topLight: 8, earth: 15, earthDark: 2, brick: 6, liquid: 11),
  QuestLook(sky: 0, glow: 12, far: 1, near: 2, top: 12, topLight: 13, earth: 2, earthDark: 1, brick: 11, liquid: 10),
  QuestLook(sky: 6, glow: 7, far: 15, near: 14, top: 7, topLight: 4, earth: 14, earthDark: 15, brick: 15, liquid: 6),
  QuestLook(sky: 11, glow: 12, far: 3, near: 4, top: 4, topLight: 4, earth: 3, earthDark: 2, brick: 11, liquid: 10),
  QuestLook(sky: 13, glow: 14, far: 12, near: 4, top: 3, topLight: 4, earth: 2, earthDark: 1, brick: 6, liquid: 4),
  QuestLook(sky: 0, glow: 5, far: 1, near: 1, top: 5, topLight: 13, earth: 2, earthDark: 0, brick: 12, liquid: 1),
  // The Blank Page.
  QuestLook(sky: 4, glow: 14, far: 14, near: 3, top: 1, topLight: 2, earth: 3, earthDark: 2, brick: 14, liquid: 1),
];

class QuestArtist extends StageArtist {
  QuestArtist(this.sim) {
    camera.snap(sim.body.cx, 0, sim.map.pixelWidth, 1);
  }

  final QuestSim sim;
  final StageCamera camera = StageCamera(180, 1);
  final StageHud hud = StageHud(secret: QuestSprites.miniStar, secretGone: QuestSprites.miniStarGone);
  static final Paint _p = pixelPaint();

  /// Screen height of the map's first row; the earth goes on below the pad.
  static const double top = 34;
  int _seenFrame = -1;

  int get look => sim.stage.isPost && sim.stage.mode!.id == 'blank' ? 6 : sim.world;

  @override
  void paint(Canvas canvas, StageLook s) {
    final k = kLooks[look];
    final w = sim.map.pixelWidth;
    if (_seenFrame != sim.frame) {
      final steps = (sim.frame - _seenFrame).clamp(1, 4);
      _seenFrame = sim.frame;
      for (var i = 0; i < steps; i++) {
        if (sim.fight != null) {
          camera.x += (sim.arenaX - camera.x) * 0.12;
        } else {
          final ahead = sim.body.vx.abs() > 20 ? (sim.hero.left ? -34.0 : 34.0) : 0.0;
          camera.follow(sim.body.cx, 0, w, 1, lookX: ahead, ease: 0.16);
        }
      }
    }
    final cam = camera.x.roundToDouble();
    _sky(canvas, k, cam, s);
    canvas
      ..save()
      ..translate(-cam, top);
    _tiles(canvas, k, cam, s);
    _things(canvas, k, s);
    s.fx.paint(canvas);
    canvas.restore();
    if (sim.run.options.containsKey('dark')) _night(canvas, cam);
    if (sim.fight == null) Mirror.whole(canvas, () => _counter(canvas));
    hud.paint(canvas, sim);
  }

  void _rect(Canvas c, double x, double y, double w, double h, int color) {
    _p.color = pc(color);
    c.drawRect(Rect.fromLTWH(x, y, w, h), _p);
  }

  void _mix(Canvas c, double x, double y, double w, double h, int a, int b, double t) {
    _p.color = Color.lerp(pc(a), pc(b), t)!;
    c.drawRect(Rect.fromLTWH(x, y, w, h), _p);
  }

  // --- backdrop --------------------------------------------------------------

  void _sky(Canvas c, QuestLook k, double cam, StageLook s) {
    _rect(c, 0, 0, 180, 320, k.sky);
    for (var i = 0; i < 6; i++) {
      _mix(c, 0, 90.0 + i * 24, 180, 24, k.sky, k.glow, 0.09 * (i + 1));
    }
    // Far shapes drift slowly, near ones faster.
    for (var layer = 0; layer < 2; layer++) {
      final shift = cam * (layer == 0 ? 0.18 : 0.4);
      final base = layer == 0 ? 176.0 : 206.0;
      _p.color = Color.lerp(pc(layer == 0 ? k.far : k.near), pc(k.sky), layer == 0 ? 0.45 : 0.3)!;
      for (var x = -(shift % 4); x < 180; x += 4) {
        final h = _shape(((x + shift) / 4).round(), layer).roundToDouble();
        c.drawRect(Rect.fromLTWH(x.floorToDouble(), base - h, 5, 320 - base + h), _p);
      }
    }
    switch (look) {
      case 0 || 3 || 4:
        for (var i = 0; i < 5; i++) {
          final x = (i * 71 - cam * 0.1 - (s.reduceMotion ? 0 : s.time * 3)) % 230 - 40;
          SpriteAtlas.instance.draw(
            c,
            QuestSprites.cloud,
            x.roundToDouble(),
            50.0 + (i * 37) % 70,
            scale: i.isEven ? 2 : 3,
          );
        }
      case 1 || 5:
        for (var i = 0; i < 26; i++) {
          final x = (i * i * 29 + i * 53 - cam * 0.12) % 190 - 5;
          _rect(c, x.roundToDouble(), 40.0 + (i * i * 17 + i * 31) % 110, 1, 1, i % 3 == 0 ? k.glow : 3);
        }
      case 2:
        _rect(c, 126, 58, 22, 26, 7);
        _rect(c, 124, 60, 26, 22, 7);
    }
  }

  /// Silhouette height of a world's backdrop at column [i].
  double _shape(int i, int layer) {
    final o = layer * 17;
    switch (look) {
      case 1: // stalagmites
        return 20 + ((i + o) * 13 % 11 < 3 ? 26 : 8) + ((i + o) % 9 - 4).abs() * 3.0;
      case 2: // pyramids and dunes
        return layer == 0 ? math.max(6, 58 - ((i % 46) - 23).abs() * 3.0) : 16 + math.sin(i / 9) * 9;
      case 3: // peaks
        return 22 + (layer == 0 ? 62 : 34) * (1 - (((i + o) % 24) - 12).abs() / 12);
      case 4: // towers
        return (i + o) % 21 < 8 ? 40 + ((i + o) ~/ 21 * 29) % 40 : 8;
      case 5: // battlements
        return 34 + ((i + o) % 4 < 2 ? 6 : 0) + ((i + o) % 28 < 9 ? 30 : 0);
      case 6: // sketched lines
        return (i + o) % 13 == 0 ? 60 : 10;
      default: // hills
        return 26 + math.sin((i + o) / 8) * 14 + math.sin((i + o) / 3.7) * 4;
    }
  }

  // --- tiles -----------------------------------------------------------------

  void _tiles(Canvas c, QuestLook k, double cam, StageLook s) {
    final map = sim.map;
    final x0 = (cam / kTile).floor();
    for (var x = x0; x <= x0 + 15; x++) {
      if (x < 0 || x >= map.width) continue;
      final px = x * kTile;
      for (var y = 0; y < QuestMap.height; y++) {
        final g = map.at(x, y);
        if (g == '.') continue;
        final bump = sim.bumped[(x, y)];
        final lift = bump != null && sim.frame - bump < 10 ? -3.0 : 0.0;
        _tile(c, k, g, x, y, px, y * kTile + lift, s);
      }
      // Below the map the earth goes on under the pad.
      final low = map.at(x, QuestMap.height - 1);
      if (low == '#' || low == 'q') {
        _rect(c, px, QuestMap.height * kTile, kTile, 90, low == 'q' ? 14 : k.earth);
        if ((x * 7) % 5 < 2) _rect(c, px + 3, QuestMap.height * kTile + 8 + (x * 13) % 40, 4, 3, k.earthDark);
      } else {
        // Pits get darker towards the bottom.
        for (var i = 0; i < 4; i++) {
          _p.color = pc(P.navy).withValues(alpha: 0.18);
          c.drawRect(Rect.fromLTWH(px, (QuestMap.height - 2) * kTile + 6 + i * 14, kTile, 200), _p);
        }
      }
    }
  }

  void _tile(Canvas c, QuestLook k, String g, int x, int y, double px, double py, StageLook s) {
    final map = sim.map;
    final time = s.reduceMotion ? 0.0 : s.time;
    switch (g) {
      case '#' || 'i' || 'x':
        // A secret wall opens up while the hero is inside.
        if (g == 'x') {
          final near = (sim.body.cx - px - 6).abs() < 26 && (sim.body.cy - py - 6).abs() < 40;
          if (near) {
            _mix(c, px, py, kTile, kTile, k.earth, k.sky, 0.75);
            return;
          }
        }
        _rect(c, px, py, kTile, kTile, g == 'i' ? 10 : k.earth);
        final open = map.at(x, y - 1);
        if (open != '#' && open != 'x' && open != 'i' && y > 0) {
          _rect(c, px, py, kTile, 4, g == 'i' ? 4 : k.top);
          _rect(c, px, py, kTile, 1, k.topLight);
          if (g != 'i') {
            for (var i = 0; i < 3; i++) {
              _rect(c, px + i * 4 + (x % 2), py + 4, 2, 1.0 + (x * 5 + i) % 3, k.top);
            }
          }
        } else {
          final n = (x * 31 + y * 17) % 11;
          if (n < 4) _rect(c, px + 2 + n, py + 3 + n % 3, 4, 2, k.earthDark);
          if (n > 8) _rect(c, px + 6, py + 7, 2, 2, k.earthDark);
        }
      case 'X':
        _rect(c, px, py, kTile, kTile, 2);
        _rect(c, px + 1, py + 1, 10, 10, 3);
        _rect(c, px + 3, py + 3, 6, 6, 2);
      case 'B':
        _rect(c, px, py, kTile, kTile, 1);
        for (final (bx, by, bw) in const [(0.0, 0.0, 7.0), (8.0, 0.0, 4.0), (0.0, 6.0, 3.0), (4.0, 6.0, 8.0)]) {
          _rect(c, px + bx, py + by, bw, 5, k.brick);
          _mix(c, px + bx, py + by, bw, 1, k.brick, 4, 0.5);
        }
      case '?' || 'P':
        final glow = (time * 3).floor() % 4 == 0;
        _rect(c, px, py, kTile, kTile, 1);
        _rect(c, px + 1, py + 1, 10, 10, g == 'P' ? 13 : 7);
        _rect(c, px + 1, py + 1, 10, 1, 4);
        final mark = glow ? 4 : 1;
        if (g == 'P') {
          _rect(c, px + 5, py + 3, 2, 6, mark);
          _rect(c, px + 3, py + 5, 6, 2, mark);
        } else {
          // The question mark stays readable in a mirrored stage.
          Mirror.upright(c, px, kTile, () {
            _rect(c, px + 4, py + 3, 4, 2, mark);
            _rect(c, px + 6, py + 4, 2, 2, mark);
            _rect(c, px + 5, py + 6, 2, 1, mark);
            _rect(c, px + 5, py + 8, 2, 1, mark);
          });
        }
      case 'U':
        _rect(c, px, py, kTile, kTile, 1);
        _rect(c, px + 1, py + 1, 10, 10, 2);
      case '=':
        _rect(c, px, py, kTile, 5, 15);
        _rect(c, px, py, kTile, 2, 14);
        if (x.isEven) _rect(c, px + 5, py + 5, 2, 4, 15);
      case 'c':
        final left = sim.crumbling[(x, y)];
        if (left != null && left < 0) return;
        final shiver = left != null && sim.frame.isEven ? 1.0 : 0.0;
        for (final (bx, bw) in const [(0.0, 5.0), (6.0, 5.0)]) {
          _rect(c, px + bx + shiver, py, bw, 6, k.earth);
          _rect(c, px + bx + shiver, py, bw, 2, k.topLight);
        }
      case 'b' || 'd':
        final phase = sim.blinkPhase(g);
        final on = phase < QuestSim.blinkOn;
        final color = g == 'b' ? 10 : 13;
        if (!on) {
          _p.color = pc(color).withValues(alpha: 0.35);
          strokeRectPx(c, Rect.fromLTWH(px, py, kTile, 6), _p);
          return;
        }
        if (phase > QuestSim.blinkOn - 36 && phase % 8 < 4) return;
        _rect(c, px, py, kTile, 6, color);
        _rect(c, px, py, kTile, 1, 4);
      case '^':
        _rect(c, px, py + 10, kTile, 2, 2);
        for (var i = 0; i < 2; i++) {
          _rect(c, px + 1 + i * 6, py + 7, 4, 3, 3);
          _rect(c, px + 2 + i * 6, py + 4, 2, 3, 4);
        }
      case '~' || 'q':
        final wave = ((time * 2).floor() + x).isEven ? 1.0 : 0.0;
        _rect(c, px, py + (map.at(x, y - 1) == g ? 0 : 2), kTile, kTile, g == 'q' ? 14 : k.liquid);
        if (map.at(x, y - 1) != g) _rect(c, px + 2 + wave * 3, py + 3, 5, 1, g == 'q' ? 15 : 4);
        _rect(c, px + 7 - wave * 3, py + 8, 3, 1, 15);
      case 'u':
        final rise = (time * 40) % kTile;
        _p.color = pc(4).withValues(alpha: 0.4);
        for (var i = 0; i < 3; i++) {
          c.drawRect(Rect.fromLTWH(px + 1 + i * 4, py + (i * 5 + kTile - rise) % kTile, 1, 5), _p);
        }
      case 'S':
        SpriteAtlas.instance.draw(c, QuestSprites.spring, px, py + 6);
      case 'o':
        final thin = (time * 5 + x * 0.3).floor() % 4 == 0;
        SpriteAtlas.instance.draw(c, thin ? QuestSprites.coinThin : QuestSprites.coin, px + 3, py + 2);
      case '*':
        final bob = (time * 3).floor().isEven ? 0.0 : -1.0;
        final i = sim.stars.indexOf((x, y));
        final known = sim.run.found >> i & 1 == 1;
        _p.color = pc(4).withValues(alpha: known ? 0.4 : 1);
        SpriteAtlas.instance.draw(c, QuestSprites.starCoin, px + 1, py + 1 + bob, paint: known ? _p : null);
        _p.color = pc(4);
      case 'C':
        final on = sim.checkX >= x * kTile;
        SpriteAtlas.instance.draw(c, on ? QuestSprites.signOn : QuestSprites.sign, px + 3, py - 8, scale: 2);
      case 'G':
        final ring = sim.bellRung >= 0;
        _rect(c, px - 8, py - 20, 28, 3, 15);
        _rect(c, px - 8, py - 17, 3, 65, 15);
        _rect(c, px + 17, py - 17, 3, 65, 15);
        _rect(c, px + 5, py + 6, 2, 34, 14);
        final sway = ring ? ((sim.bellRung ~/ 5).isEven ? -2.0 : 2.0) : 0.0;
        SpriteAtlas.instance.draw(c, QuestSprites.bell, px + sway, py - 15, scale: 1.5);
    }
  }

  // --- things ----------------------------------------------------------------

  void _things(Canvas c, QuestLook k, StageLook s) {
    final atlas = SpriteAtlas.instance;
    final f = sim.frame;
    for (final m in sim.movers) {
      final x = m.x.roundToDouble();
      final y = m.y.roundToDouble();
      _rect(c, x, y, Mover.width, 7, 1);
      _rect(c, x + 1, y + 1, Mover.width - 2, 4, k.brick);
      _rect(c, x + 1, y, Mover.width - 2, 1, 4);
      _rect(c, x + 5, y + 2, 2, 2, 1);
      _rect(c, x + Mover.width - 7, y + 2, 2, 2, 1);
    }
    for (final it in sim.items) {
      atlas.draw(
        c,
        sim.power == QuestPower.small ? QuestSprites.apple : QuestSprites.bloom,
        it.body.x.roundToDouble(),
        it.body.y.roundToDouble(),
      );
    }
    for (final foe in sim.foes) {
      if (foe.gone || (foe.body.cx - camera.x - 90).abs() > 110) continue;
      _foe(c, foe);
    }
    final boss = sim.fight;
    if (boss != null) _boss(c, boss, s);
    if (s.ghost case final ghost?) _ghost(c, ghost);
    _hero(c, f);
    for (final shot in sim.shots) {
      if (shot.friendly) {
        atlas.draw(c, QuestSprites.spark, (shot.x - 3).roundToDouble(), (shot.y - 3).roundToDouble());
      } else {
        final r = shot.size / 2;
        _rect(c, (shot.x - r - 1).roundToDouble(), (shot.y - r).roundToDouble(), shot.size + 2, shot.size, 1);
        _rect(c, (shot.x - r).roundToDouble(), (shot.y - r - 1).roundToDouble(), shot.size, shot.size + 2, 1);
        _rect(c, (shot.x - r).roundToDouble(), (shot.y - r).roundToDouble(), shot.size, shot.size, _shotColor);
        _rect(c, (shot.x - r + 1).roundToDouble(), (shot.y - r + 1).roundToDouble(), 2, 2, 4);
      }
    }
  }

  int get _shotColor => const [13, 10, 14, 11, 6, 12][sim.world];

  void _foe(Canvas c, Foe foe) {
    final sprite = QuestSprites.foes[sim.world][foe.type].of(left: foe.dir < 0);
    final b = foe.body;
    var x = b.cx - sprite.spriteWidth / 2;
    var y = b.bottom - sprite.spriteHeight;
    final beat = (foe.timer ~/ 9).isEven;
    if (foe.warning && foe.kind != FoeKind.pop && foe.kind != FoeKind.ghost) {
      x += foe.timer % 4 < 2 ? -1 : 1;
      _bang(c, b.cx, y - 10);
    } else if (foe.kind == FoeKind.walk || foe.kind == FoeKind.roll || foe.kind == FoeKind.fly) {
      y += beat ? 0 : -1;
    }
    if (foe.kind == FoeKind.pop) {
      // Comes out of the ground.
      final up = foe.mode == 0 ? 0.0 : (foe.mode == 1 ? 3.0 : sprite.spriteHeight.toDouble());
      c
        ..save()
        ..clipRect(Rect.fromLTWH(x - 2, b.bottom - 30, 20, 30));
      SpriteAtlas.instance.draw(c, sprite, x.roundToDouble(), (b.bottom - up).roundToDouble());
      c.restore();
      _rect(c, (b.cx - 6).roundToDouble(), b.bottom - 1, 12, 2, 15);
      return;
    }
    SpriteAtlas.instance.draw(c, sprite, x.roundToDouble(), y.roundToDouble());
    if (foe.kind == FoeKind.roll && foe.mode == 3) {
      SpriteAtlas.instance.draw(c, QuestSprites.dizzy, b.cx - 1, y - 5);
    }
  }

  /// The warning mark.
  void _bang(Canvas c, double x, double y) {
    _rect(c, (x - 2).roundToDouble(), y.roundToDouble() - 1, 4, 10, 1);
    _rect(c, (x - 1).roundToDouble(), y.roundToDouble(), 2, 5, 7);
    _rect(c, (x - 1).roundToDouble(), y.roundToDouble() + 6, 2, 2, 7);
  }

  void _hero(Canvas c, int f) {
    if (sim.safe && f % 8 < 3 && sim.bellRung < 0) return;
    _dot(c, sim.body.cx, sim.body.bottom, sim.heroPose);
  }

  /// Dot in the picture [pose], with the feet at a place.
  void _dot(Canvas c, double cx, double feet, int pose, [Paint? paint]) {
    final left = pose.isOdd;
    final sprite = QuestSprites.hero[pose ~/ 8 % 3][pose ~/ 2 % 4].of(left: left);
    SpriteAtlas.instance.draw(
      c,
      sprite,
      (cx - 6 + (left ? 1 : -1)).roundToDouble(),
      (feet - sprite.spriteHeight).roundToDouble(),
      paint: paint,
    );
  }

  /// The best run of a time trial, see-through.
  void _ghost(Canvas c, GhostPose g) {
    _p.color = pc(4).withValues(alpha: 0.4);
    _dot(c, g.x, g.y, g.pose, _p);
  }

  /// Night in a challenge room: only a round of light about the hero.
  void _night(Canvas c, double cam) {
    const reach = 52.0;
    final x = (sim.body.cx - cam).roundToDouble();
    final y = (sim.body.cy + top).roundToDouble();
    for (var row = 0.0; row < 320; row += 4) {
      final up = (row + 2 - y).abs();
      final half = up >= reach ? 0.0 : (math.sqrt(reach * reach - up * up) / 4).round() * 4.0;
      _p.color = pc(0).withValues(alpha: 0.94);
      c
        ..drawRect(Rect.fromLTRB(0, row, math.max(0, x - half), row + 4), _p)
        ..drawRect(Rect.fromLTRB(math.min(180, x + half), row, 180, row + 4), _p);
    }
  }

  void _boss(Canvas c, QuestBoss b, StageLook s) {
    final sprite = QuestSprites.bosses[b.world];
    const floor = QuestSim.floorY;
    for (final m in b.marks) {
      if (sim.frame % 10 < 6) {
        _rect(c, m - 5, floor - 2, 10, 2, 5);
        _rect(c, m - 1, floor - 9, 2, 5, 7);
      }
    }
    for (final (x, _) in b.waves) {
      _rect(c, (x - 4).roundToDouble(), floor - 4, 8, 4, _shotColor);
      _rect(c, (x - 2).roundToDouble(), floor - 9, 4, 5, 4);
    }
    if (b.rayAhead && sim.frame % 8 < 5) {
      _rect(c, b.left, b.rayTop + b.rayHeight / 2, b.right - b.left, 1, 5);
    }
    if (b.rayOn) {
      _rect(c, b.left, b.rayTop, b.right - b.left, b.rayHeight, _shotColor);
      _rect(c, b.left, b.rayTop + 2, b.right - b.left, b.rayHeight - 4, 4);
    }
    if (b.wind != 0) {
      for (var i = 0; i < 9; i++) {
        _rect(c, b.left + (i * 47 - sim.frame * 4.0) % 168, floor - 90 + i * 10, 14, 1, 4);
      }
    }
    if (b.hidden) return;
    final telling = b.mode == BossMode.tell;
    final squash = telling ? (b.timer ~/ 5).isEven : b.weak;
    var x = b.x - sprite.spriteWidth / 2;
    if (telling || b.mode == BossMode.beaten) x += b.timer % 4 < 2 ? -1 : 1;
    if (b.flash) return;
    final y = b.y - sprite.spriteHeight + (squash ? 2 : 0) + 1;
    c
      ..save()
      ..clipRect(Rect.fromLTWH(b.left - 12, -60, 200, floor + 60));
    SpriteAtlas.instance.draw(c, sprite, x.roundToDouble(), y.roundToDouble());
    c.restore();
    if (telling) _bang(c, b.x, y - 14);
    if (b.weak) {
      // Three stars circle a dizzy boss: now is the time.
      for (var i = 0; i < 3; i++) {
        final a = s.time * 5 + i * 2.1;
        SpriteAtlas.instance.draw(
          c,
          QuestSprites.dizzy,
          (b.x - 1 + math.cos(a) * 13).roundToDouble(),
          (y - 5 + math.sin(a) * 3).roundToDouble(),
        );
      }
    }
  }

  void _counter(Canvas c) {
    SpriteAtlas.instance.draw(c, QuestSprites.coin, 3, 13);
    final n = '${sim.coins}';
    TinyDigits.draw(c, n, 12 + TinyDigits.width(n) / 2, 15, pc(4));
  }
}
