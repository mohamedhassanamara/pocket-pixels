import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Element;
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/tiny_digits.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_hud.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_battle.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_map.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_menu.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_rules.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_sprites.dart';

/// Colours of a land.
class SagaLook {
  const SagaLook(this.ground, this.speck, this.path, this.water, this.sky, this.hill);

  final int ground;
  final int speck;
  final int path;
  final int water;

  /// Behind a battle.
  final int sky;
  final int hill;
}

const List<SagaLook> kSagaLooks = [
  SagaLook(8, 9, 14, 11, 11, 9),
  SagaLook(9, 10, 15, 10, 10, 9),
  SagaLook(15, 6, 14, 6, 6, 5),
  SagaLook(2, 3, 3, 11, 1, 2),
  SagaLook(14, 7, 4, 11, 11, 10),
  SagaLook(11, 4, 12, 4, 12, 4),
];

class SagaArtist extends StageArtist {
  SagaArtist(this.sim);

  final SagaSim sim;
  final StageHud hud = StageHud(secret: SagaSprites.miniNote, secretGone: SagaSprites.miniNoteGone);
  static final Paint _p = pixelPaint();
  static final Paint _ghost = Paint()
    ..isAntiAlias = false
    ..color = Colors.white.withValues(alpha: 0.4);
  static final Paint _flash = Paint()
    ..isAntiAlias = false
    ..colorFilter = ColorFilter.mode(pc(P.white), BlendMode.srcATop);
  static final Paint _angry = Paint()
    ..isAntiAlias = false
    ..colorFilter = ColorFilter.mode(pc(P.red).withValues(alpha: 0.25), BlendMode.srcATop);

  static const double _end = 246;
  static const double _panel = SagaMenu.top;
  final Map<(String, int, double), TextPainter> _texts = {};

  @override
  void dispose() {
    for (final t in _texts.values) {
      t.dispose();
    }
    _texts.clear();
  }

  TextPainter _type(String text, int color, double width) {
    if (_texts.length > 160) dispose();
    return _texts[(text, color, width)] ??= TextPainter(
      text: TextSpan(
        text: text,
        style: pixelStyle(size: 7, color: pc(color), height: 1.35),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);
  }

  void _write(Canvas c, String text, double x, double y, {int color = 4, double width = 170, bool right = false}) {
    final t = _type(text, color, width);
    final at = Offset(right ? (x - t.width).roundToDouble() : x, y);
    Mirror.upright(c, at.dx, t.width, () => t.paint(c, at));
  }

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
    final k = kSagaLooks[sim.world];
    canvas
      ..save()
      ..clipRect(const Rect.fromLTWH(0, 0, 180, _end), doAntiAlias: false);
    final b = sim.battle;
    if (b != null) {
      _battle(canvas, k, b, s);
    } else {
      _road(canvas, k, s);
    }
    canvas.restore();
    _rect(canvas, 0, _end, 180, 320 - _end, 1);
    _rect(canvas, 0, _end, 180, 2, k.path);
  }

  // --- the road --------------------------------------------------------------------------------

  void _road(Canvas c, SagaLook k, StageLook s) {
    final map = sim.map;
    final camX = (sim.body.cx - 90).clamp(0.0, map.wide * kSagaTile - 180.0).roundToDouble();
    final camY = (sim.body.cy - 130).clamp(-13.0, math.max(-13.0, map.high * kSagaTile - _end)).roundToDouble();
    _rect(c, 0, 0, 180, _end, 0);
    c
      ..save()
      ..translate(-camX, -camY);
    final x0 = (camX / kSagaTile).floor();
    final y0 = math.max(0, (camY / kSagaTile).floor());
    final x1 = math.min(map.wide - 1, x0 + 15);
    final y1 = math.min(map.high - 1, ((camY + _end) / kSagaTile).floor());
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        _ground(c, k, x, y, s);
      }
    }
    // Things first, thickets last row by row, so tops overlap what is behind.
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (map.at(x, y) == '#') {
          SpriteAtlas.instance.draw(c, SagaSprites.thickets[sim.world], x * kSagaTile, y * kSagaTile);
        }
      }
    }
    _things(c, k, s);
    for (final b in sim.bands) {
      if (b.beaten) continue;
      if (b.calm > 0 && (b.calm ~/ 5).isEven) continue;
      final hop = (s.time * 3 + b.tile.$1).floor().isEven ? 0.0 : 1.0;
      _rect(c, b.x - 5, b.y + 4, 10, 3, 0, 0.3);
      if (b.boss) {
        final who = sim.place == 34 ? 6 : sim.world;
        _put(c, SagaSprites.bosses[who], b.x, b.y + 8 - hop, scale: 1.5);
      } else {
        _put(c, SagaSprites.foes[b.sort ~/ 3][b.sort % 3], b.x, b.y + 6 - hop, scale: b.guard ? 1.25 : 1);
      }
    }
    _party(c, s);
    s.fx.paint(c);
    c.restore();
    Mirror.whole(c, () => _over(c));
  }

  /// Everything that stands still on the screen and has to be read.
  void _over(Canvas c) {
    _rect(c, 0, 0, 180, 13, 0, 0.75);
    hud.paint(c, sim);
    for (final (i, h) in sim.party.heroes.indexed) {
      _bar(c, 4.0 + i * 26, 4, 22, h.hp / h.maxHp, 8);
      _bar(c, 4.0 + i * 26, 8, 22, h.mp / h.maxMp, 11);
    }
    if (sim.map.key != null) {
      SpriteAtlas.instance.draw(c, SagaSprites.key, 84, 4, paint: sim.key ? null : _ghost);
    }
    if (sim.talk.isNotEmpty) {
      final (who, text) = sim.talk.first;
      _box(c, 196, 48);
      if (who.isNotEmpty) _write(c, who, 9, 201, color: 7);
      _write(c, text, 9, who.isEmpty ? 206 : 213, width: 162);
    } else if (sim.menu != null) {
      _menu(c, sim.menu!);
    } else if (sim.beside != null) {
      _rect(c, 78, 226, 24, 15, 0, 0.8);
      _write(c, 'A', 87, 229, color: 7);
    }
  }

  void _bar(Canvas c, double x, double y, double w, double part, int color) {
    _rect(c, x, y, w, 3, 2);
    _rect(c, x, y, (w * part.clamp(0, 1)).ceilToDouble(), 3, color == 8 && part < 0.3 ? 5 : color);
  }

  void _ground(Canvas c, SagaLook k, int x, int y, StageLook s) {
    final l = x * kSagaTile;
    final t = y * kSagaTile;
    final g = sim.map.at(x, y);
    _rect(c, l, t, 12, 12, k.ground);
    if ((x * 7 + y * 11) % 5 == 0) _rect(c, l + 3, t + 7, 2, 1, k.speck, 0.8);
    if ((x * 5 + y * 3) % 7 == 0) _rect(c, l + 8, t + 3, 1, 2, k.speck, 0.8);
    // A path runs through the middle of every place.
    final cx = x % kPlaceWide;
    final cy = y % kPlaceHigh;
    if (g != '#' && ((cx > 5 && cx < 9 && (cy < 5 || cy > 6)) || cy == 5 || cy == 6)) {
      _rect(c, l, t, 12, 12, k.path, 0.75);
      if ((x * 3 + y * 5) % 4 == 0) _rect(c, l + 5, t + 5, 2, 2, k.ground, 0.5);
    }
    switch (g) {
      case 'w':
        final wave = ((s.time * 2).floor() + x + y).isEven ? 2.0 : 5.0;
        _rect(c, l, t, 12, 12, k.water);
        _rect(c, l + wave, t + 4, 4, 1, 4, 0.7);
        if (sim.map.at(x, y - 1) != 'w') _rect(c, l, t, 12, 2, 0, 0.3);
      case '"':
        for (var i = 0; i < 3; i++) {
          _rect(c, l + 2 + i * 3, t + 5 - i % 2, 1, 5, k.speck);
        }
      case '~':
        _rect(c, l + 5, t + 6, 1, 4, 9);
        _rect(c, l + 4, t + 3, 3, 3, 13);
        _rect(c, l + 5, t + 4, 1, 1, 7);
      case 'D':
        SpriteAtlas.instance.draw(c, SagaSprites.gate, l, t);
      case _:
        break;
    }
  }

  void _things(Canvas c, SagaLook k, StageLook s) {
    final map = sim.map;
    double cx((int, int) t) => (t.$1 + 0.5) * kSagaTile;
    double by((int, int) t) => (t.$2 + 1) * kSagaTile;
    final hop = (s.time * 3).floor().isEven ? 0.0 : 1.0;
    if (map.exit case final t?) {
      _put(c, SagaSprites.arch, cx(t), by(t));
    }
    if (map.inn case final t?) _put(c, SagaSprites.inn, cx(t), by(t), scale: 1.5);
    if (map.shop case final t?) _put(c, SagaSprites.shop, cx(t), by(t), scale: 1.5);
    for (final t in map.fires) {
      if (sim.lit == t) _rect(c, cx(t) - 11, by(t) - 16, 22, 20, 7, 0.2 + hop * 0.1);
      _put(c, SagaSprites.fire, cx(t), by(t) - hop);
    }
    for (final (i, t) in map.folk.indexed) {
      _put(c, SagaSprites.people[(i + sim.place) % 4], cx(t), by(t) - (i.isEven ? hop : 0));
    }
    for (final t in map.chests) {
      _put(c, SagaSprites.chest, cx(t), by(t) - 1);
    }
    for (final (x, y) in sim.brambles) {
      final (l, t) = (x * kSagaTile, y * kSagaTile);
      _rect(c, l + 1, t + 8, 10, 2, 0, 0.4);
      for (var i = 0; i < 4; i++) {
        _rect(c, l + 1 + i * 3, t + 4 - i % 2 * 2, 1, 6 + i % 2 * 2, 5);
        _rect(c, l + 2 + i * 2, t + 6 + i % 2 * 2, 2, 1, 15);
      }
    }
    if (!sim.key && map.key != null) _put(c, SagaSprites.key, cx(map.key!), by(map.key!) - 3 - hop);
    if (sim.stage.isPost) return;
    for (final (i, t) in map.secrets.indexed) {
      if (sim.secrets >> i & 1 == 1) continue;
      _put(c, SagaSprites.note, cx(t), by(t) - 1 - hop, paint: sim.run.found >> i & 1 == 1 ? _ghost : null);
    }
  }

  void _party(Canvas c, StageLook s) {
    final trail = sim.trail;
    for (var i = 2; i >= 0; i--) {
      final at = trail.length - 1 - i * 11;
      final (x, y) = i == 0
          ? (sim.body.cx, sim.body.cy)
          : (at >= 0 ? trail[at] : (sim.body.cx + (i == 1 ? -9 : 9), sim.body.cy + 4));
      final hop = sim.moving && ((sim.walked / 7).floor() + i).isEven ? 1.0 : 0.0;
      _rect(c, x - 5, y + 3, 10, 3, 0, 0.3);
      _put(c, SagaSprites.heroes[i], x, y + 5 - hop);
    }
  }

  // --- boxes ----------------------------------------------------------------------------------------

  void _box(Canvas c, double top, double height) {
    _rect(c, 2, top, 176, height, 4);
    _rect(c, 4, top + 2, 172, height - 4, 0);
  }

  void _menu(Canvas c, SagaMenu m) {
    _box(c, _panel - 2, _end - _panel + 2);
    _write(c, m.title, 9, _panel + 2, color: 7);
    final n = math.min(SagaMenu.shown, m.items.length);
    for (var i = 0; i < n; i++) {
      final at = m.first + i;
      final item = m.items[at];
      final y = SagaMenu.top + 12 + i * SagaMenu.row;
      if (at == m.index) {
        _rect(c, 6, y, 168, 10, 11);
        _rect(c, 9, y + 3, 3, 4, 4);
        _rect(c, 12, y + 4, 2, 2, 4);
      }
      _write(c, item.label, 18, y + 1, color: item.open ? 4 : 3);
      if (item.note.isNotEmpty) _write(c, item.note, 170, y + 1, color: item.open ? 7 : 3, right: true);
    }
    if (m.items.length > n) {
      final h = n * SagaMenu.row;
      _rect(c, 175, SagaMenu.top + 12, 2, h, 2);
      _rect(c, 175, SagaMenu.top + 12 + h * m.first / m.items.length, 2, h * n / m.items.length, 4);
    }
    final text = m.items[m.index].text;
    if (text.isNotEmpty) {
      _rect(c, 2, _panel - 16, 176, 14, 0, 0.85);
      _write(c, text, 8, _panel - 13);
    }
  }

  // --- battles -----------------------------------------------------------------------------------------

  void _battle(Canvas c, SagaLook k, SagaBattle b, StageLook s) {
    _rect(c, 0, 0, 180, 78, k.sky);
    _rect(c, 0, 0, 180, 30, 0, 0.25);
    for (var i = 0; i < 5; i++) {
      final h = 10.0 + (i * 17 + sim.place * 5) % 18;
      _rect(c, i * 40 - 10, 78 - h, 34, h, k.hill);
      _rect(c, i * 40 - 4, 74 - h, 22, 4, k.hill);
    }
    _rect(c, 0, 78, 180, _end - 78, k.ground);
    for (var i = 0; i < 26; i++) {
      _rect(c, (i * 47) % 180, 82.0 + (i * 29) % 96, 3, 1, k.speck, 0.8);
    }
    for (final t in const [(6.0, 82.0), (170.0, 84.0), (24.0, 80.0), (156.0, 80.0)]) {
      _put(c, SagaSprites.thickets[sim.world], t.$1, t.$2);
    }
    for (final f in b.foes) {
      _foe(c, b, f, s);
    }
    for (final h in b.heroes) {
      _hero(c, b, h, s);
    }
    final strike = b.strike;
    if (strike != null) _ring(c, b, strike, s);
    s.fx.paint(c);
    Mirror.whole(c, () => _panels(c, b));
  }

  void _panels(Canvas c, SagaBattle b) {
    final strike = b.strike;
    final boss = b.boss;
    if (boss != null) {
      _rect(c, 0, 0, 180, 32, 0, 0.7);
      hud.paint(c, sim);
      _weak(c, boss, 168, 24);
    }
    if (b.phase == BattlePhase.won) {
      final n = b.report.length;
      _box(c, 178, 68);
      for (final (i, l) in b.report.take(5).indexed) {
        _write(c, l, 9, 184.0 + i * 11, color: i == 0 ? 7 : 4);
      }
      if (n > 5) _write(c, '+${n - 5}', 170, 234, right: true);
      return;
    }
    if (b.menu != null) {
      _menu(c, b.menu!);
      return;
    }
    if (b.banner.isEmpty) return;
    _box(c, 196, 30);
    _write(c, b.banner, 9, b.banner.length > 24 ? 201 : 206, width: 164);
    if (strike != null) {
      final foes = strike.actor is FoeFighter;
      _write(c, foes ? 'A: DODGE' : 'A: HIT', 90 - (foes ? 28.0 : 21.0), 231, color: 7);
    }
  }

  void _weak(Canvas c, FoeFighter f, double x, double y) {
    if (f.kind.weak == Element.none) return;
    _rect(c, x - 5, y - 5, 11, 11, 0);
    SpriteAtlas.instance.draw(c, SagaSprites.elements[f.kind.weak.index - 1], x - 3, y - 3);
  }

  void _foe(Canvas c, SagaBattle b, FoeFighter f, StageLook s) {
    if (!f.up && f.flash == 0) return;
    final boss = f.boss != null;
    final sprite = boss ? SagaSprites.bosses[sim.place == 34 ? 6 : sim.world] : SagaSprites.foes[f.world][f.sort];
    final scale = boss ? 3.0 : (f.elite ? 2.5 : 2.0);
    final strike = b.strike;
    final acts = strike != null && identical(strike.actor, f);
    // Leans back, then lunges when the ring closes.
    final lunge = acts ? (strike.timer > strike.ring - 8 ? 14.0 : -math.min(6, strike.timer / 5)) : 0.0;
    final hop = (s.time * 2.5 + f.x / 30).floor().isEven ? 0.0 : 1.0;
    final shake = (f.gathered || (f.flash > 0 && !s.reduceMotion)) && sim.frame % 4 < 2 ? 1.0 : 0.0;
    final y = f.y + (boss ? 20 : 6);
    final w = sprite.spriteWidth * scale;
    _rect(c, f.x - w * 0.4, y - 2, w * 0.8, 5, 0, 0.3);
    _put(
      c,
      sprite,
      f.x + shake,
      y - hop + lunge,
      scale: scale,
      paint: f.flash > 7 ? _flash : (f.gathered ? _angry : (f.up ? null : _ghost)),
    );
    if (f.shell > 0) {
      // A lid from both sides.
      _rect(c, f.x - w / 2 - 5, y - 26, 3, 26, 3);
      _rect(c, f.x + w / 2 + 2, y - 26, 3, 26, 3);
      _rect(c, f.x - w / 2 - 5, y - 28, 9, 3, 4);
      _rect(c, f.x + w / 2 - 4, y - 28, 9, 3, 4);
    }
    if (f.soft > 0) _rect(c, f.x - 12, y + 9, 3, 3, 12);
    if (boss) return;
    _bar(c, f.x - 14, y + 5, 28, f.hp / f.maxHp, 8);
    _weak(c, f, f.x + 20, y + 5);
    _pointer(c, b, f, f.x, y - sprite.spriteHeight * scale - 10, s);
  }

  /// Marks who is chosen in a list of targets.
  void _pointer(Canvas c, SagaBattle b, Fighter f, double x, double y, StageLook s) {
    final m = b.menu;
    if (m == null || b.targets.isEmpty || !identical(b.targets[math.min(m.index, b.targets.length - 1)], f)) return;
    final hop = (s.time * 6).floor().isEven ? 0.0 : 2.0;
    _rect(c, x - 4, y + hop, 9, 2, 7);
    _rect(c, x - 2, y + 2 + hop, 5, 2, 7);
    _rect(c, x, y + 4 + hop, 1, 2, 7);
  }

  void _hero(Canvas c, SagaBattle b, HeroFighter h, StageLook s) {
    final strike = b.strike;
    final acts = strike != null && identical(strike.actor, h);
    final jump = acts ? math.sin(math.min(1, strike.timer / strike.ring) * math.pi) * 14 : 0.0;
    final step = identical(b.active, h) && b.phase == BattlePhase.choose ? 5.0 : 0.0;
    final hop = h.up && (s.time * 2.5 + h.slot).floor().isEven ? 0.0 : 1.0;
    _rect(c, h.x - 11, h.y - 1, 22, 4, 0, 0.3);
    _put(
      c,
      SagaSprites.heroes[h.slot],
      h.x,
      h.y - step - jump - (h.up ? hop : 0),
      scale: 2,
      paint: h.flash > 7 ? _flash : (h.up ? null : _ghost),
    );
    if (h.guards || h.wall > 0) {
      _rect(c, h.x - 15, h.y - 32, 2, 32, h.wall > 0 ? 12 : 11);
      _rect(c, h.x + 13, h.y - 32, 2, 32, h.wall > 0 ? 12 : 11);
    }
    if (h.strong > 0) _rect(c, h.x + 11, h.y - 38, 4, 4, 6);
    _bar(c, h.x - 16, h.y + 5, 32, h.hp / h.maxHp, 8);
    _bar(c, h.x - 16, h.y + 9, 32, h.state.mp / h.state.maxMp, 11);
    TinyDigits.draw(c, '${h.hp}', h.x, h.y + 13, pc(P.white));
    _pointer(c, b, h, h.x, h.y - 42, s);
  }

  void _ring(Canvas c, SagaBattle b, Strike k, StageLook s) {
    final left = k.seen;
    for (final t in k.targets) {
      if (!t.up) continue;
      final y = t.y - 12;
      _circle(c, t.x, y, 11, k.pressed != null ? 3 : 4, 28);
      if (left == null || (k.pressed != null && k.timing == Timing.none)) continue;
      final r = 11 + left * 0.75;
      final near = left <= 9;
      _circle(c, t.x, y, r, near ? 7 : (k.element == Element.none ? 4 : const [4, 5, 8, 11, 7][k.element.index]), 36);
    }
  }

  void _circle(Canvas c, double x, double y, double r, int color, int dots) {
    for (var i = 0; i < dots; i++) {
      final a = i * 2 * math.pi / dots;
      _rect(c, x + math.cos(a) * r - 1, y + math.sin(a) * r - 1, 2, 2, color);
    }
  }
}
