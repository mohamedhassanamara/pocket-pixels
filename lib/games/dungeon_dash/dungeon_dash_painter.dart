import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_logic.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_sprites.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_view.dart';

/// Where things sit on the 180x320 screen.
class DashLayout {
  DashLayout(this.size)
    : left = ((kGameSize.width - size * tile) / 2).floorToDouble(),
      top = (boardTop + (boardHeight - size * tile) / 2).floorToDouble();

  static const double tile = 16;
  static const double boardTop = 28;
  static const double boardHeight = 184;
  static const Rect board = Rect.fromLTWH(0, boardTop, 180, boardHeight);

  final int size;
  final double left;
  final double top;

  Offset cell(int i) => Offset(left + (i % size) * tile, top + (i ~/ size) * tile);

  /// 0 up, 1 right, 2 down, 3 left, 4 wait, 5 potion.
  static const List<Rect> buttons = [
    Rect.fromLTWH(76, 219, 28, 28),
    Rect.fromLTWH(106, 249, 28, 28),
    Rect.fromLTWH(76, 279, 28, 28),
    Rect.fromLTWH(46, 249, 28, 28),
    Rect.fromLTWH(76, 249, 28, 28),
    Rect.fromLTWH(3, 219, 38, 28),
  ];

  static const Rect bootPanel = Rect.fromLTWH(137, 219, 40, 38);

  int? button(Offset p) {
    for (var i = 0; i < buttons.length; i++) {
      if (buttons[i].inflate(1).contains(p)) return i;
    }
    return null;
  }
}

class DashPainter extends CustomPainter {
  DashPainter(this.s);

  final DungeonDashViewState s;

  static final Paint _fill = pixelPaint();
  static final Paint _edge = pixelPaint();
  static final SpriteAtlas _atlas = SpriteAtlas.instance;

  void _rect(Canvas canvas, double x, double y, double w, double h, int color) =>
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), _fill..color = pc(color));

  @override
  void paint(Canvas canvas, Size size) {
    _hud(canvas);
    canvas
      ..save()
      ..clipRect(DashLayout.board, doAntiAlias: false)
      ..translate(s.shakeOffset.dx, s.shakeOffset.dy);
    _floor(canvas);
    _things(canvas);
    canvas.restore();
    _controls(canvas);
  }

  void _hud(Canvas canvas) {
    final g = s.logic;
    _atlas.draw(canvas, DashSprites.heart, 4, 5);
    _rect(canvas, 13, 4, 44, 8, P.slate);
    _rect(canvas, 14, 5, 42, 6, P.navy);
    _rect(canvas, 14, 5, (42 * g.hp / g.stats.maxHp).roundToDouble(), 6, g.hp * 2 >= g.stats.maxHp ? P.green : P.red);
    // Half-way tick: stay above it for a star.
    _rect(canvas, 35, 4, 1, 8, P.white);
  }

  void _floor(Canvas canvas) {
    final l = s.level;
    final layout = s.layout;
    final x0 = layout.left % 16 - 16;
    final y0 = DashLayout.boardTop + (layout.top - DashLayout.boardTop) % 16 - 16;
    for (var y = y0; y < DashLayout.board.bottom; y += 16) {
      for (var x = x0; x < 180; x += 16) {
        _atlas.draw(canvas, DashSprites.wall, x, y);
      }
    }
    for (var i = 0; i < l.cells; i++) {
      if (l.walls[i]) continue;
      final o = layout.cell(i);
      _rect(canvas, o.dx, o.dy, 16, 16, (i % l.size + i ~/ l.size).isEven ? P.ink : P.navy);
    }
    final edge = l.size * 16.0;
    strokeRectPx(canvas, Rect.fromLTWH(layout.left - 1, layout.top - 1, edge + 2, edge + 2), _edge..color = pc(P.navy));
  }

  void _things(Canvas canvas) {
    final g = s.logic;
    final l = s.level;
    final layout = s.layout;
    void put(Sprite sprite, int cell) {
      final o = layout.cell(cell);
      _atlas.draw(canvas, sprite, o.dx, o.dy);
    }

    put(g.stairsOpen ? DashSprites.stairs : DashSprites.stairsShut, l.stairs);
    for (final t in l.traps) {
      put(g.spikesUp(t) ? DashSprites.spikesUp : DashSprites.spikesDown, t);
    }
    for (final c in g.snacks) {
      put(DashSprites.snack, c);
    }
    for (final c in g.keysLeft) {
      put(DashSprites.ironKey, c);
    }
    if (g.goldMissing) put(DashSprites.goldKey, l.goldKey!);
    for (final c in g.doors) {
      put(DashSprites.door, c);
    }
    for (final f in g.foes) {
      _foe(canvas, f);
    }
    s.poofs.forEach((cell, left) {
      final frame = ((1 - left / DungeonDashViewState.poofTime) * 3).floor().clamp(0, 2);
      put(DashSprites.poof[frame], cell);
    });
    _hero(canvas);
  }

  Offset _between(int from, int to) {
    final a = s.layout.cell(from);
    final b = s.layout.cell(to);
    final t = (s.anim * 4).floor().clamp(0, 4) / 4;
    return Offset((a.dx + (b.dx - a.dx) * t).roundToDouble(), (a.dy + (b.dy - a.dy) * t).roundToDouble());
  }

  void _foe(Canvas canvas, Foe f) {
    final o = _between(s.foeFrom[f.id] ?? f.cell, f.cell);
    final bob = f.awake && !s.scope.reduceMotion && (s.loopTime * 3 + f.id).floor().isEven ? 1.0 : 0.0;
    _atlas.draw(canvas, DashSprites.foe(f.kind), o.dx, o.dy + bob);
    if (f.hp < f.maxHp || f.awake) {
      _rect(canvas, o.dx + 1, o.dy - 1, 14, 3, P.navy);
      _rect(canvas, o.dx + 2, o.dy, (12 * f.hp / f.maxHp).ceilToDouble(), 1, P.red);
    }
    if (!f.awake) {
      _atlas.draw(canvas, DashSprites.asleep, o.dx + 12, o.dy);
    } else if (s.logic.willAct(f)) {
      _rect(canvas, o.dx + 11, o.dy + 1, 5, 8, P.navy);
      _atlas.draw(canvas, DashSprites.alert, o.dx + 12, o.dy + 2);
    }
  }

  void _hero(Canvas canvas) {
    final look = s.hero.look;
    var o = _between(s.heroFrom, s.logic.hero);
    final bump = s.bumpDir;
    if (bump != null && s.anim < 1) {
      final reach = s.anim < 0.5 ? 5.0 : 2.0;
      o += const [Offset(0, -1), Offset(1, 0), Offset(0, 1), Offset(-1, 0)][bump] * reach;
    }
    final walking = s.anim < 1;
    final Sprite frame;
    if (s.faceLeft) {
      frame = walking ? look.walkLeft : look.idleLeft;
    } else {
      frame = walking ? look.walk : look.idle;
    }
    _atlas.draw(canvas, frame, o.dx, o.dy);
    if (s.flashing) strokeRectPx(canvas, Rect.fromLTWH(o.dx - 1, o.dy - 1, 18, 18), _edge..color = pc(P.white));
  }

  void _controls(Canvas canvas) {
    final g = s.logic;
    for (var b = 0; b < DashLayout.buttons.length; b++) {
      final r = DashLayout.buttons[b];
      final potion = b == DungeonDashViewState.potionButton;
      final enabled = !potion || (s.hero.potions > 0 && g.canDrink);
      final down = s.pressed == b;
      final face = down ? r.shift(const Offset(0, 2)) : r;
      if (!down) canvas.drawRect(r.shift(const Offset(0, 2)), _fill..color = pc(P.navy));
      final color = potion ? P.forest : (b == DungeonDashViewState.waitButton ? P.slate : P.blue);
      canvas.drawRect(face, _fill..color = pc(enabled ? color : P.ink));
      strokeRectPx(canvas, face, _edge..color = pc(enabled ? P.white : P.slate));
      if (potion) {
        _atlas.draw(canvas, DashSprites.potion, face.left + 5, face.top + 6);
        continue;
      }
      drawTinted(
        canvas,
        b < 4 ? DashSprites.arrows[b] : DashSprites.wait,
        face.left + 6,
        face.top + 6,
        pc(P.white),
        scale: 2,
      );
    }
    const boot = DashLayout.bootPanel;
    final free = g.untilFree == 1;
    canvas.drawRect(boot, _fill..color = pc(free ? P.forest : P.ink));
    strokeRectPx(canvas, boot, _edge..color = pc(free ? P.yellow : P.slate));
    _atlas.draw(canvas, DashSprites.boot, boot.left + 12, boot.top + 5);
    // Keys in the bag.
    for (var i = 0; i < g.ironKeys; i++) {
      _atlas.draw(canvas, DashSprites.ironKey, 3 + i * 13, 256);
    }
    if (g.hasGold) _atlas.draw(canvas, DashSprites.goldKey, 6, 276);
  }

  @override
  bool shouldRepaint(DashPainter old) => true;
}
