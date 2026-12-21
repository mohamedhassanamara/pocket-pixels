import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_level.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_logic.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_painter.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class ArrowRangerView extends StatefulWidget {
  const ArrowRangerView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<ArrowRangerView> createState() => ArrowRangerViewState();
}

@visibleForTesting
class ArrowRangerViewState extends GameLoopState<ArrowRangerView> {
  RangerWorld? _world;
  late final ui.Picture _meadow = recordMeadow(widget.config.seed);
  final ValueNotifier<int> _frame = ValueNotifier(0);

  /// Only the finger that started the draw aims and shoots.
  int? _pointer;
  double _banner = 1.6;
  double _finishTimer = -1;
  LevelResult? lastResult;

  RangerWorld get world => _world!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_world != null) return;
    _world = RangerWorld(ArrowRangerGenerator.generate(widget.config), scope.hero!.stats, seed: widget.config.seed);
    startLoop();
  }

  @override
  void dispose() {
    _frame.dispose();
    _meadow.dispose();
    super.dispose();
  }

  @override
  void tick(double dt) {
    world.step(dt);
    _events();
    if (_banner > 0) {
      _banner -= dt;
      if (_banner <= 0) setState(() {});
    }
    if (world.over && _finishTimer < 0) {
      _finishTimer = 1.1;
      setState(() => _banner = 2);
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) _finish();
    }
    _frame.value++;
  }

  void _events() {
    final w = world;
    if (w.evBite > 0) {
      shake(3, 0.25);
      scope
        ..sfx(Sfx.bump)
        ..haptic(Haptic.heavy);
    } else if (w.evPoof > 0) {
      scope
        ..sfx(Sfx.pop)
        ..haptic(Haptic.light);
    } else if (w.evHit > 0) {
      scope.sfx(Sfx.tick);
    } else if (w.evShot) {
      scope.sfx(Sfx.whoosh);
    }
    if (w.evPoof > 0 || w.evBite > 0) scope.progress.value = w.progress;
    if (w.evWave) {
      _pointer = null;
      scope.sfx(Sfx.levelUp);
      setState(() {});
    }
    w.clearEvents();
  }

  bool get _blocked => world.over || scope.paused.value;

  void _down(PointerDownEvent e) {
    if (_blocked) return;
    final p = e.localPosition;
    if (world.mode == RangerMode.pick) {
      final i = PickLayout.cards.indexWhere((r) => r.contains(p));
      if (i < 0 || i >= world.offers.length) return;
      world.pick(i);
      scope
        ..sfx(Sfx.select)
        ..haptic(Haptic.select);
      setState(() => _banner = 1.4);
      return;
    }
    if (_pointer != null) return;
    _pointer = e.pointer;
    world
      ..aimAt(p.dx, p.dy)
      ..startDraw();
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer || _blocked) return;
    world.aimAt(e.localPosition.dx, e.localPosition.dy);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (_blocked || e is PointerCancelEvent) {
      world.cancelDraw();
    } else {
      world.release();
    }
  }

  void _finish() {
    stopLoop();
    final won = world.mode == RangerMode.won;
    lastResult = LevelResult(
      completed: won,
      stars: world.stars,
      score: world.score,
      time: scope.elapsed,
      stats: {'poofed': world.poofed, 'gate': world.gate, 'waves': world.wave + (won ? 1 : 0)},
    );
    widget.onFinish(lastResult!);
  }

  String get _bannerText => switch (world.mode) {
    RangerMode.won => 'GATE SAVED!',
    RangerMode.lost => 'THEY GOT IN!\nNAP TIME...',
    _ => 'WAVE ${world.wave + 1}',
  };

  @override
  Widget build(BuildContext context) {
    final picking = world.mode == RangerMode.pick;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: RangerPainter(
                world: world,
                look: scope.hero!.look,
                meadow: _meadow,
                reduceMotion: scope.reduceMotion,
                clock: () => loopTime,
                shake: () => shakeOffset,
                repaint: _frame,
              ),
            ),
          ),
          Positioned(
            left: 4,
            top: 3,
            child: PixelText('WAVE ${world.wave + 1}/${world.level.waves.length}', height: 1),
          ),
          Positioned(
            right: 4,
            top: 3,
            child: ValueListenableBuilder<int>(
              valueListenable: _frame,
              builder: (_, _, _) => PixelText('FOES ${world.foesLeft}', color: pc(P.sand), height: 1),
            ),
          ),
          const Positioned(left: 8, top: 306, child: PixelText('GATE', height: 1)),
          Positioned(
            right: 8,
            top: 306,
            child: ValueListenableBuilder<int>(
              valueListenable: _frame,
              builder: (_, _, _) => PixelText('${world.gate}/${world.gateMax}', height: 1),
            ),
          ),
          if (_banner > 0 && !picking)
            Positioned(
              left: 0,
              right: 0,
              top: 110,
              child: PixelText(_bannerText, size: 16, color: pc(P.yellow), align: TextAlign.center, shadow: true),
            ),
          if (picking) ..._cardTexts(),
        ],
      ),
    );
  }

  List<Widget> _cardTexts() => [
    Positioned(
      left: 0,
      right: 0,
      top: 66,
      child: PixelText('PICK AN UPGRADE', color: pc(P.yellow), align: TextAlign.center, height: 1),
    ),
    for (final (i, u) in world.offers.indexed) ...[
      Positioned(left: 44, top: PickLayout.cards[i].top + 8, child: PixelText(u.label, height: 1)),
      Positioned(
        left: 44,
        width: 128,
        top: PickLayout.cards[i].top + 20,
        child: PixelText(u.blurb, color: pc(P.sand), height: 1.25),
      ),
    ],
  ];
}
