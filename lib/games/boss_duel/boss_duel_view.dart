import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/boss_duel/boss_duel_logic.dart';
import 'package:pocket_pixels/games/boss_duel/boss_duel_painter.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class BossDuelView extends StatefulWidget {
  const BossDuelView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<BossDuelView> createState() => BossDuelViewState();
}

@visibleForTesting
class BossDuelViewState extends GameLoopState<BossDuelView> {
  Duel? _duel;
  late HeroContext _hero;
  final ValueNotifier<int> _frame = ValueNotifier(0);
  String _message = '';
  int _messageColor = P.white;
  double _messageLeft = 0;
  double _hurtFlash = 0;
  double _bossFlash = 0;
  double _finishTimer = -1;

  LevelResult? lastResult;

  Duel get duel => _duel!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_duel != null) return;
    _hero = scope.hero!;
    _duel = Duel(DuelSpec.of(widget.config), _hero.stats, seed: widget.config.seed);
    startLoop();
  }

  @override
  void dispose() {
    _frame.dispose();
    super.dispose();
  }

  void _say(String text, int color, double seconds) {
    _message = text;
    _messageColor = color;
    _messageLeft = seconds;
    setState(() {});
  }

  @override
  void tick(double dt) {
    final wasIntro = duel.mode == DuelMode.intro;
    duel.step(dt);
    _hurtFlash -= dt;
    _bossFlash -= dt;
    _events();
    if (wasIntro && duel.mode != DuelMode.intro) setState(() {});
    if (_messageLeft > 0) {
      _messageLeft -= dt;
      if (_messageLeft <= 0) _say('', P.white, 0);
    }
    if (duel.over && _finishTimer < 0) {
      _finishTimer = 1.3;
      if (duel.mode == DuelMode.won) {
        _say('POOF!', P.yellow, 2);
        scope.sfx(Sfx.levelUp);
      } else {
        _say(duel.hp == 0 ? 'NAP TIME...' : 'TEA BREAK!', P.lilac, 2);
      }
    }
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) _finish();
    }
    _frame.value++;
  }

  void _events() {
    final d = duel;
    if (d.evHurt) {
      _hurtFlash = 0.5;
      shake(3, 0.25);
      scope
        ..sfx(Sfx.bump)
        ..haptic(Haptic.heavy);
      _say('OUCH!', P.red, 0.6);
    } else if (d.evDodged) {
      scope.sfx(d.evPerfect ? Sfx.chime4 : Sfx.whoosh);
      _say(d.evPerfect ? 'PERFECT!' : 'MISSED YOU!', d.evPerfect ? P.yellow : P.white, 0.6);
    }
    if (d.evDamage > 0) {
      _bossFlash = 0.16;
      shake(1, 0.1);
      scope
        ..sfx(Sfx.pop)
        ..haptic(Haptic.light);
      scope.progress.value = 1 - d.bossHp / d.bossMaxHp;
    }
    if (d.evPhase) {
      scope.sfx(Sfx.fail);
      shake(2, 0.4);
      _say(d.phase == 1 ? 'NOW IT IS CROSS!' : 'NOW IT IS FURIOUS!', P.orange, 1.1);
    } else if (d.evOpen) {
      _say('STRIKE!', P.yellow, d.openingLength);
    }
    if (d.evTell) scope.sfx(Sfx.tick);
    if (d.evClonk) scope.sfx(Sfx.tap);
    d.clearEvents();
  }

  void _down(PointerDownEvent e) {
    if (duel.over || scope.paused.value) return;
    final p = e.localPosition;
    if (DuelLayout.left.contains(p)) {
      _dodge(Stance.left);
    } else if (DuelLayout.jump.contains(p)) {
      _dodge(Stance.air);
    } else if (DuelLayout.right.contains(p)) {
      _dodge(Stance.right);
    } else if (DuelLayout.potion.contains(p)) {
      _drink();
    } else if (DuelLayout.strike.contains(p) || p.dy < DuelLayout.ground) {
      duel.strike();
    }
  }

  void _dodge(Stance s) {
    if (duel.dodge(s)) scope.haptic(Haptic.select);
  }

  void _drink() {
    if (!duel.canDrink || !_hero.usePotion()) {
      scope.sfx(Sfx.tap);
      return;
    }
    duel.drink();
    scope
      ..sfx(Sfx.chime3)
      ..haptic(Haptic.medium);
    _say('GLUG!', P.green, 0.7);
  }

  void _finish() {
    stopLoop();
    final won = duel.mode == DuelMode.won;
    lastResult = LevelResult(
      completed: won,
      stars: duel.stars,
      score: duel.score,
      time: scope.elapsed,
      stats: {if (won) 'bosses': 1, 'hits': duel.hits, 'perfects': duel.perfects},
    );
    widget.onFinish(lastResult!);
  }

  @override
  Widget build(BuildContext context) {
    final intro = duel.mode == DuelMode.intro;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: DuelPainter(
                duel: duel,
                look: _hero.look,
                reduceMotion: scope.reduceMotion,
                clock: () => loopTime,
                shake: () => shakeOffset,
                hurtFlash: () => _hurtFlash,
                bossFlash: () => _bossFlash,
                repaint: _frame,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 3,
            child: PixelText(duel.boss.name.toUpperCase(), align: TextAlign.center, height: 1),
          ),
          Positioned(
            left: 4,
            right: 4,
            top: 110,
            child: PixelText(
              intro ? duel.boss.title : _message,
              color: pc(intro ? P.sand : _messageColor),
              align: TextAlign.center,
              shadow: true,
            ),
          ),
          Positioned(
            right: 4,
            top: 228,
            child: ValueListenableBuilder<int>(
              valueListenable: _frame,
              builder: (_, _, _) => PixelText('${duel.hp}/${duel.maxHp}', height: 1),
            ),
          ),
          Positioned(left: 48, top: 295, child: PixelText('STRIKE', color: pc(P.white), height: 1)),
          Positioned(left: 148, top: 295, child: PixelText('x${_hero.potions}', color: pc(P.white), height: 1)),
        ],
      ),
    );
  }
}
