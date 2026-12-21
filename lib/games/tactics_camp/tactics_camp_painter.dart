import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_battle.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_sprites.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_units.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_view.dart';

/// Where things sit on the 180x320 screen.
abstract final class CampLayout {
  static const double tile = 28;
  static const double left = 6;
  static const double top = 30;

  static const potion = 0;
  static const back = 1;
  static const end = 2;
  static const List<Rect> buttons = [
    Rect.fromLTWH(6, 232, 40, 32),
    Rect.fromLTWH(50, 232, 36, 32),
    Rect.fromLTWH(90, 232, 84, 32),
  ];

  static Offset cell(int c) => Offset(left + (c % TacticsLevel.size) * tile, top + (c ~/ TacticsLevel.size) * tile);

  static int? cellAt(Offset p) {
    final x = ((p.dx - left) / tile).floor();
    final y = ((p.dy - top) / tile).floor();
    if (x < 0 || y < 0 || x >= TacticsLevel.size || y >= TacticsLevel.size) return null;
    return y * TacticsLevel.size + x;
  }

  static int? button(Offset p) {
    for (var i = 0; i < buttons.length; i++) {
      if (buttons[i].inflate(2).contains(p)) return i;
    }
    return null;
  }
}

class CampPainter extends CustomPainter {
  CampPainter(this.s);

  final TacticsCampViewState s;

  static final Paint _fill = pixelPaint();
  static final Paint _edge = pixelPaint();
  static final Paint _outline = pixelPaint()..filterQuality = FilterQuality.none;
  static final SpriteAtlas _atlas = SpriteAtlas.instance;
  static const double _tile = CampLayout.tile;

  void _rect(Canvas canvas, double x, double y, double w, double h, int color) =>
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), _fill..color = pc(color));

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(s.shakeOffset.dx, s.shakeOffset.dy);
    _ground(canvas);
    _marks(canvas);
    for (final u in s.battle.units) {
      if (u.up) _unit(canvas, u);
    }
    for (var c = 0; c < TacticsLevel.cells; c++) {
      if (s.level.terrain[c] != Terrain.bush) continue;
      final o = CampLayout.cell(c);
      _atlas.draw(canvas, CampSprites.bushFront, o.dx + 2, o.dy + 20);
    }
    for (final u in s.battle.units) {
      if (u.up) _status(canvas, u);
    }
    s.poofs.forEach((cell, left) {
      final frame = ((1 - left / TacticsCampViewState.poofTime) * 3).floor().clamp(0, 2);
      final o = CampLayout.cell(cell);
      _atlas.draw(canvas, CampSprites.poof[frame], o.dx + 6, o.dy + 7);
    });
    _targets(canvas);
    canvas.restore();
    _controls(canvas);
  }

  void _ground(Canvas canvas) {
    const full = _tile * TacticsLevel.size;
    _rect(canvas, CampLayout.left - 1, CampLayout.top - 1, full + 2, full + 2, P.navy);
    for (var c = 0; c < TacticsLevel.cells; c++) {
      final o = CampLayout.cell(c);
      _rect(canvas, o.dx, o.dy, _tile - 1, _tile - 1, P.forest);
      switch (s.level.terrain[c]) {
        case Terrain.grass:
          _atlas.draw(canvas, CampSprites.tuft, o.dx + 3 + (c * 7) % 17, o.dy + 4 + (c * 5) % 18);
        case Terrain.bush:
          _atlas.draw(canvas, CampSprites.bush, o.dx + 2, o.dy + 9);
        case Terrain.rock:
          _atlas.draw(canvas, CampSprites.rock, o.dx + 2, o.dy + 6);
        case Terrain.mud:
          _atlas.draw(canvas, CampSprites.mud, o.dx + 2, o.dy + 8);
      }
    }
    if (s.flashing) {
      strokeRectPx(
        canvas,
        const Rect.fromLTWH(CampLayout.left - 2, CampLayout.top - 2, full + 4, full + 4),
        _edge..color = pc(P.white),
      );
    }
  }

  /// Dots mark tiles to move to, crosses mark tiles a foe could hit.
  void _marks(Canvas canvas) {
    final foe = s.inspected;
    if (foe != null && foe.up) {
      for (final c in _threat(foe)) {
        final o = CampLayout.cell(c);
        for (var i = 0; i < 5; i++) {
          _rect(canvas, o.dx + 11 + i, o.dy + 11 + i, 1, 1, P.orange);
          _rect(canvas, o.dx + 15 - i, o.dy + 11 + i, 1, 1, P.orange);
        }
        strokeRectPx(canvas, Rect.fromLTWH(o.dx, o.dy, _tile - 1, _tile - 1), _edge..color = pc(P.orange));
      }
      return;
    }
    final u = s.selected;
    if (u == null) return;
    for (final c in s.reach.keys) {
      if (c == u.cell) continue;
      final o = CampLayout.cell(c);
      _corners(canvas, o, P.white, 5);
      _rect(canvas, o.dx + 10, o.dy + 10, 7, 7, P.navy);
      _rect(canvas, o.dx + 11, o.dy + 11, 5, 5, P.white);
    }
    final o = CampLayout.cell(u.cell);
    strokeRectPx(canvas, Rect.fromLTWH(o.dx, o.dy, _tile - 1, _tile - 1), _edge..color = pc(P.yellow));
    strokeRectPx(canvas, Rect.fromLTWH(o.dx + 1, o.dy + 1, _tile - 3, _tile - 3), _edge..color = pc(P.yellow));
  }

  Set<int> _threat(Unit foe) => {
    for (final from in s.battle.reachable(foe).keys)
      for (var c = 0; c < TacticsLevel.cells; c++)
        if (TacticsLevel.distance(from, c) <= foe.stats.range) c,
  };

  void _corners(Canvas canvas, Offset o, int color, double len) {
    const far = _tile - 2;
    for (final (x, y) in const [(0.0, 0.0), (far, 0.0), (0.0, far), (far, far)]) {
      _rect(canvas, o.dx + (x == 0 ? 0 : far + 1 - len), o.dy + y, len, 1, color);
      _rect(canvas, o.dx + x, o.dy + (y == 0 ? 0 : far + 1 - len), 1, len, color);
    }
  }

  /// A crosshair and the damage it would do, on every foe in reach.
  void _targets(Canvas canvas) {
    final u = s.selected;
    if (u == null || s.inspected != null || s.battle.foePhase) return;
    final wide = !s.scope.reduceMotion && (s.loopTime * 3).floor().isEven;
    for (final t in s.battle.targets(u)) {
      final o = CampLayout.cell(t.cell);
      final len = wide ? 9.0 : 7.0;
      _corners(canvas, o, P.white, len);
      _corners(canvas, o + const Offset(1, 1), P.red, len - 2);
      _rect(canvas, o.dx + 13, o.dy - 1, 1, 4, P.white);
      _rect(canvas, o.dx + 13, o.dy + 24, 1, 4, P.white);
      _rect(canvas, o.dx - 1, o.dy + 13, 4, 1, P.white);
      _rect(canvas, o.dx + 24, o.dy + 13, 4, 1, P.white);
      // Hearts this hit takes away, shown as the white part of the bar.
      final left = (t.hp - s.battle.damage(u, t)).clamp(0, t.hp);
      final a = (18 * left / t.stats.hp).roundToDouble();
      final b = (18 * t.hp / t.stats.hp).ceilToDouble();
      _rect(canvas, o.dx + 5 + a, o.dy + 4, b - a, 2, P.white);
    }
  }

  void _unit(Canvas canvas, Unit u) {
    var o = CampLayout.cell(u.cell);
    if (u == s.mover && s.moveT > 0) {
      final a = CampLayout.cell(s.moveFrom);
      final t = ((1 - s.moveT / TacticsCampViewState.moveTime) * 6).floor().clamp(0, 5) / 6;
      o = Offset((a.dx + (o.dx - a.dx) * t).roundToDouble(), (a.dy + (o.dy - a.dy) * t).roundToDouble());
    }
    if (u == s.bumper && s.bumpT > 0) {
      final way = CampLayout.cell(s.bumpAt) - o;
      final len = way.distance;
      if (len > 0) o += Offset((way.dx / len * 5).roundToDouble(), (way.dy / len * 5).roundToDouble());
    }
    final Sprite sprite;
    if (u.kind == UnitKind.hero) {
      final walking = u == s.mover && s.moveT > 0;
      sprite = walking ? s.hero.look.walk : s.hero.look.idle;
    } else {
      sprite = CampSprites.unit(u.kind)!;
    }
    final idle = !u.acted && !s.scope.reduceMotion && (s.loopTime * 2 + u.id * 0.5).floor().isEven ? 1.0 : 0.0;
    final x = o.dx + 6;
    final y = o.dy + 8 + idle;
    // A dark outline keeps green turtles out of green bushes.
    for (final (dx, dy) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
      _atlas.draw(
        canvas,
        sprite,
        x + dx,
        y + dy,
        paint: _outline..colorFilter = ColorFilter.mode(pc(P.navy), BlendMode.srcIn),
      );
    }
    _atlas.draw(canvas, sprite, x, y);
  }

  void _status(Canvas canvas, Unit u) {
    if (u == s.mover && s.moveT > 0) return;
    final o = CampLayout.cell(u.cell);
    _rect(canvas, o.dx + 4, o.dy + 3, 20, 4, P.navy);
    final w = (18 * u.hp / u.stats.hp).ceilToDouble();
    _rect(canvas, o.dx + 5, o.dy + 4, w, 2, u.foe ? P.red : P.green);
    if (!u.foe && u.acted) {
      _rect(canvas, o.dx + 19, o.dy + 8, 8, 7, P.navy);
      _atlas.draw(canvas, CampSprites.done, o.dx + 20, o.dy + 9);
    }
  }

  void _controls(Canvas canvas) {
    final b = s.battle;
    final mine = !b.foePhase && !b.over;
    for (var i = 0; i < CampLayout.buttons.length; i++) {
      final r = CampLayout.buttons[i];
      final enabled = switch (i) {
        CampLayout.potion => b.canDrink && s.hero.potions > 0,
        CampLayout.back => s.canGoBack,
        _ => mine,
      };
      final down = s.pressed == i;
      final face = down ? r.shift(const Offset(0, 2)) : r;
      if (!down) canvas.drawRect(r.shift(const Offset(0, 2)), _fill..color = pc(P.navy));
      final color = const [P.slate, P.orange, P.blue][i];
      canvas.drawRect(face, _fill..color = pc(enabled ? color : P.ink));
      strokeRectPx(canvas, face, _edge..color = pc(enabled ? P.white : P.slate));
      if (i == CampLayout.potion) {
        _atlas.draw(canvas, CampSprites.potion, face.left + 6, face.top + 8);
      } else if (i == CampLayout.back) {
        drawTinted(canvas, CampSprites.back, face.left + 10, face.top + 8, pc(enabled ? P.white : P.slate), scale: 2);
      }
    }
  }

  @override
  bool shouldRepaint(CampPainter old) => true;
}
