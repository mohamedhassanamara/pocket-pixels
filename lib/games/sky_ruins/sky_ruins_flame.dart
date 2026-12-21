import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/sprites.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_backdrop.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_body.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_controls.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_level.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_sprites.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_world.dart';

/// Renders a [SkyWorld] and turns its events into sound and juice. Nothing is
/// allocated in [update] or [render].
class SkyRuinsFlame extends FlameGame {
  SkyRuinsFlame({
    required this.sim,
    required this.controls,
    required this.theme,
    required this.look,
    required this.seed,
    required this.reduceMotion,
    required this.onFeedback,
    required this.onStatus,
    required this.onDone,
  });

  final SkyWorld sim;
  final SkyControls controls;
  final RuinTheme theme;
  final HeroLook look;
  final int seed;
  final bool reduceMotion;
  final void Function(Sfx sfx, Haptic? haptic) onFeedback;

  /// Called when the gem count, hint or outcome text changes.
  final void Function() onStatus;
  final void Function() onDone;

  static const viewW = 180.0;
  static const top = 14.0;
  static const viewH = 240.0;

  static const _hud = ui.Rect.fromLTWH(0, 0, viewW, top);
  static const _panel = ui.Rect.fromLTWH(0, top + viewH, viewW, 66);
  static const _field = ui.Rect.fromLTWH(0, top, viewW, viewH);

  final ui.Paint _p = ui.Paint()
    ..isAntiAlias = false
    ..filterQuality = ui.FilterQuality.none;
  final ui.Paint _fill = ui.Paint()..isAntiAlias = false;

  late final ui.Image _far = SkyBackdrop.far(theme, seed);
  late final List<ui.Image> _chunks = SkyBackdrop.tiles(sim.level, theme);
  late ui.Image _heroIdle;
  late ui.Image _heroWalk;
  late ui.Image _heroIdleLeft;
  late ui.Image _heroWalkLeft;
  late ui.Image _gemA;
  late ui.Image _gemB;
  late ui.Image _foeA;
  late ui.Image _foeB;
  late ui.Image _doorShut;
  late ui.Image _doorOpen;
  late ui.Image _puff;
  late ui.Image _puffSmall;
  late ui.Image _heart;
  late ui.Image _arrowLeft;
  late ui.Image _arrowRight;
  late ui.Image _arrowUp;

  double _clock = 0;
  double _camera = 0;
  double _shake = 0;
  double _finishIn = -1;
  bool _facingLeft = false;
  bool _done = false;
  bool _hinting = false;

  @override
  ui.Color backgroundColor() => pc(P.navy);

  @override
  Future<void> onLoad() async {
    final atlas = SpriteAtlas.instance;
    _heroIdle = atlas.image(look.idle);
    _heroWalk = atlas.image(look.walk);
    _heroIdleLeft = atlas.image(look.idleLeft);
    _heroWalkLeft = atlas.image(look.walkLeft);
    _gemA = atlas.image(SkySprites.gem[0]);
    _gemB = atlas.image(SkySprites.gem[1]);
    _foeA = atlas.image(SkySprites.grumble[0]);
    _foeB = atlas.image(SkySprites.grumble[1]);
    _doorShut = atlas.image(SkySprites.doorShut);
    _doorOpen = atlas.image(SkySprites.doorOpen);
    _puff = atlas.image(SkySprites.puff);
    _puffSmall = atlas.image(SkySprites.puffSmall);
    _heart = atlas.image(Sprites.heart);
    _arrowLeft = atlas.image(SkySprites.arrowLeft);
    _arrowRight = atlas.image(SkySprites.arrowRight);
    _arrowUp = atlas.image(SkySprites.arrowUp);
    _camera = _cameraTarget();
  }

  @override
  void onRemove() {
    _far.dispose();
    for (final c in _chunks) {
      c.dispose();
    }
    super.onRemove();
  }

  double _cameraTarget() {
    final ahead = _facingLeft ? -14 : 14;
    final max = sim.level.grid.width - viewW;
    return (sim.body.centerX + ahead - viewW / 2).clamp(0.0, max);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_done) return;
    final step = dt.clamp(0.0, 0.05);
    _clock += step;
    if (_shake > 0) _shake -= step;
    sim
      ..dir = controls.dir
      ..jumpHeld = controls.holds(SkyControls.jumpButton)
      ..step(step);
    if (sim.dir != 0) _facingLeft = sim.dir < 0;
    _camera += (_cameraTarget() - _camera) * (step * 7).clamp(0.0, 1.0);
    _feedback();
    if (sim.mode != SkyMode.playing) {
      if (_finishIn < 0) {
        _finishIn = 0.9;
        onStatus();
      }
      _finishIn -= step;
      if (_finishIn <= 0) {
        _done = true;
        pauseEngine();
        onDone();
      }
    }
  }

  void _feedback() {
    if (sim.evHurt) {
      if (!reduceMotion) _shake = 0.25;
      onFeedback(Sfx.bump, Haptic.heavy);
    } else if (sim.evStomp) {
      onFeedback(Sfx.pop, Haptic.medium);
    } else if (sim.evGems > 0) {
      onFeedback(Sfx.star, Haptic.light);
    } else if (sim.evDouble) {
      onFeedback(Sfx.whoosh, null);
    } else if (sim.evJump) {
      onFeedback(Sfx.tick, null);
    }
    final hint = sim.lockedHint > 0;
    if (sim.evGems > 0 || hint != _hinting) {
      _hinting = hint;
      onStatus();
    }
    sim.clearEvents();
  }

  void _image(ui.Canvas c, ui.Image img, double x, double y) {
    c
      ..save()
      ..translate(x.roundToDouble(), y.roundToDouble())
      ..drawImage(img, ui.Offset.zero, _p)
      ..restore();
  }

  @override
  void render(ui.Canvas canvas) {
    super.render(canvas);
    final cam = _camera.roundToDouble();
    canvas
      ..save()
      ..clipRect(_field, doAntiAlias: false)
      ..translate(0, top);
    if (_shake > 0) {
      final f = (_clock * 60).floor();
      canvas.translate(((f * 7) % 3 - 1) * 2, ((f * 13) % 3 - 1) * 2);
    }
    // Backdrop scrolls at a third of the speed (or stays put).
    final shift = reduceMotion ? 0.0 : -((cam / 3) % SkyBackdrop.farWidth);
    _image(canvas, _far, shift, 0);
    _image(canvas, _far, shift + SkyBackdrop.farWidth, 0);
    canvas.translate(-cam, 0);
    const chunkW = SkyBackdrop.chunkCols * 12;
    for (var i = cam ~/ chunkW; i < _chunks.length && i * chunkW < cam + viewW; i++) {
      _image(canvas, _chunks[i], (i * chunkW).toDouble(), 0);
    }
    _things(canvas, cam);
    _hero(canvas);
    canvas.restore();
    _chrome(canvas);
  }

  void _things(ui.Canvas c, double cam) {
    final level = sim.level;
    _image(c, sim.exitOpen ? _doorOpen : _doorShut, level.exitCol * Tile.size - 2, SkyGrid.groundRow * Tile.size - 24);
    final spin = !reduceMotion && (_clock * 4).floor().isOdd;
    for (var i = 0; i < level.gems.length; i++) {
      if (sim.gemTaken[i]) continue;
      final x = level.gems[i].col * Tile.size + 2;
      if (x < cam - 12 || x > cam + viewW) continue;
      _image(c, spin ? _gemB : _gemA, x, level.gems[i].row * Tile.size + 2);
    }
    for (var i = 0; i < sim.foes.length; i++) {
      final f = sim.foes[i];
      if (f.x < cam - 14 || f.x > cam + viewW) continue;
      if (f.alive) {
        _image(c, (_clock * 5).floor().isEven ? _foeA : _foeB, f.x, f.y);
      } else if (f.poof > 0) {
        f.poof > 0.12 ? _image(c, _puff, f.x, f.y) : _image(c, _puffSmall, f.x + 3, f.y + 2);
      }
    }
  }

  void _hero(ui.Canvas c) {
    final b = sim.body;
    // Blink while safe after a bump.
    if (sim.safe > 0 && !reduceMotion && (_clock * 12).floor().isOdd) return;
    final moving = b.grounded && sim.dir != 0;
    final stride = !b.grounded || (moving && (_clock * 9).floor().isEven);
    final left = b.wall != 0 ? b.wall > 0 : _facingLeft;
    final img = left ? (stride ? _heroWalkLeft : _heroIdleLeft) : (stride ? _heroWalk : _heroIdle);
    _image(c, img, b.centerX - (left ? 9 : 7), b.bottom - 16);
    if (b.wall != 0) _image(c, _puffSmall, b.wall > 0 ? b.x + SkyPhysics.heroW - 2 : b.x - 2, b.y - 2);
  }

  void _chrome(ui.Canvas c) {
    _fill.color = pc(P.navy);
    c
      ..drawRect(_hud, _fill)
      ..drawRect(_panel, _fill);
    for (var i = 0; i < sim.hearts; i++) {
      _image(c, _heart, 4.0 + i * 9, 4);
    }
    _image(c, _gemA, 116, 3);
    _button(c, SkyControls.left, _arrowLeft, SkyControls.leftButton);
    _button(c, SkyControls.right, _arrowRight, SkyControls.rightButton);
    _button(c, SkyControls.jump, _arrowUp, SkyControls.jumpButton);
  }

  void _button(ui.Canvas c, ui.Rect r, ui.Image icon, int id) {
    final held = controls.holds(id);
    c
      ..save()
      ..translate(r.left, r.top);
    _box(c, r.width, r.height, P.white);
    c.translate(1, 1);
    _box(c, r.width - 2, r.height - 2, held ? P.teal : P.blue);
    c
      ..translate(((r.width - 2) / 2 - 10).floorToDouble(), ((r.height - 2) / 2 - 8).floorToDouble())
      ..scale(2)
      ..drawImage(icon, ui.Offset.zero, _p)
      ..restore();
  }

  void _box(ui.Canvas c, double w, double h, int color) {
    _fill.color = pc(color);
    c
      ..save()
      ..scale(w, h)
      ..drawRect(_unit, _fill)
      ..restore();
  }

  static const _unit = ui.Rect.fromLTWH(0, 0, 1, 1);
}
