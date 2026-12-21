import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_controls.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_flame.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_level.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_sprites.dart';
import 'package:pocket_pixels/games/sky_ruins/sky_ruins_world.dart';

class SkyRuinsView extends StatefulWidget {
  const SkyRuinsView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<SkyRuinsView> createState() => SkyRuinsViewState();
}

@visibleForTesting
class SkyRuinsViewState extends State<SkyRuinsView> {
  final SkyControls controls = SkyControls();
  GameScope? _scope;
  SkyWorld? _world;
  SkyRuinsFlame? _game;
  LevelResult? lastResult;

  SkyWorld get world => _world!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = GameScope.of(context);
    if (!identical(scope.paused, _scope?.paused)) {
      _scope?.paused.removeListener(_onPaused);
      scope.paused.addListener(_onPaused);
    }
    _scope = scope;
    if (_game != null) return;
    final hero = scope.hero!;
    _world = SkyWorld(SkyRuinsGenerator.generate(widget.config), hero.stats);
    _game = SkyRuinsFlame(
      sim: world,
      controls: controls,
      theme: RuinTheme.of((widget.config.difficulty * 29).round()),
      look: hero.look,
      seed: widget.config.seed,
      reduceMotion: scope.reduceMotion,
      onFeedback: _feedback,
      onStatus: _status,
      onDone: _finish,
    );
  }

  void _onPaused() {
    final game = _game;
    if (game == null || lastResult != null) return;
    if (_scope!.paused.value) {
      controls.clear();
      game.pauseEngine();
    } else {
      game.resumeEngine();
    }
  }

  void _feedback(Sfx sfx, Haptic? haptic) {
    _scope?.sfx(sfx);
    if (haptic != null) _scope?.haptic(haptic);
  }

  void _status() {
    if (!mounted) return;
    _scope?.progress.value = world.gemRatio;
    setState(() {});
  }

  void _finish() {
    if (lastResult != null || !mounted) return;
    final w = world;
    lastResult = LevelResult(
      completed: w.mode == SkyMode.won,
      stars: w.stars,
      score: w.score,
      time: _scope!.elapsed,
      stats: {'gems': w.gems, 'stomps': w.stomps},
    );
    widget.onFinish(lastResult!);
  }

  void _down(PointerDownEvent e) {
    if (_scope!.paused.value) return;
    if (controls.down(e.pointer, e.localPosition)) world.pressJump();
  }

  @override
  void dispose() {
    _scope?.paused.removeListener(_onPaused);
    super.dispose();
  }

  String get _message {
    final w = world;
    if (w.mode == SkyMode.won) return 'WAY TO GO!';
    if (w.mode == SkyMode.lost) return w.hearts <= 0 ? 'NAP TIME...' : 'A STORM! TIME TO GO HOME';
    if (w.lockedHint > 0) return '${w.level.gemsNeeded - w.gems} MORE GEMS TO OPEN';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final w = world;
    final needed = w.level.gemsNeeded;
    final short = needed > 0 && !w.exitOpen;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: (e) => controls.move(e.pointer, e.localPosition),
      onPointerUp: (e) => controls.up(e.pointer),
      onPointerCancel: (e) => controls.up(e.pointer),
      child: Stack(
        children: [
          Positioned.fill(child: GameWidget(game: _game!)),
          Positioned(
            left: 127,
            top: 3,
            child: PixelText(
              '${w.gems}/${short ? needed : w.level.gems.length}',
              color: pc(short ? P.orange : P.white),
              height: 1,
            ),
          ),
          Positioned(
            left: 4,
            right: 4,
            top: 40,
            child: PixelText(_message, color: pc(P.yellow), align: TextAlign.center, shadow: true),
          ),
        ],
      ),
    );
  }
}
