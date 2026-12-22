import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/market_list/market_list_logic.dart';
import 'package:pocket_pixels/games/market_list/market_list_sprites.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class MarketListView extends StatefulWidget {
  const MarketListView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<MarketListView> createState() => _MarketListViewState();
}

class _MarketListViewState extends GameLoopState<MarketListView> {
  late final MarketLogic logic = MarketLogic(MarketGenerator.generate(widget.config, foodCount: Foods.count));
  late final _Shelf shelf = _Shelf(logic.level.cols, logic.level.rows);
  double _finishTimer = -1;
  int _lastStep = -1;

  static const readyButton = Rect.fromLTWH(50, 290, 80, 22);

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void tick(double dt) {
    var dirty = shakeOffset != Offset.zero;
    if (logic.phase == MarketPhase.memorize) {
      if (logic.tick(dt)) scope.sfx(Sfx.whoosh);
      final s = (logic.memoElapsed * 4).floor();
      if (s != _lastStep) {
        _lastStep = s;
        dirty = true;
      }
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) _finish();
    }
    if (dirty) setState(() {});
  }

  void _finish() {
    stopLoop();
    final ok = logic.phase == MarketPhase.done;
    final time = scope.elapsed;
    widget.onFinish(
      LevelResult(
        completed: ok,
        stars: ok ? MarketLogic.stars(logic.mistakes) : 0,
        score: ok ? MarketLogic.score(logic.level, logic.mistakes, time) : 0,
        time: time,
        stats: {'mistakes': logic.mistakes, 'items': logic.level.list.length},
      ),
    );
  }

  void _tap(Offset p) {
    if (logic.phase == MarketPhase.memorize) {
      if (readyButton.inflate(4).contains(p) && logic.ready()) {
        scope.sfx(Sfx.select);
        setState(() {});
      }
      return;
    }
    final slot = shelf.hit(p);
    if (slot == null) return;
    final outcome = logic.pick(slot);
    switch (outcome) {
      case PickOutcome.ignored:
        return;
      case PickOutcome.correct:
        scope
          ..sfx(chimes[(logic.picked.length - 1) % chimes.length])
          ..haptic(Haptic.light);
      case PickOutcome.cleared:
        scope
          ..sfx(Sfx.success)
          ..haptic(Haptic.medium);
        _finishTimer = 0.8;
      case PickOutcome.wrong:
      case PickOutcome.outOfOrder:
        scope
          ..sfx(Sfx.bump)
          ..haptic(Haptic.heavy);
        shake(1.5);
      case PickOutcome.failed:
        scope
          ..sfx(Sfx.fail)
          ..haptic(Haptic.heavy);
        shake(1.5);
        _finishTimer = 0.9;
    }
    scope.progress.value = logic.picked.length / logic.level.list.length;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final memo = logic.phase == MarketPhase.memorize;
    final level = logic.level;
    final ordered = level.ordered;
    final children = <Widget>[
      CustomPaint(size: kGameSize, painter: _MarketPainter(logic, shelf, shakeOffset)),
      Positioned(
        top: 12,
        left: 0,
        right: 0,
        child: PixelText(
          memo
              ? (ordered ? 'REMEMBER ORDER' : 'REMEMBER')
              : (level.backwards ? 'LAST ONE FIRST' : (ordered ? 'PICK IN ORDER' : 'PICK THEM')),
          align: TextAlign.center,
          color: pc(memo ? P.lilac : P.white),
        ),
      ),
    ];
    if (memo) {
      for (final (i, food) in level.list.indexed) {
        children.add(Positioned(top: 50 + i * 28.0, left: 70, child: PixelText(Foods.names[food])));
        if (ordered) {
          children.add(
            Positioned(
              top: 50 + i * 28.0,
              left: 22,
              child: PixelText('${i + 1}', color: pc(P.lilac)),
            ),
          );
        }
      }
      children.add(
        Positioned.fromRect(
          rect: readyButton,
          child: Center(child: PixelText('GOT IT', color: pc(P.navy))),
        ),
      );
    } else {
      children.add(
        Positioned(
          top: 44,
          right: 10,
          child: PixelText('${logic.picked.length}/${level.list.length}', color: pc(P.grey)),
        ),
      );
      if (ordered && logic.phase == MarketPhase.pick) {
        children.add(
          Positioned(
            top: 44,
            left: 50,
            child: PixelText('NEXT #${level.wanted(logic.nextIndex) + 1}', color: pc(P.lilac)),
          ),
        );
      }
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: Stack(children: children),
    );
  }
}

class _Shelf {
  _Shelf(this.cols, this.rows) : left = ((180 - cols * cell) / 2).floorToDouble();

  static const cell = 40.0;
  static const top = 74.0;
  final int cols;
  final int rows;
  final double left;

  Rect rect(int i) => Rect.fromLTWH(left + (i % cols) * cell, top + (i ~/ cols) * (cell + 8), cell, cell);

  int? hit(Offset p) {
    for (var i = 0; i < cols * rows; i++) {
      if (rect(i).contains(p)) return i;
    }
    return null;
  }
}

class _MarketPainter extends CustomPainter {
  _MarketPainter(this.logic, this.shelf, this.shake);

  final MarketLogic logic;
  final _Shelf shelf;
  final Offset shake;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(shake.dx, shake.dy);
    final memo = logic.phase == MarketPhase.memorize;
    canvas.drawRect(const Rect.fromLTWH(40, 28, 100, 2), pixelPaint(pc(memo ? P.lilac : P.white)));
    final atlas = SpriteAtlas.instance;
    if (memo) {
      for (final (i, food) in logic.level.list.indexed) {
        atlas.draw(canvas, Foods.sprites[food], 40, 44 + i * 28.0, scale: 2);
      }
      final frac = logic.memoLeft / logic.level.memoTime;
      canvas
        ..drawRect(const Rect.fromLTWH(20, 280, 140, 4), pixelPaint(pc(P.ink)))
        ..drawRect(Rect.fromLTWH(20, 280, (140 * frac).floorToDouble(), 4), pixelPaint(pc(P.lilac)))
        ..drawRect(_MarketListViewState.readyButton, pixelPaint(pc(P.lilac)));
      strokeRectPx(canvas, _MarketListViewState.readyButton, pixelPaint(pc(P.white)));
      return;
    }
    for (var i = 0; i < MarketLogic.lives; i++) {
      if (i < logic.livesLeft) {
        atlas.draw(canvas, Sprites.heart, 10 + i * 10.0, 45);
      } else {
        canvas.drawRect(Rect.fromLTWH(11 + i * 10.0, 47, 5, 2), pixelPaint(pc(P.slate)));
      }
    }
    final plank = pixelPaint(pc(P.brown));
    final back = pixelPaint(pc(P.ink));
    final lilac = pixelPaint(pc(P.lilac));
    final red = pixelPaint(pc(P.red));
    final dim = pixelPaint(pc(P.navy).withValues(alpha: 0.7));
    for (var i = 0; i < logic.level.shelf.length; i++) {
      final r = shelf.rect(i);
      canvas
        ..drawRect(r.deflate(1), back)
        ..drawRect(Rect.fromLTWH(r.left, r.bottom, r.width, 3), plank);
      atlas.draw(canvas, Foods.sprites[logic.level.shelf[i]], r.left + 10, r.top + 10, scale: 2);
      if (logic.picked.contains(i)) {
        strokeRectPx(canvas, r.deflate(1), lilac);
        strokeRectPx(canvas, r.deflate(2), lilac);
        atlas.draw(canvas, Sprites.check, r.right - 10, r.top + 3);
      } else if (logic.wrong.contains(i)) {
        canvas.drawRect(r.deflate(1), dim);
        strokeRectPx(canvas, r.deflate(1), red);
        for (var k = 0; k < 12; k++) {
          canvas
            ..drawRect(Rect.fromLTWH(r.left + 14 + k, r.top + 14 + k, 2, 2), red)
            ..drawRect(Rect.fromLTWH(r.left + 25 - k, r.top + 14 + k, 2, 2), red);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_MarketPainter old) => true;
}
