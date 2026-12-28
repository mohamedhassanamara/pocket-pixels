import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_logic.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_sprites.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class LaserMirrorsView extends StatefulWidget {
  const LaserMirrorsView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<LaserMirrorsView> createState() => LaserMirrorsViewState();
}

@visibleForTesting
class LaserMirrorsViewState extends GameLoopState<LaserMirrorsView> {
  late final LaserMirrors game = LaserMirrors(LaserGenerator.generate(widget.config), tight: widget.config.tight(0.35));
  final ValueNotifier<int> _frame = ValueNotifier(0);
  double _finishIn = -1;

  double get cell => (168 / (game.level.cols + 0.5)).floorToDouble();

  /// The light box stands left of the field.
  double get left => ((180 - cell * game.level.cols) / 2 + 5).roundToDouble();
  double get top => 40 + ((212 - cell * game.level.rows) / 2).roundToDouble();

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void dispose() {
    _frame.dispose();
    super.dispose();
  }

  @override
  void tick(double dt) {
    if (_finishIn > 0) {
      _finishIn -= dt;
      if (_finishIn <= 0) _finish();
    }
    _frame.value++;
  }

  Offset centerOf(int i) =>
      Offset(left + (i % game.level.cols + 0.5) * cell, top + (i ~/ game.level.cols + 0.5) * cell);

  void _tap(Offset p) {
    if (scope.paused.value || game.solved) return;
    final x = ((p.dx - left) / cell).floor();
    final y = ((p.dy - top) / cell).floor();
    if (x < 0 || y < 0 || x >= game.level.cols || y >= game.level.rows) return;
    final before = game.litCrystals;
    final i = y * game.level.cols + x;
    if (!game.tap(i)) {
      if (game.level.kinds[i] == LaserKind.socket) scope.sfx(Sfx.bump);
      return;
    }
    if (game.solved) {
      scope
        ..sfx(Sfx.success)
        ..haptic(Haptic.medium);
      _finishIn = 1.1;
    } else if (game.litCrystals > before) {
      scope
        ..sfx(chimes[(game.litCrystals - 1).clamp(0, 4)])
        ..haptic(Haptic.light);
    } else {
      scope.sfx(Sfx.tap);
    }
    scope.progress.value = game.litCrystals / game.level.crystals;
    setState(() {});
  }

  void _finish() {
    stopLoop();
    widget.onFinish(
      LevelResult(
        completed: true,
        stars: game.stars,
        score: game.score,
        time: scope.elapsed,
        stats: {'taps': game.taps, 'best': game.level.best},
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _tap(d.localPosition),
          child: CustomPaint(size: kGameSize, painter: _LaserPainter(this, _frame)),
        ),
      ),
      Positioned(left: 6, top: 8, child: PixelText('LIT ${game.litCrystals}/${game.level.crystals}')),
      Positioned(right: 6, top: 8, child: PixelText('TAPS ${game.taps}', color: pc(P.grey))),
      Positioned(left: 6, top: 24, child: PixelText('Three stars: ${game.threeStars}', size: 7, color: pc(P.sand))),
      if (game.level.tray > 0)
        Positioned(
          left: 6,
          top: 256,
          child: Row(
            children: [
              PixelText('MIRRORS', color: pc(P.sand)),
              const SizedBox(width: 6),
              for (var i = 0; i < game.level.tray; i++)
                Opacity(
                  opacity: i < game.loose ? 1 : 0.2,
                  child: const CustomPaint(size: Size(18, 16), painter: _Loose()),
                ),
            ],
          ),
        ),
    ],
  );
}

class _Loose extends CustomPainter {
  const _Loose();

  @override
  void paint(Canvas canvas, Size size) => SpriteAtlas.instance.draw(canvas, LaserSprites.mirrorUp, 0, 0);

  @override
  bool shouldRepaint(_Loose old) => false;
}

class _LaserPainter extends CustomPainter {
  _LaserPainter(this.v, Listenable repaint) : super(repaint: repaint);

  final LaserMirrorsViewState v;
  static final Paint _p = pixelPaint();

  @override
  void paint(Canvas canvas, Size size) {
    final g = v.game;
    final l = g.level;
    final s = v.cell;
    canvas.drawRect(const Rect.fromLTWH(0, 0, 180, 320), _p..color = pc(P.navy));
    for (var i = 0; i < l.kinds.length; i++) {
      final r = Rect.fromLTWH(v.left + i % l.cols * s, v.top + i ~/ l.cols * s, s - 1, s - 1);
      canvas.drawRect(r, _p..color = pc(P.ink));
      if (l.kinds[i] == LaserKind.socket) {
        _p.color = pc(P.slate);
        strokeRectPx(canvas, r.deflate(3), _p);
        canvas.drawRect(Rect.fromCenter(center: v.centerOf(i), width: 4, height: 4), _p);
      } else if (l.kinds[i] == LaserKind.mirror || l.kinds[i] == LaserKind.splitter) {
        canvas.drawRect(r.deflate(1), _p..color = Color.lerp(pc(P.ink), pc(P.slate), 0.5)!);
      }
    }
    void piece(Sprite sprite, Offset c) =>
        SpriteAtlas.instance.draw(canvas, sprite, (c.dx - 8).roundToDouble(), (c.dy - 8).roundToDouble());
    for (final (i, k) in l.kinds.indexed) {
      if (k == LaserKind.block) piece(LaserSprites.block, v.centerOf(i));
    }
    _beam(canvas, 5, pc(P.red).withValues(alpha: 0.3));
    _beam(canvas, 3, pc(P.red));
    _beam(canvas, 1, pc(P.white));
    // Sparks run along the beam.
    if (!v.scope.reduceMotion) {
      _p.color = pc(P.yellow);
      final n = g.beam.length;
      for (var k = 0; k < 3; k++) {
        final t = (v.loopTime * 5 + k * n / 3) % n;
        final c = v.centerOf(g.beam[t.floor()].cell);
        canvas.drawRect(
          Rect.fromCenter(center: Offset(c.dx.roundToDouble(), c.dy.roundToDouble()), width: 3, height: 3),
          _p,
        );
      }
    }
    for (final (i, k) in l.kinds.indexed) {
      final c = v.centerOf(i);
      switch (k) {
        case LaserKind.mirror:
          piece(g.lean[i] == 0 ? LaserSprites.mirrorUp : LaserSprites.mirrorDown, c);
        case LaserKind.socket:
          if (g.lean[i] >= 0) piece(g.lean[i] == 0 ? LaserSprites.mirrorUp : LaserSprites.mirrorDown, c);
        case LaserKind.splitter:
          piece(g.lean[i] == 0 ? LaserSprites.splitterUp : LaserSprites.splitterDown, c);
        case LaserKind.crystal:
          piece(g.isLit(i) ? LaserSprites.crystalLit : LaserSprites.crystal, c);
        case LaserKind.empty || LaserKind.block:
          break;
      }
    }
    piece(LaserSprites.source, Offset(v.left - 7, v.centerOf(l.source * l.cols).dy + 1));
  }

  static const _d = [Offset(0, -1), Offset(1, 0), Offset(0, 1), Offset(-1, 0)];

  void _beam(Canvas canvas, double w, Color color) {
    _p.color = color;
    final half = v.cell / 2;
    for (final s in v.game.beam) {
      final c = v.centerOf(s.cell);
      _leg(canvas, c - _d[s.inDir] * half, c - _d[s.inDir] * (s.outDir == null ? 7 : 0), w);
      if (s.outDir != null) _leg(canvas, c, c + _d[s.outDir!] * half, w);
    }
  }

  void _leg(Canvas canvas, Offset a, Offset b, double w) {
    final r = Rect.fromPoints(a, b).inflate(w / 2);
    canvas.drawRect(
      Rect.fromLTRB(r.left.roundToDouble(), r.top.roundToDouble(), r.right.roundToDouble(), r.bottom.roundToDouble()),
      _p,
    );
  }

  @override
  bool shouldRepaint(_LaserPainter old) => true;
}
