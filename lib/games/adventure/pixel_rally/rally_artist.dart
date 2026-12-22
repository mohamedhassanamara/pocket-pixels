import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_car.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_champion.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sim.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sprites.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_track.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_hud.dart';

/// Colours of a cup.
class RallyLook {
  const RallyLook(this.ground, this.dot, this.verge, this.road, this.curb, this.line, this.decor);

  final int ground;
  final int dot;
  final int verge;
  final int road;
  final int curb;
  final int line;
  final Sprite decor;
}

const List<RallyLook> kRallyLooks = [
  RallyLook(9, 8, 8, 2, 5, 4, RallySprites.tree),
  RallyLook(11, 10, 14, 3, 5, 4, RallySprites.parasol),
  RallyLook(15, 6, 6, 1, 7, 14, RallySprites.cactus),
  RallyLook(10, 4, 4, 11, 5, 4, RallySprites.pine),
  RallyLook(0, 2, 1, 2, 13, 7, RallySprites.roof),
  RallyLook(11, 10, 4, 12, 7, 4, RallySprites.cloud),
];

/// Pictures of one piece of road, ready to stroke.
class _Piece {
  _Piece(RallyTrack t, int i) {
    final from = t.starts[i];
    final to = i + 1 < t.starts.length ? t.starts[i + 1] : t.length;
    middle = Offset(t.point((from + to) ~/ 2).x, t.point((from + to) ~/ 2).y);
    // One point more on both ends hides the seams.
    final a = t.point(from - 1);
    road.moveTo(a.x, a.y);
    for (var k = from; k <= to + 1; k++) {
      final p = t.point(k);
      road.lineTo(p.x, p.y);
    }
    for (var k = from; k < to; k++) {
      final p = t.point(k);
      final q = t.point(k + 1);
      if (p.bend != 0 && k.isEven) {
        for (final s in const [-kRoad - 1.5, kRoad + 1.5]) {
          final (px, py) = p.beside(s);
          final (qx, qy) = q.beside(s);
          curb
            ..moveTo(px, py)
            ..lineTo(qx, qy);
        }
      }
      if (k % 4 == 0) {
        dash
          ..moveTo(p.x, p.y)
          ..lineTo(q.x, q.y);
      }
    }
  }

  late final Offset middle;
  final Path road = Path();
  final Path curb = Path();
  final Path dash = Path();
}

/// Draws the race. The world turns under the car, so it is first drawn into a
/// picture of 180 pixels across: that way pixels stay pixels at every angle.
class RallyArtist extends StageArtist {
  RallyArtist(this.sim) : _pieces = [for (var i = 0; i < sim.track.starts.length; i++) _Piece(sim.track, i)] {
    final t = sim.track;
    // Things to look at in every free cell of the plan.
    final x0 = (t.left / kCell).floor() - 2;
    final x1 = (t.right / kCell).ceil() + 1;
    final y0 = (t.top / kCell).floor() - 2;
    final y1 = (t.bottom / kCell).ceil() + 2;
    for (var x = x0; x <= x1; x++) {
      for (var y = y0; y <= y1; y++) {
        if (t.cells.containsKey((x, y))) continue;
        for (var k = 0; k < 4; k++) {
          final h = (x * 73 + y * 151 + k * 37) & 1023;
          if (h % 5 == 0) continue;
          _decor.add(
            Offset(x * kCell + 24 + (k % 2) * 56 + h % 17 - 8, y * kCell - kCell / 2 + 24 + (k ~/ 2) * 56 + h % 13 - 6),
          );
        }
      }
    }
    for (var i = 0; i < t.length; i += 5) {
      _plan.add(Offset(t.points[i].x, t.points[i].y));
    }
    final size = math.max(t.right - t.left, t.bottom - t.top);
    _planScale = 40 / size;
  }

  final RallySim sim;
  final List<_Piece> _pieces;
  final List<Offset> _decor = [];
  final List<Offset> _plan = [];
  late final double _planScale;
  final StageHud hud = StageHud(secret: RallySprites.miniCard, secretGone: RallySprites.miniCardGone);
  double? _angle;
  String _bannerText = '';
  TextPainter? _banner;
  static final Paint _p = pixelPaint();
  static final Paint _stroke = Paint()
    ..isAntiAlias = false
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;
  static final Paint _copy = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;

  static const double _end = 246;
  static const Offset _eye = Offset(90, 172);

  @override
  void dispose() => _banner?.dispose();

  void _rect(Canvas c, double x, double y, double w, double h, int color, [double alpha = 1]) {
    _p.color = alpha == 1 ? pc(color) : pc(color).withValues(alpha: alpha);
    c.drawRect(Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), w, h), _p);
  }

  void _put(Canvas c, Sprite s, double cx, double cy, {double scale = 1, double? angle, Paint? paint}) {
    if (angle == null) {
      SpriteAtlas.instance.draw(
        c,
        s,
        cx - s.spriteWidth * scale / 2,
        cy - s.spriteHeight * scale / 2,
        scale: scale,
        paint: paint,
      );
      return;
    }
    c
      ..save()
      ..translate(cx, cy)
      ..rotate(angle);
    SpriteAtlas.instance.draw(
      c,
      s,
      -s.spriteWidth * scale / 2,
      -s.spriteHeight * scale / 2,
      scale: scale,
      paint: paint,
    );
    c.restore();
  }

  @override
  void paint(Canvas canvas, StageLook s) {
    final me = sim.player;
    // Follows the way of the car softly. With reduced motion north stays up.
    final want = s.reduceMotion ? -math.pi / 2 : me.way;
    _angle = _angle == null ? want : _angle! + wrapAngle(want - _angle!) * 0.11;
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder, const Rect.fromLTWH(0, 0, 180, _end));
    final k = kRallyLooks[sim.world];
    _rect(c, 0, 0, 180, _end, k.ground);
    c
      ..save()
      ..translate(_eye.dx, s.reduceMotion ? 126 : _eye.dy)
      ..rotate(-_angle! - math.pi / 2)
      ..translate(-me.x, -me.y);
    _world(c, k, s, Offset(me.x, me.y));
    c.restore();
    final picture = recorder.endRecording();
    final image = picture.toImageSync(180, _end.toInt());
    picture.dispose();
    canvas.drawImageRect(image, const Rect.fromLTWH(0, 0, 180, _end), const Rect.fromLTWH(0, 0, 180, _end), _copy);
    image.dispose();
    _rect(canvas, 0, _end, 180, 320 - _end, 1);
    _rect(canvas, 0, _end, 180, 2, k.verge);
    Mirror.whole(canvas, () => _hud(canvas, s));
  }

  void _world(Canvas c, RallyLook k, StageLook s, Offset eye) {
    // Specks on the ground, so that speed can be seen.
    final gx = (eye.dx / 26).floor();
    final gy = (eye.dy / 26).floor();
    for (var x = gx - 8; x <= gx + 8; x++) {
      for (var y = gy - 8; y <= gy + 8; y++) {
        final h = (x * 71 + y * 113) & 255;
        _rect(c, x * 26 + h % 19, y * 26 + (h >> 3) % 19, 4, 2, k.dot, 0.5);
      }
    }
    final near = [
      for (final p in _pieces)
        if ((p.middle - eye).distance < 330) p,
    ];
    void layer(double width, int color, Path Function(_Piece) path, [double alpha = 1]) {
      _stroke
        ..strokeWidth = width
        ..color = alpha == 1 ? pc(color) : pc(color).withValues(alpha: alpha);
      for (final p in near) {
        c.drawPath(path(p), _stroke);
      }
    }

    layer((kRoad + kVerge) * 2 + 5, k.curb, (p) => p.road);
    layer((kRoad + kVerge) * 2, k.verge, (p) => p.road);
    layer(kRoad * 2 + 6, P.white, (p) => p.road);
    layer(3, k.curb, (p) => p.curb);
    layer(kRoad * 2, k.road, (p) => p.road);
    layer(2, k.line, (p) => p.dash, 0.7);
    _startLine(c);
    for (final i in sim.track.items) {
      _item(c, i, eye, s);
    }
    for (final h in sim.hazards) {
      _hazard(c, h, s);
    }
    if (sim.ghostAt case (final x, final y)?) {
      final g = sim.track.points[sim.track.nearest(x, y, sim.player.at, reach: sim.track.length ~/ 2)];
      _p.color = Colors.white.withValues(alpha: 0.55);
      _put(c, RallySprites.ghost, x, y, angle: g.angle + math.pi / 2, paint: _p);
    }
    if (s.ghost case final g?) {
      _p.color = Colors.white.withValues(alpha: 0.55);
      _put(c, RallySprites.ghost, g.x, g.y, angle: g.pose * math.pi / 180 + math.pi / 2, paint: _p);
    }
    for (final shell in sim.shells) {
      final (x, y) = shell.where(sim.track);
      _put(c, RallySprites.shell, x, y, angle: shell.age * 0.3);
    }
    for (final car in sim.cars.reversed) {
      _car(c, car, s);
    }
    s.fx.paint(c);
    for (final d in _decor) {
      if ((d - eye).distance > 220) continue;
      _rect(c, d.dx - 10, d.dy - 8, 24, 22, 0, 0.18);
      _put(c, k.decor, d.dx, d.dy, scale: 2);
    }
  }

  void _startLine(Canvas c) {
    final p = sim.track.points.first;
    c
      ..save()
      ..translate(p.x, p.y)
      ..rotate(p.angle);
    for (var i = 0; i < 10; i++) {
      for (var j = 0; j < 2; j++) {
        _rect(c, j * 6 - 6, -kRoad + i * 6.2, 6, 7, (i + j).isEven ? 4 : 0);
      }
    }
    c.restore();
  }

  void _item(Canvas c, RoadItem i, Offset eye, StageLook s) {
    if (i.gone > 0 || (Offset(i.x, i.y) - eye).distance > 230) return;
    final turn = i.angle + math.pi / 2;
    switch (i.thing) {
      case RoadThing.boost:
        c
          ..save()
          ..translate(i.x, i.y)
          ..rotate(turn);
        _rect(c, -10, -12, 20, 24, 6);
        final f = (s.time * 8).floor() % 3;
        for (var a = 0; a < 3; a++) {
          for (var n = 0; n < 4; n++) {
            final y = 9 - a * 8.0 - n * 2;
            _rect(c, -8 + n * 2, y, 3, 2, a == f ? 4 : 7);
            _rect(c, 5 - n * 2, y, 3, 2, a == f ? 4 : 7);
          }
        }
        c.restore();
      case RoadThing.box:
        // There is a question mark on it.
        c
          ..save()
          ..translate(i.x, i.y)
          ..rotate(turn + math.sin(s.time * 3) * 0.2);
        Mirror.upright(c, -5, 10, () => _put(c, RallySprites.box, 0, 0));
        c.restore();
      case RoadThing.puddle:
        _put(c, RallySprites.puddle, i.x, i.y, scale: 1.4, angle: turn);
      case RoadThing.cone:
        _put(c, RallySprites.cone, i.x, i.y, angle: turn);
      case RoadThing.postcard:
        final n = sim.track.items.where((o) => o.thing == RoadThing.postcard).toList().indexOf(i);
        if (sim.stage.isPost || sim.secrets >> n & 1 == 1) return;
        _p.color = Colors.white.withValues(alpha: sim.run.found >> n & 1 == 1 ? 0.45 : 1);
        _put(
          c,
          RallySprites.postcard,
          i.x,
          i.y,
          angle: _angle! + math.pi / 2 + math.sin(s.time * 4) * 0.15,
          scale: 1.25,
          paint: _p,
        );
    }
  }

  void _hazard(Canvas c, Hazard h, StageLook s) {
    if (!h.armed && (h.age ~/ 4).isEven) return;
    final up = _angle! + math.pi / 2;
    final sprite = switch (h.kind) {
      HazardKind.oil => RallySprites.oil,
      HazardKind.cone => RallySprites.cone,
      HazardKind.smoke => RallySprites.smoke,
      HazardKind.ice => RallySprites.ice,
      HazardKind.bolt || HazardKind.water || HazardKind.lamp => null,
      HazardKind.turnip => RallySprites.turnip,
      HazardKind.pickle => RallySprites.pickle,
      HazardKind.snowball => RallySprites.snowball,
      HazardKind.flame => RallySprites.flame,
    };
    if (sprite != null) {
      final big = h.kind == HazardKind.smoke || h.kind == HazardKind.ice;
      _put(
        c,
        sprite,
        h.x,
        h.y,
        scale: big ? 1.5 : (h.kind == HazardKind.snowball ? h.wide / 5 : 1),
        angle: switch (h.kind) {
          HazardKind.smoke => h.at * 1.3 + h.age / 40,
          HazardKind.ice => h.at * 1.3,
          HazardKind.turnip || HazardKind.snowball => h.age / 9,
          _ => up,
        },
      );
      return;
    }
    if (h.kind == HazardKind.water) {
      _water(c, h);
      return;
    }
    if (h.kind == HazardKind.lamp) {
      _rect(c, h.x - 9, h.y - 9, 18, 18, 0);
      _rect(c, h.x - 8, h.y - 8, 16, 16, h.lit ? 13 : 2);
      _rect(c, h.x - 5, h.y - 5, 10, 10, h.lit ? 4 : 1);
      return;
    }
    // A marked place; the bolt falls when somebody comes near.
    _p.color = pc((h.age ~/ 8).isEven ? P.red : P.yellow);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + h.age / 30;
      c.drawRect(
        Rect.fromCenter(center: Offset(h.x + math.cos(a) * 8, h.y + math.sin(a) * 8), width: 3, height: 3),
        _p,
      );
    }
    if (h.struck > 10 && h.struck < 30) _put(c, RallySprites.bolt, h.x, h.y, scale: 2, angle: up);
  }

  /// A strip of water across the road; arrows show where it pushes.
  void _water(Canvas c, Hazard h) {
    c
      ..save()
      ..translate(h.x, h.y)
      ..rotate(sim.track.point(h.at).angle);
    _rect(c, -16, -kRoad, 32, kRoad * 2, 10, 0.55);
    for (var i = 0; i < 3; i++) {
      final y = ((i * 21 + h.age * 0.5) % 62 - kRoad) * h.roll;
      for (var n = 0; n < 4; n++) {
        _rect(c, -8.0 + n * 2, y - (3 - n) * 2 * h.roll, 2, 3, 4);
        _rect(c, 6.0 - n * 2, y - (3 - n) * 2 * h.roll, 2, 3, 4);
      }
    }
    c.restore();
  }

  void _car(Canvas c, Car car, StageLook s) {
    final champion = car.driver == 6;
    final sprite = champion ? RallySprites.champions[sim.world] : RallySprites.cars[car.driver];
    final turn = car.heading + math.pi / 2 + car.spin * 0.39;
    _p.color = pc(P.navy).withValues(alpha: 0.35);
    c
      ..save()
      ..translate(car.x + 2, car.y + 2)
      ..rotate(turn)
      ..drawRect(const Rect.fromLTWH(-6, -8, 12, 16), _p)
      ..restore();
    if (car.boost > 0) {
      // Flames behind it.
      c
        ..save()
        ..translate(car.x, car.y)
        ..rotate(turn);
      final long = (s.time * 20).floor().isEven ? 9.0 : 6.0;
      _rect(c, -4, 8, 3, long, 6);
      _rect(c, 1, 8, 3, long, 6);
      _rect(c, -4, 8, 3, long / 2, 7);
      _rect(c, 1, 8, 3, long / 2, 7);
      c.restore();
    }
    if (car.drifting && car.slip.abs() > 0.1) {
      for (var i = 0; i < 4; i++) {
        final b = 9.0 + i * 5;
        _rect(
          c,
          car.x - math.cos(car.way) * b + (i.isEven ? 3 : -3),
          car.y - math.sin(car.way) * b + (i.isEven ? -3 : 3),
          3,
          3,
          car.meter > 0.6 ? 7 : 4,
          0.7 - i * 0.14,
        );
      }
    }
    _put(c, sprite, car.x, car.y, angle: turn);
  }

  // --- on the screen ----------------------------------------------------------------------

  void _word(Canvas c, String text, double y, int color, {double size = 12}) {
    final key = '$text$color$size';
    if (_bannerText != key) {
      _bannerText = key;
      _banner?.dispose();
      _banner = TextPainter(
        text: TextSpan(
          text: text,
          style: pixelStyle(size: size, color: pc(color), height: 1),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    }
    final w = _banner!.width;
    _rect(c, 88 - w / 2, y - 3, w + 5, size + 6, 0, 0.7);
    final at = Offset((90 - w / 2).roundToDouble(), y);
    Mirror.upright(c, at.dx, w, () => _banner!.paint(c, at));
  }

  void _hud(Canvas c, StageLook s) {
    final me = sim.player;
    final boss = sim.boss != null;
    _rect(c, 0, 0, 180, boss ? 32 : 13, 0, 0.65);
    hud.paint(c, sim);
    void digits(String t, double x, int color) => TinyDigits.draw(c, t, x + TinyDigits.width(t) / 2, 4, pc(color));
    if (sim.trial) {
      final best = sim.bestLap;
      digits(((sim.running ? sim.frame - sim.lapStart : 0) / 60).toStringAsFixed(2), 5, 4);
      if (best != null) digits((best / 60).toStringAsFixed(2), 60, 10);
    } else {
      final place = sim.placeOf(me);
      digits('$place/${sim.cars.length}', 5, 3);
      // The place once more, big enough to read while driving.
      c
        ..save()
        ..translate(28, boss ? 36 : 17)
        ..scale(3);
      TinyDigits.draw(c, '$place', 3, 1, pc(P.navy));
      TinyDigits.draw(c, '$place', 2, 0, pc(place <= (sim.champion == null ? 3 : 1) ? P.green : P.orange));
      c.restore();
    }
    // Laps as little flags.
    for (var i = 0; i < kLaps; i++) {
      final x = 104.0 + i * 11;
      _rect(c, x, 3, 1, 8, 4);
      _rect(c, x + 1, 3, 6, 5, i < me.lap ? 8 : (i == me.lap ? 7 : 2));
    }
    _map(c, boss ? 36 : 17);
    _slot(c, boss ? 36 : 17);
    _meter(c);
    final tell = sim.champion?.tell ?? 0;
    if (tell > 0 && (tell ~/ 6).isEven) _warn(c);
    if (sim.countdown > 0) {
      for (var i = 0; i < 3; i++) {
        final on = sim.countdown <= 180 - i * 60;
        _rect(c, 58.0 + i * 24, 60, 18, 18, 0);
        _rect(c, 60.0 + i * 24, 62, 14, 14, on ? 5 : 2);
      }
    } else if (sim.frame < 290) {
      _word(c, 'GO!', 62, 8);
    } else if (sim.bannerSteps > 0) {
      _word(c, sim.banner, 62, 7, size: 10);
    }
  }

  void _map(Canvas c, double top) {
    final t = sim.track;
    // The HUD is never mirrored, so the plan has to be turned round here.
    Offset at(double x, double y) =>
        Offset(134 + (sim.run.mirrored ? t.right - x : x - t.left) * _planScale, top + 2 + (y - t.top) * _planScale);
    _rect(c, 131, top, 47, 46, 0, 0.55);
    for (final p in _plan) {
      final o = at(p.dx, p.dy);
      _rect(c, o.dx, o.dy, 2, 2, 3);
    }
    for (final car in sim.cars.reversed) {
      final o = at(car.x, car.y);
      final mine = car.driver == 0;
      _rect(c, o.dx - 1, o.dy - 1, mine ? 4 : 3, mine ? 4 : 3, mine ? 5 : (car.driver == 6 ? 7 : 4));
    }
  }

  void _slot(Canvas c, double top) {
    _rect(c, 3, top, 20, 20, 4, 0.8);
    _rect(c, 4, top + 1, 18, 18, 0, 0.85);
    final sprite = switch (sim.player.item) {
      null => null,
      RallyItem.oil => RallySprites.oil,
      RallyItem.shell => RallySprites.shell,
      RallyItem.fizz => RallySprites.fizz,
    };
    if (sprite != null) _put(c, sprite, 13, top + 10);
  }

  /// The turbo: usable from the mark on.
  void _meter(Canvas c) {
    final m = sim.player.meter;
    _rect(c, 59, 234, 62, 8, 0, 0.8);
    _rect(c, 60, 235, 60, 6, 2);
    _rect(c, 60, 235, (60 * m).roundToDouble(), 6, m >= 0.3 ? 7 : 3);
    _rect(c, 78, 235, 1, 6, 4);
  }

  /// The champion is up to something: shows what.
  void _warn(Canvas c) {
    final y = sim.boss != null ? 38.0 : 20.0;
    _rect(c, 76, y, 28, 28, 5);
    _rect(c, 78, y + 2, 24, 24, 0);
    final sprite = switch (sim.champion!.trick) {
      Trick.slick => RallySprites.oil,
      Trick.shells => RallySprites.shell,
      Trick.dash => RallySprites.fizz,
      Trick.smoke => RallySprites.smoke,
      Trick.cones => RallySprites.cone,
      Trick.ice => RallySprites.ice,
      Trick.bolts => RallySprites.bolt,
      Trick.turnips => RallySprites.turnip,
      Trick.wave => RallySprites.puddle,
      Trick.pickles => RallySprites.pickle,
      Trick.snowballs => RallySprites.snowball,
      Trick.strobe => RallySprites.bulb,
      Trick.jets => RallySprites.flame,
    };
    _put(c, sprite, 90, y + 14, scale: sprite.spriteWidth > 10 ? 1.5 : 2);
  }
}
