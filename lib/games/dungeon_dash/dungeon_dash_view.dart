import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_generator.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_level.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_logic.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_painter.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';

class DungeonDashView extends StatefulWidget {
  const DungeonDashView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<DungeonDashView> createState() => DungeonDashViewState();
}

class Floater {
  Floater(this.text, this.color, this.at);

  final String text;
  final int color;
  final Offset at;
  double life = 0.8;
}

class DungeonDashViewState extends GameLoopState<DungeonDashView> {
  late final DungeonLevel level = DungeonDashGenerator.generate(widget.config);
  late final DashLayout layout = DashLayout(level.size);
  late HeroContext hero;
  DungeonDashLogic? _logic;
  DungeonDashLogic get logic => _logic!;

  /// 0..1 progress of the current step animation, 1 when idle.
  double anim = 1;
  int heroFrom = 0;
  int? bumpDir;
  bool faceLeft = false;
  final Map<int, int> foeFrom = {};
  final Map<int, double> poofs = {}; // cell -> seconds left
  final List<Floater> floaters = [];
  int? pressed;
  double _pressT = 0;
  int? _queued;
  double _finishTimer = -1;
  String _message = '';
  double _messageT = 0;
  Offset _drag = Offset.zero;
  bool _dragFromButton = false;

  static const animTime = 0.12;
  static const poofTime = 0.36;
  static const waitButton = 4;
  static const potionButton = 5;

  @override
  void initState() {
    super.initState();
    startLoop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_logic != null) return;
    hero = scope.hero!;
    _logic = DungeonDashLogic(level, DashStats.from(hero.stats));
    heroFrom = logic.hero;
  }

  @override
  void tick(double dt) {
    if (anim < 1) {
      anim += dt / animTime;
      if (anim >= 1) {
        anim = 1;
        final next = _queued;
        _queued = null;
        if (next != null) _act(next);
      }
    }
    if (_pressT > 0) {
      _pressT -= dt;
      if (_pressT <= 0) pressed = null;
    }
    if (_messageT > 0) _messageT -= dt;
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
        widget.onFinish(logic.result(scope.elapsed));
      }
    }
    setState(() {});
  }

  void _input(int dir) {
    if (logic.over) return;
    if (anim < 1) {
      _queued = dir;
      return;
    }
    _act(dir);
  }

  void _act(int dir) {
    if (dir == 1) faceLeft = false;
    if (dir == 3) faceLeft = true;
    final before = logic.hero;
    final foeCells = {for (final f in logic.foes) f.id: f.cell};
    if (!logic.act(dir)) {
      scope.sfx(Sfx.bump);
      final to = dir < 0 ? -1 : level.step(logic.hero, dir);
      if (to >= 0 && logic.doors.contains(to)) _say('LOCKED: FIND A KEY');
      return;
    }
    heroFrom = before;
    foeFrom
      ..clear()
      ..addAll(foeCells);
    bumpDir = logic.events.any((e) => e.type == DashEventType.foeHit) ? dir : null;
    anim = scope.reduceMotion ? 1 : 0;
    if (dir >= 0 && bumpDir == null) scope.sfx(Sfx.tick);
    logic.events.forEach(_show);
    scope.progress.value = _progress;
    if (logic.over) _end();
  }

  double get _progress {
    final total = level.keys.length + (level.goldKey == null ? 0 : 1) + (level.needAllFoes ? level.foes.length : 0) + 1;
    final done =
        level.keys.length -
        logic.keysLeft.length +
        (logic.hasGold ? 1 : 0) +
        (level.needAllFoes ? level.foes.length - logic.foes.length : 0) +
        (logic.won ? 1 : 0);
    return done / total;
  }

  void _show(DashEvent e) {
    switch (e.type) {
      case DashEventType.heroHit:
      case DashEventType.spikes:
        _float('-${e.amount}', P.red, e.cell);
        scope
          ..sfx(Sfx.bump)
          ..haptic(Haptic.medium);
        shake(1, 0.15);
      case DashEventType.foeHit:
        _float('-${e.amount}', P.yellow, e.cell);
        scope
          ..sfx(Sfx.tap)
          ..haptic(Haptic.light);
      case DashEventType.poof:
        poofs[e.cell] = poofTime;
        scope.sfx(Sfx.pop);
      case DashEventType.key:
        scope.sfx(Sfx.select);
        _say('A KEY! OPENS ONE DOOR');
      case DashEventType.goldKey:
        scope.sfx(Sfx.star);
        _say('GOLD KEY! TO THE STAIRS');
      case DashEventType.door:
        scope.sfx(Sfx.whoosh);
      case DashEventType.snack:
        _float('+${e.amount}', P.green, e.cell);
        scope.sfx(Sfx.chime3);
      case DashEventType.shutStairs:
        _say(logic.goldMissing ? 'NEEDS THE GOLD KEY' : 'POOF EVERY FOE FIRST');
        scope.sfx(Sfx.bump);
      case DashEventType.freeTurn:
        break;
    }
  }

  void _end() {
    _queued = null;
    _finishTimer = 0.9;
    if (logic.won) {
      _say('DOWN WE GO!');
      scope
        ..sfx(Sfx.success)
        ..haptic(Haptic.heavy);
      flash();
    } else {
      _say('${hero.name.toUpperCase()} NEEDS A NAP');
      scope.haptic(Haptic.heavy);
    }
  }

  void _say(String text) {
    _message = text;
    _messageT = 2.2;
  }

  void _float(String text, int color, int cell) => floaters.add(Floater(text, color, layout.cell(cell)));

  void _press(int button) {
    pressed = button;
    _pressT = 0.1;
    if (button == waitButton) {
      _input(-1);
    } else if (button == potionButton) {
      _drink();
    } else {
      _input(button);
    }
    setState(() {});
  }

  void _drink() {
    if (logic.over) return;
    if (!logic.canDrink) {
      _say('NOT THIRSTY');
    } else if (hero.usePotion()) {
      final before = logic.hp;
      logic.drink();
      _float('+${logic.hp - before}', P.green, logic.hero);
      scope
        ..sfx(Sfx.levelUp)
        ..haptic(Haptic.light);
      return;
    } else {
      _say('NO POTIONS LEFT');
    }
    scope.sfx(Sfx.bump);
  }

  void _panUpdate(DragUpdateDetails d) {
    if (_dragFromButton) return;
    _drag += d.delta;
    if (_drag.dx.abs() < 14 && _drag.dy.abs() < 14) return;
    _input(_drag.dx.abs() > _drag.dy.abs() ? (_drag.dx > 0 ? 1 : 3) : (_drag.dy > 0 ? 2 : 0));
    _drag = Offset.zero;
  }

  String get _hint {
    if (_messageT > 0) return _message;
    if (logic.goldMissing) return 'FIND THE GOLD KEY';
    if (!logic.stairsOpen) return '${logic.foes.length} TO POOF';
    return 'FIND THE STAIRS';
  }

  @override
  Widget build(BuildContext context) {
    final free = logic.untilFree == 1;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) {
        final b = layout.button(d.localPosition);
        if (b != null) _press(b);
      },
      onPanStart: (d) {
        _drag = Offset.zero;
        final b = layout.button(d.localPosition);
        _dragFromButton = b != null;
        if (b != null) _press(b);
      },
      onPanUpdate: _panUpdate,
      child: Stack(
        children: [
          CustomPaint(size: kGameSize, painter: DashPainter(this)),
          Positioned(left: 60, top: 3, child: PixelText('${logic.hp}')),
          Positioned(
            right: 4,
            top: 3,
            child: PixelText('TURN ${logic.turn}/${level.par}', color: pc(logic.turn <= level.par ? P.yellow : P.grey)),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 15,
            child: PixelText(_hint, align: TextAlign.center, maxLines: 1, color: pc(P.sand)),
          ),
          Positioned(left: 27, top: 231, child: PixelText('${hero.potions}')),
          Positioned(
            left: 137,
            width: 40,
            top: 243,
            child: PixelText(free ? 'FREE' : 'IN ${logic.untilFree}', align: TextAlign.center, color: pc(P.white)),
          ),
          for (final f in floaters)
            Positioned(
              left: f.at.dx.clamp(0, 156),
              top: (f.at.dy - 2 - (scope.reduceMotion ? 0 : (0.8 - f.life) * 12)).roundToDouble(),
              child: PixelText(f.text, color: pc(f.color), shadow: true),
            ),
        ],
      ),
    );
  }
}
