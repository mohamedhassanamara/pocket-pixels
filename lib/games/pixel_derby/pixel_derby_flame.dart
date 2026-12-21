import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_logic.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_motion.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_sprites.dart';

/// The side-scrolling race. Draws a [DerbyMotion]; it never decides anything.
class DerbyFlame extends FlameGame {
  DerbyFlame({
    required this.motion,
    required this.pick,
    required this.reduceMotion,
    required this.onMark,
    required this.onDone,
  });

  final DerbyMotion motion;

  /// The horse the player backed.
  final int pick;
  final bool reduceMotion;

  /// Called when the field passes commentary mark [DerbyTalk.marks].
  final void Function(int mark) onMark;
  final VoidCallback onDone;

  static const width = 180.0;
  static const height = 188.0;
  static const laneTop = 56.0;
  static const laneHeight = 22.0;
  static const fastRate = 4.0;

  /// Where the pace line sits on screen while the camera follows.
  static const _lead = 126.0;
  static const _tile = 180.0;
  static const _src = Rect.fromLTWH(0, 0, 22, 16);
  static const _markerSrc = Rect.fromLTWH(0, 0, 7, 4);
  static const _markerDst = Rect.fromLTWH(-13, -5, 7, 4);
  static const _dst = Rect.fromLTWH(-22, 0, 22, 16);
  static const _dust = Rect.fromLTWH(-25, 14, 2, 1);
  static const _dust2 = Rect.fromLTWH(-28, 12, 1, 1);
  static const _gait = [0, 1, 2, 1];

  final Paint _paint = pixelPaint();
  final Paint _dustPaint = pixelPaint(pc(P.sand));
  late final List<List<ui.Image>> _horses;
  late final ui.Image _marker;
  ui.Picture? _sky;
  ui.Picture? _trees;
  ui.Picture? _turf;
  ui.Picture? _line;

  bool fast = false;
  int _mark = 0;
  double _afterFinish = 0;
  bool _done = false;

  @override
  Color backgroundColor() => pc(P.forest);

  @override
  Future<void> onLoad() async {
    final atlas = SpriteAtlas.instance;
    _horses = [
      for (final h in DerbySprites.horses) [for (final s in h) atlas.image(s)],
    ];
    _marker = atlas.image(DerbySprites.marker);
    _sky = _record(_paintSky);
    _trees = _record(_paintTrees);
    _turf = _record(_paintTurf);
    _line = _record(_paintLine);
  }

  @override
  void onRemove() {
    _sky?.dispose();
    _trees?.dispose();
    _turf?.dispose();
    _line?.dispose();
    _sky = _trees = _turf = _line = null;
    super.onRemove();
  }

  static ui.Picture _record(void Function(Canvas c) paint) {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder));
    return recorder.endRecording();
  }

  static void _paintSky(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 0, width, 50), pixelPaint(pc(P.blue)));
    final atlas = SpriteAtlas.instance;
    atlas
      ..draw(c, DerbySprites.cloud, 24, 7)
      ..draw(c, DerbySprites.cloud, 96, 14)
      ..draw(c, DerbySprites.cloud, 146, 5);
  }

  static void _paintTrees(Canvas c) {
    c.drawRect(const Rect.fromLTWH(0, 38, _tile, 12), pixelPaint(pc(P.green)));
    for (final x in const [4.0, 26.0, 61.0, 74.0, 112.0, 139.0, 163.0]) {
      SpriteAtlas.instance.draw(c, DerbySprites.tree, x, x % 2 == 0 ? 30 : 32);
    }
  }

  static void _paintTurf(Canvas c) {
    final p = pixelPaint(pc(P.white));
    c.drawRect(const Rect.fromLTWH(0, 46, _tile, 2), p);
    for (var x = 0.0; x < _tile; x += 20) {
      c.drawRect(Rect.fromLTWH(x, 46, 2, 8), p);
    }
    p.color = pc(P.forest);
    c.drawRect(const Rect.fromLTWH(0, laneTop - 2, _tile, laneHeight * derbyHorses), p);
    p.color = pc(P.green);
    for (var l = 0; l < derbyHorses; l++) {
      final y = laneTop - 2 + l * laneHeight;
      for (var x = 0.0; x < _tile; x += 12) {
        c.drawRect(Rect.fromLTWH(x, y, 6, 1), p);
      }
    }
  }

  static void _paintLine(Canvas c) {
    final p = pixelPaint();
    for (var y = 0; y < derbyHorses * laneHeight / 4; y++) {
      for (var x = 0; x < 2; x++) {
        p.color = pc((x + y).isEven ? P.white : P.navy);
        c.drawRect(Rect.fromLTWH(x * 4.0, laneTop - 2 + y * 4.0, 4, 4), p);
      }
    }
    p.color = pc(P.white);
    c.drawRect(const Rect.fromLTWH(3, 26, 2, 28), p);
    p.color = pc(P.red);
    c.drawRect(const Rect.fromLTWH(5, 26, 14, 9), p);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_done) return;
    motion.advance((dt > 0.05 ? 0.05 : dt) * (fast ? fastRate : 1));
    while (_mark < DerbyTalk.marks.length && motion.share >= DerbyTalk.marks[_mark]) {
      motion.rank();
      onMark(_mark);
      _mark++;
    }
    if (motion.allHome) {
      _afterFinish += dt;
      if (_afterFinish > 0.7) {
        _done = true;
        onDone();
      }
    }
  }

  void _scroll(Canvas canvas, ui.Picture tile, double offset) {
    final x = -(offset % _tile).floorToDouble();
    canvas
      ..save()
      ..translate(x, 0)
      ..drawPicture(tile)
      ..translate(_tile, 0)
      ..drawPicture(tile)
      ..restore();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final sky = _sky;
    if (sky == null) return;
    var camera = motion.paceX - _lead;
    if (camera < -40) camera = -40;
    const end = DerbyMotion.track - 140;
    if (camera > end) camera = end;
    camera = camera.floorToDouble();
    canvas.drawPicture(sky);
    _scroll(canvas, _trees!, reduceMotion ? 0 : camera * 0.3);
    _scroll(canvas, _turf!, camera);
    canvas
      ..save()
      ..translate(-camera - 8, 0)
      ..drawPicture(_line!)
      ..translate(DerbyMotion.track + 8, 0)
      ..drawPicture(_line!)
      ..restore();
    for (var h = 0; h < derbyHorses; h++) {
      final x = motion.x[h].floorToDouble() - camera;
      final step = ((motion.x[h] / 9).floor() + h) % 4;
      canvas
        ..save()
        ..translate(x, laneTop + h * laneHeight + (step == 2 ? 0 : 1));
      if (!reduceMotion && motion.time > 0.5) {
        if (step.isEven) canvas.drawRect(_dust, _dustPaint);
        if (step == 1) canvas.drawRect(_dust2, _dustPaint);
      }
      canvas.drawImageRect(_horses[h][_gait[step]], _src, _dst, _paint);
      if (h == pick) canvas.drawImageRect(_marker, _markerSrc, _markerDst, _paint);
      canvas.restore();
    }
  }
}
