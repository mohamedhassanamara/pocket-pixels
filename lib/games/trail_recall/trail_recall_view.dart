import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_logic.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_sprites.dart';

class TrailRecallView extends StatefulWidget {
  const TrailRecallView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<TrailRecallView> createState() => TrailRecallViewState();
}

@visibleForTesting
class TrailRecallViewState extends GameLoopState<TrailRecallView> {
  late final TrailRecall game = TrailRecall(TrailRecallGenerator.generate(widget.config));

  static const left = 9.0;
  static const top = 62.0;
  double get cell => 162 / game.level.size;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    final before = game.phase;
    final e = game.update(dt);
    if (e == TrailEvent.step) {
      scope.sfx(chimes[(game.shown - 1) % chimes.length]);
    } else if (e == TrailEvent.finished) {
      _finish();
    }
    if (e != TrailEvent.none || before != game.phase || game.phase != TrailPhase.trace) setState(() {});
    scope.progress.value = game.progress;
  }

  Offset centerOf(int c) =>
      Offset(left + (c % game.level.size + 0.5) * cell, top + (c ~/ game.level.size + 0.5) * cell);

  void _touch(Offset p) {
    if (scope.paused.value) return;
    final x = ((p.dx - left) / cell).floor();
    final y = ((p.dy - top) / cell).floor();
    final n = game.level.size;
    if (x < 0 || y < 0 || x >= n || y >= n) return;
    // While dragging, only the middle of a tile counts, so cutting a corner
    // is not a mistake.
    final c = y * n + x;
    if ((p - centerOf(c)).distance > cell * 0.44) return;
    switch (game.touch(c)) {
      case TrailEvent.right:
        scope
          ..sfx(chimes[(game.found - 1) % chimes.length])
          ..haptic(Haptic.light);
      case TrailEvent.trailDone:
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.medium);
      case TrailEvent.wrong:
        scope
          ..sfx(Sfx.fail)
          ..haptic(Haptic.medium);
      case TrailEvent.none || TrailEvent.step || TrailEvent.ready || TrailEvent.finished:
        return;
    }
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
        stats: {'mistakes': game.mistakes, 'length': game.level.trails.last.length},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final line = switch (game.phase) {
      TrailPhase.show => game.wrongCell != null ? 'Watch once more' : 'Watch the trail',
      TrailPhase.trace => game.level.backwards ? 'Now walk it back' : 'Now walk it',
      TrailPhase.cheer || TrailPhase.done => 'Well walked!',
    };
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanDown: (d) => _touch(d.localPosition),
      onPanUpdate: (d) => _touch(d.localPosition),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(size: kGameSize, painter: _TrailPainter(this)),
          ),
          Positioned(
            left: 10,
            top: 16,
            child: PixelText('TRAIL ${game.round + 1}/${game.level.trails.length}', color: pc(P.lilac)),
          ),
          Positioned(right: 10, top: 16, child: PixelText('${game.trail.length} STEPS')),
          Positioned(
            left: 0,
            right: 0,
            top: 40,
            child: PixelText(line, align: TextAlign.center, color: pc(P.sand)),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 236,
            child: PixelText(
              game.mistakes == 0 ? '' : 'MISTAKES ${game.mistakes}',
              align: TextAlign.center,
              color: pc(P.grey),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrailPainter extends CustomPainter {
  _TrailPainter(this.v);

  final TrailRecallViewState v;
  static final Paint _p = pixelPaint();

  @override
  void paint(Canvas canvas, Size size) {
    void rect(double x, double y, double w, double h, int c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), _p..color = pc(c));
    rect(0, 0, 180, 320, P.navy);
    final g = v.game;
    final n = g.level.size;
    final cell = v.cell;
    for (var i = 0; i < n * n; i++) {
      final c = v.centerOf(i);
      final s = (cell - 4).floorToDouble();
      final x = (c.dx - s / 2).roundToDouble();
      final y = (c.dy - s / 2).roundToDouble();
      final wrong = g.wrongCell == i && g.phase == TrailPhase.show && g.shown == 0;
      rect(x, y, s, s, wrong ? P.red : P.ink);
      rect(x, y + s - 2, s, 2, P.slate);
      // Tufts of grass keep tiles apart from each other.
      rect(x + 3 + (i * 7) % 9, y + 4 + (i * 5) % 7, 2, 2, wrong ? P.white : P.forest);
    }
    final show = g.phase == TrailPhase.show;
    final count = show ? g.shown : g.found;
    final trail = show ? g.shownTrail : g.trail;
    final color = show ? P.sand : P.green;
    for (var i = 0; i < count; i++) {
      final a = v.centerOf(trail[i]);
      if (i > 0) {
        final b = v.centerOf(trail[i - 1]);
        final r = Rect.fromPoints(a, b).inflate(2);
        rect(r.left.roundToDouble(), r.top.roundToDouble(), r.width.roundToDouble(), r.height.roundToDouble(), color);
      }
      rect((a.dx - 5).roundToDouble(), (a.dy - 5).roundToDouble(), 10, 10, color);
    }
    // Later passes run over earlier ones: a crossing gets a little bridge.
    for (var i = 1; i < count - 1; i++) {
      if (trail.indexOf(trail[i]) == i) continue;
      final a = v.centerOf(trail[i]);
      final flat = (trail[i] - trail[i - 1]).abs() == 1;
      final (w, h) = flat ? (16.0, 2.0) : (2.0, 16.0);
      final (ox, oy) = flat ? (0.0, 5.0) : (5.0, 0.0);
      rect((a.dx - w / 2 - ox).roundToDouble(), (a.dy - h / 2 - oy).roundToDouble(), w, h, P.brown);
      rect((a.dx - w / 2 + ox).roundToDouble(), (a.dy - h / 2 + oy).roundToDouble(), w, h, P.brown);
    }
    if (count > 0) {
      final a = v.centerOf(trail[count - 1]);
      SpriteAtlas.instance.draw(canvas, TrailSprites.walker, (a.dx - 6).roundToDouble(), (a.dy - 9).roundToDouble());
    } else if (g.phase == TrailPhase.trace) {
      // The start is always given.
      final a = v.centerOf(trail.first);
      SpriteAtlas.instance.draw(canvas, TrailSprites.walker, (a.dx - 6).roundToDouble(), (a.dy - 9).roundToDouble());
    }
    if (show && g.shown == trail.length || g.phase == TrailPhase.cheer) {
      final a = v.centerOf(trail.last);
      SpriteAtlas.instance.draw(canvas, TrailSprites.flag, (a.dx + 4).roundToDouble(), (a.dy - 12).roundToDouble());
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) => true;
}
