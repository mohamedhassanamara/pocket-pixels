import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_logic.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_sprites.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class KoiPondView extends StatefulWidget {
  const KoiPondView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<KoiPondView> createState() => _KoiPondViewState();
}

class _KoiPondViewState extends GameLoopState<KoiPondView> {
  late final KoiPond pond = KoiPond(KoiPondGenerator.generate(widget.config));

  /// Repaints the pond each frame without rebuilding widgets.
  final ValueNotifier<int> _frame = ValueNotifier(0);
  late final ui.Image _water = _renderWater();
  bool _finished = false;
  double _finishIn = -1;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void dispose() {
    _frame.dispose();
    _water.dispose();
    super.dispose();
  }

  @override
  void tick(double dt) {
    final event = pond.update(dt);
    switch (event) {
      case PondEvent.none:
        break;
      case PondEvent.ate:
        scope.sfx(chimes[pond.fed % 3]);
        setState(() {});
      case PondEvent.home:
        scope
          ..sfx(pond.done ? Sfx.chime5 : Sfx.chime4)
          ..haptic(Haptic.light);
        scope.progress.value = pond.progress;
        setState(() {});
    }
    if (pond.done && _finishIn < 0) _finishIn = 1.4;
    if (_finishIn > 0) {
      _finishIn -= dt;
      if (_finishIn <= 0) _finish();
    }
    _frame.value++;
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    stopLoop();
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: KoiPondGenerator.stars(),
        score: KoiPondGenerator.score(home: pond.homeCount, fed: pond.fed),
        time: scope.elapsed,
        stats: {'fed': pond.fed, 'home': pond.homeCount},
      ),
    );
  }

  void _tap(Offset p) {
    if (_finished || scope.paused.value) return;
    if (pond.tap(p.dx, p.dy)) scope.sfx(Sfx.pop);
  }

  static ui.Image _renderWater() {
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder);
    final p = pixelPaint(pc(P.navy));
    c.drawRect(const Rect.fromLTWH(0, 0, 180, 320), p);
    p.color = pc(P.teal);
    c.drawRect(const Rect.fromLTWH(0, kPondTop, 180, kPondBottom - kPondTop), p);
    // Bank: a row of uneven sand stones along the top edge.
    p.color = pc(P.brown);
    c.drawRect(const Rect.fromLTWH(0, kPondTop - 1, 180, 4), p);
    p.color = pc(P.sand);
    for (var x = 0; x < 180; x += 12) {
      c.drawRect(Rect.fromLTWH(x + 1, kPondTop - 2, 10, 4 + (x ~/ 12) % 2), p);
    }
    // Still-water glints and a few deeper dashes.
    final rng = SeededRng(11);
    for (var i = 0; i < 30; i++) {
      final x = rng.range(4, 168).toDouble();
      final y = kPondTop + 10 + i * 9.0;
      p.color = pc(i % 4 == 0 ? P.white : P.blue);
      c.drawRect(Rect.fromLTWH(x, y, i % 4 == 0 ? 3 : 5, 1), p);
      if (i % 4 != 0) c.drawRect(Rect.fromLTWH(x + 3, y + 1, 4, 1), p);
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(180, 320);
    picture.dispose();
    return image;
  }

  @override
  Widget build(BuildContext context) {
    final endless = pond.level.endless;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _tap(d.localPosition),
            child: CustomPaint(
              size: kGameSize,
              painter: _PondPainter(
                pond,
                _water,
                _frame,
                symbols: scope.shapeMode && !endless,
                reduceMotion: scope.reduceMotion,
              ),
            ),
          ),
        ),
        Positioned(
          left: 6,
          top: 8,
          child: IgnorePointer(
            child: PixelText(endless ? 'FED ${pond.fed}' : 'HOME ${pond.homeCount}/${pond.koi.length}'),
          ),
        ),
        if (endless)
          Positioned(
            right: 4,
            top: 2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _finish,
              child: Container(
                width: 44,
                height: 22,
                alignment: Alignment.center,
                color: pc(P.teal),
                child: PixelText('DONE', color: pc(P.navy)),
              ),
            ),
          ),
      ],
    );
  }
}

class _PondPainter extends CustomPainter {
  _PondPainter(this.pond, this.water, Listenable repaint, {required this.symbols, required this.reduceMotion})
    : _koi = [for (final k in pond.koi) KoiSprites.of(kKoiColors[k.color])],
      super(repaint: repaint);

  final KoiPond pond;
  final ui.Image water;
  final bool symbols;
  final bool reduceMotion;
  final List<KoiSprites> _koi;
  final Paint _plain = pixelPaint();
  final Paint _plate = pixelPaint(pc(P.navy));
  final Color _symbolColor = pc(P.white);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImage(water, Offset.zero, _plain);
    final atlas = SpriteAtlas.instance;
    for (final r in pond.ripples) {
      if (!r.active) continue;
      final i = (r.age / KoiPond.rippleLife * pondRings.length).floor().clamp(0, pondRings.length - 1);
      final ring = pondRings[reduceMotion ? 1 : i];
      _centered(canvas, atlas, ring, r.x, r.y);
    }
    for (final f in pond.food) {
      if (f.active) _centered(canvas, atlas, pondFood, f.x, f.y);
    }
    for (final (i, k) in pond.koi.indexed) {
      final facing = (k.heading / (math.pi / 4)).round() & 7;
      final beat = k.speed > 12 ? 8 : 3;
      _centered(canvas, atlas, _koi[i].facing(facing, (k.phase * beat).floor()), k.x, k.y);
    }
    for (final s in pond.level.rocks) {
      _centered(canvas, atlas, pondRock, s.x, s.y);
    }
    for (final (i, s) in pond.level.lilies.indexed) {
      _centered(canvas, atlas, lilyPad, s.x, s.y + 2);
      _centered(canvas, atlas, _koi[i].flower[pond.bloom[i]], s.x, s.y);
      if (symbols) _tag(canvas, i, s.x, s.y + 15);
    }
    if (symbols) {
      for (final k in pond.koi) {
        if (!k.home) _tag(canvas, k.color, k.x, k.y - 14);
      }
    }
  }

  void _tag(Canvas canvas, int color, double x, double y) {
    final left = (x - 5).roundToDouble().clamp(0.0, 170.0);
    final top = (y - 5).roundToDouble().clamp(kPondTop + 3, 310.0);
    canvas.drawRect(Rect.fromLTWH(left, top, 10, 10), _plate);
    drawSymbol(canvas, kKoiSymbols[color], left + 1, top + 1, color: _symbolColor);
  }

  static void _centered(Canvas canvas, SpriteAtlas atlas, Sprite s, double x, double y) {
    atlas.draw(canvas, s, (x - s.spriteWidth / 2).roundToDouble(), (y - s.spriteHeight / 2).roundToDouble());
  }

  @override
  bool shouldRepaint(_PondPainter old) => true;
}
