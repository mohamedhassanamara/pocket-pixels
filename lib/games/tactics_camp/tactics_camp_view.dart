import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_battle.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_generator.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_painter.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_units.dart';

class TacticsCampView extends StatefulWidget {
  const TacticsCampView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<TacticsCampView> createState() => TacticsCampViewState();
}

class CampFloater {
  CampFloater(this.text, this.color, this.at);

  final String text;
  final int color;
  final Offset at;
  double life = 0.9;
}

class TacticsCampViewState extends GameLoopState<TacticsCampView> {
  late final TacticsLevel level = TacticsGenerator.generate(widget.config);
  late HeroContext hero;
  TacticsBattle? _battle;
  TacticsBattle get battle => _battle!;

  /// The friend who takes orders and the foe being looked at.
  Unit? selected;
  Unit? inspected;
  Map<int, int> reach = const {};

  /// Slide and bump animation of one unit at a time.
  Unit? mover;
  int moveFrom = 0;
  double moveT = 0;
  Unit? bumper;
  int bumpAt = 0;
  double bumpT = 0;
  final Map<int, double> poofs = {}; // cell -> seconds left
  final List<CampFloater> floaters = [];
  int? pressed;
  double _pressT = 0;
  (Unit, int)? _undo;
  FoePlan? _pending;
  double _wait = 0;
  double _finishTimer = -1;
  String _message = '';
  double _messageT = 0;

  static const moveTime = 0.18;
  static const bumpTime = 0.16;
  static const poofTime = 0.4;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_battle != null) return;
    hero = scope.hero!;
    _battle = TacticsBattle(level, UnitStats.fromHero(hero));
    _select(battle.hero);
  }

  bool get _busy => moveT > 0 || bumpT > 0;

  String nameOf(Unit u) => u.kind == UnitKind.hero ? hero.name.toUpperCase() : u.kind.label.toUpperCase();

  @override
  void tick(double dt) {
    if (moveT > 0) moveT -= dt;
    if (bumpT > 0) bumpT -= dt;
    if (_messageT > 0) _messageT -= dt;
    if (_wait > 0) _wait -= dt;
    if (_pressT > 0) {
      _pressT -= dt;
      if (_pressT <= 0) pressed = null;
    }
    poofs
      ..updateAll((_, v) => v - dt)
      ..removeWhere((_, v) => v <= 0);
    for (final f in floaters) {
      f.life -= dt;
    }
    floaters.removeWhere((f) => f.life <= 0);
    if (_finishTimer > 0) {
      _finishTimer -= dt;
      if (_finishTimer <= 0) {
        stopLoop();
        widget.onFinish(battle.result(scope.elapsed));
      }
    } else if (!_busy && _wait <= 0 && !battle.over) {
      if (battle.foePhase) {
        _foeStep();
      } else if (battle.teamDone) {
        _endTurn();
      }
    }
    setState(() {});
  }

  void _foeStep() {
    final waiting = _pending;
    if (waiting != null) {
      _pending = null;
      _hit(waiting.foe, waiting.target!);
      _wait = 0.35;
      return;
    }
    final plan = battle.nextFoe();
    if (plan == null) {
      if (battle.over) {
        _end();
        return;
      }
      _say('YOUR TURN');
      scope.sfx(Sfx.select);
      _select(battle.team.first);
      return;
    }
    if (plan.to != plan.foe.cell) {
      _slide(plan.foe, plan.to);
      scope.sfx(Sfx.tick);
    }
    if (plan.target != null) _pending = plan;
    _wait = scope.reduceMotion ? 0.3 : 0.15;
  }

  void _slide(Unit u, int to) {
    mover = u;
    moveFrom = u.cell;
    if (!scope.reduceMotion) moveT = moveTime;
    battle.moveUnit(u, to);
  }

  void _hit(Unit from, Unit to) {
    final damage = battle.attack(from, to);
    bumper = from;
    bumpAt = to.cell;
    if (!scope.reduceMotion) bumpT = bumpTime;
    _float('-$damage', to.foe ? P.yellow : P.red, to.cell);
    scope
      ..sfx(to.foe ? Sfx.tap : Sfx.bump)
      ..haptic(to.foe ? Haptic.light : Haptic.medium);
    if (!to.foe) shake(1, 0.15);
    if (!to.up) {
      poofs[to.cell] = poofTime;
      scope.sfx(Sfx.pop);
      _say(to.foe ? '${nameOf(to)} WENT POOF' : '${nameOf(to)} TAKES A NAP');
    }
    scope.progress.value = 1 - battle.foes.length / level.foes.length;
    if (battle.over) _end();
  }

  void _end() {
    _finishTimer = 1.1;
    selected = null;
    inspected = null;
    if (battle.won) {
      _say('CAMP IS SAFE!');
      scope
        ..sfx(Sfx.success)
        ..haptic(Haptic.heavy);
      flash();
    } else {
      final String why;
      if (battle.team.isEmpty) {
        why = 'EVERYONE NEEDS A NAP';
      } else if (battle.turn > level.maxTurns) {
        why = 'OUT OF TURNS';
      } else {
        why = 'SOMEBODY NAPPED';
      }
      _say(why);
      scope.haptic(Haptic.heavy);
    }
  }

  void _endTurn() {
    selected = null;
    inspected = null;
    _undo = null;
    battle.endTurn();
    _say('THEIR TURN');
    _wait = 0.4;
  }

  void _say(String text) {
    _message = text;
    _messageT = 1.8;
  }

  void _float(String text, int color, int cell) => floaters.add(CampFloater(text, color, CampLayout.cell(cell)));

  void _select(Unit? u) {
    selected = u;
    inspected = null;
    reach = u == null || u.moved || u.acted ? const {} : battle.reachable(u);
  }

  void _tap(Offset p) {
    final b = CampLayout.button(p);
    if (b != null) {
      _press(b);
      return;
    }
    final cell = CampLayout.cellAt(p);
    if (cell == null || battle.over || battle.foePhase || _busy) return;
    final u = battle.unitAt(cell);
    final s = selected;
    if (u != null && u.foe) {
      if (s != null && !s.acted && battle.inRange(s, u)) {
        _undo = null;
        _hit(s, u);
        if (!battle.over) _select(_nextFriend());
      } else {
        if (s != null && !s.acted) _say('TOO FAR AWAY');
        inspected = inspected == u ? null : u;
        scope.sfx(Sfx.tap);
      }
    } else if (u != null) {
      _select(u);
      scope.sfx(Sfx.tap);
    } else if (s != null && battle.canMove(s, cell)) {
      _undo = (s, s.cell);
      _slide(s, cell);
      _select(s);
      scope
        ..sfx(Sfx.whoosh)
        ..haptic(Haptic.select);
    } else {
      _select(null);
    }
    setState(() {});
  }

  Unit? _nextFriend() {
    for (final u in battle.team) {
      if (!u.acted) return u;
    }
    return null;
  }

  void _press(int button) {
    pressed = button;
    _pressT = 0.1;
    if (battle.over || battle.foePhase || _busy) {
      scope.sfx(Sfx.bump);
      return;
    }
    switch (button) {
      case CampLayout.potion:
        _drink();
      case CampLayout.back:
        final undo = _undo;
        if (undo == null) {
          scope.sfx(Sfx.bump);
        } else {
          undo.$1
            ..cell = undo.$2
            ..moved = false;
          _undo = null;
          _select(undo.$1);
          scope.sfx(Sfx.whoosh);
        }
      default:
        scope.sfx(Sfx.select);
        _endTurn();
    }
  }

  void _drink() {
    if (!battle.canDrink) {
      _say(battle.hero.up ? 'NOT THIRSTY' : 'ASLEEP, NOT THIRSTY');
    } else if (hero.usePotion()) {
      final before = battle.hero.hp;
      battle.drink();
      _float('+${battle.hero.hp - before}', P.green, battle.hero.cell);
      scope
        ..sfx(Sfx.levelUp)
        ..haptic(Haptic.light);
      return;
    } else {
      _say('NO POTIONS LEFT');
    }
    scope.sfx(Sfx.bump);
  }

  bool get canGoBack => _undo != null && !battle.foePhase && !battle.over;

  String get _hint {
    if (_messageT > 0) return _message;
    if (battle.foePhase) return 'THEIR TURN';
    final s = selected;
    if (s == null) return 'TAP A FRIEND';
    if (s.acted) return 'DONE FOR THIS TURN';
    if (battle.targets(s).isNotEmpty) return s.moved ? 'TAP A FOE TO HIT IT' : 'MOVE OR HIT';
    return s.moved ? 'NOBODY IN REACH' : 'TAP A DOT TO MOVE';
  }

  @override
  Widget build(BuildContext context) {
    final info = inspected ?? selected;
    final stats = info?.stats;
    final shownTurn = battle.turn > level.maxTurns ? level.maxTurns : battle.turn;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _tap(d.localPosition),
      child: Stack(
        children: [
          CustomPaint(size: kGameSize, painter: CampPainter(this)),
          Positioned(left: 6, top: 3, child: PixelText('TURN $shownTurn/${level.maxTurns}')),
          Positioned(
            right: 6,
            top: 3,
            child: PixelText(level.safe ? 'NO NAPS' : 'PAR ${level.par}', color: pc(P.yellow)),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 16,
            child: PixelText(_hint, align: TextAlign.center, maxLines: 1, color: pc(P.sand)),
          ),
          if (info != null && stats != null) ...[
            Positioned(left: 6, top: 203, child: PixelText(nameOf(info), color: pc(info.foe ? P.red : P.green))),
            Positioned(right: 6, top: 203, child: PixelText('${info.hp}/${stats.hp}')),
            Positioned(
              left: 6,
              top: 216,
              child: PixelText(
                'ATK${stats.atk} DEF${stats.block} MOV${stats.move} RNG${stats.range}',
                color: pc(P.grey),
              ),
            ),
          ],
          Positioned(left: 32, top: 243, child: PixelText('${hero.potions}')),
          Positioned.fromRect(
            rect: CampLayout.buttons[CampLayout.end].translate(0, pressed == CampLayout.end ? 13 : 11),
            child: const PixelText('END TURN', align: TextAlign.center),
          ),
          for (final f in floaters)
            Positioned(
              left: f.at.dx + 4,
              top: (f.at.dy - (scope.reduceMotion ? 0 : (0.9 - f.life) * 12)).roundToDouble(),
              child: PixelText(f.text, color: pc(f.color), shadow: true),
            ),
        ],
      ),
    );
  }
}
