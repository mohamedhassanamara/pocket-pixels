import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_flame.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';

class BrickBounceView extends StatefulWidget {
  const BrickBounceView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<BrickBounceView> createState() => _BrickBounceViewState();
}

class _BrickBounceViewState extends State<BrickBounceView> {
  final ValueNotifier<int> _score = ValueNotifier(0);
  GameScope? _scope;
  BrickBounceFlame? _game;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = GameScope.of(context);
    if (!identical(scope.paused, _scope?.paused)) {
      _scope?.paused.removeListener(_onPaused);
      scope.paused.addListener(_onPaused);
    }
    _scope = scope;
    _game ??= BrickBounceFlame(
      config: widget.config,
      reduceMotion: scope.reduceMotion,
      onFeedback: _feedback,
      onScore: _onScore,
      onDone: _done,
    );
  }

  void _onPaused() {
    final game = _game;
    if (game == null || _finished) return;
    if (_scope!.paused.value) {
      game.pauseEngine();
    } else {
      game.resumeEngine();
    }
  }

  void _feedback(Sfx sfx, Haptic? haptic) {
    _scope?.sfx(sfx);
    if (haptic != null) _scope?.haptic(haptic);
  }

  void _onScore(int score, double progress) {
    _score.value = score;
    if (!widget.config.isEndless) _scope?.progress.value = progress;
  }

  void _done(BrickOutcome o) {
    if (_finished || !mounted) return;
    _finished = true;
    final time = _scope!.elapsed;
    final game = _game!;
    final stars = widget.config.isEndless
        ? BrickWorld.endlessStars(o.score)
        : o.completed
        ? BrickWorld.stars(
            o.lives,
            time.inMilliseconds / 1000,
            BrickWorld.par(game.sim.layout) * widget.config.tight(0.25),
          )
        : 0;
    widget.onFinish(
      LevelResult(
        completed: o.completed,
        stars: stars,
        score: o.score,
        time: time,
        stats: {'bricks': o.bricks, 'lives': o.lives},
      ),
    );
  }

  void _move(Offset p) {
    if (_finished || _scope!.paused.value) return;
    _game?.movePaddle(p.dx);
  }

  @override
  void dispose() {
    _scope?.paused.removeListener(_onPaused);
    _score.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _move(e.localPosition),
            onPointerMove: (e) => _move(e.localPosition),
            onPointerUp: (_) => _game?.serve(),
            child: GameWidget(game: _game!),
          ),
        ),
        Positioned(
          left: 4,
          top: 4,
          child: IgnorePointer(
            child: ValueListenableBuilder<int>(
              valueListenable: _score,
              builder: (context, s, _) => PixelText('$s', color: pc(P.yellow), height: 1),
            ),
          ),
        ),
      ],
    );
  }
}
