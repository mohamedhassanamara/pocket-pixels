import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_flame.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_logic.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_sprites.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';

class BlockDropView extends StatefulWidget {
  const BlockDropView({required this.config, required this.onFinish, super.key});

  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  State<BlockDropView> createState() => _BlockDropViewState();
}

class _BlockDropViewState extends State<BlockDropView> {
  final ValueNotifier<int> _status = ValueNotifier(0);
  GameScope? _scope;
  BlockDropFlame? _game;
  bool _finished = false;
  Offset _pan = Offset.zero;

  BlockEngine get _engine => _game!.engine;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = GameScope.of(context);
    if (!identical(scope.paused, _scope?.paused)) {
      _scope?.paused.removeListener(_onPaused);
      scope.paused.addListener(_onPaused);
    }
    _scope = scope;
    _game ??= BlockDropFlame(
      config: widget.config,
      reduceMotion: scope.reduceMotion,
      onFeedback: _feedback,
      onStatus: _onStatus,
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

  void _onStatus() {
    _status.value++;
    if (!widget.config.isEndless) _scope?.progress.value = _engine.progress;
  }

  void _done(BlockOutcome o) {
    if (_finished || !mounted) return;
    _finished = true;
    final time = _scope!.elapsed;
    final stars = o.completed ? _engine.mission.stars(seconds: time.inMilliseconds / 1000, lines: o.lines) : 0;
    widget.onFinish(
      LevelResult(
        completed: o.completed,
        stars: o.completed ? stars.clamp(1, 3) : 0,
        score: o.score,
        time: time,
        stats: {'lines': o.lines},
      ),
    );
  }

  bool get _blocked => _finished || (_scope?.paused.value ?? true);

  void _act(void Function(BlockDropFlame g) action) {
    if (!_blocked) action(_game!);
  }

  void _tap(Offset p) {
    if (p.dy >= BD.buttonsY) return;
    _act((g) {
      if (p.dx < 60) {
        g.moveLeft();
      } else if (p.dx > 120) {
        g.moveRight();
      } else {
        g.rotate();
      }
    });
  }

  void _panUpdate(DragUpdateDetails d) {
    _pan += d.delta;
    while (_pan.dx >= BD.cell) {
      _pan -= const Offset(BD.cell, 0);
      _act((g) => g.moveRight());
    }
    while (_pan.dx <= -BD.cell) {
      _pan += const Offset(BD.cell, 0);
      _act((g) => g.moveLeft());
    }
  }

  void _panEnd(DragEndDetails d) {
    // A mostly vertical downward swipe drops the piece.
    if (_pan.dy > 24 && _pan.dy > _pan.dx.abs() * 2) _act((g) => g.drop());
    _pan = Offset.zero;
  }

  String _missionLabel(BlockMission m) => switch (m.kind) {
    MissionKind.lines => 'CLEAR ${m.target} LINES',
    MissionKind.survive => 'SURVIVE ${m.target}S',
    MissionKind.dig => 'DIG OUT ${m.target} ROWS',
    MissionKind.endless => 'ENDLESS',
  };

  @override
  void dispose() {
    _scope?.paused.removeListener(_onPaused);
    _status.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mission = _engine.mission;
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tap(d.localPosition),
            onPanStart: (_) => _pan = Offset.zero,
            onPanUpdate: _panUpdate,
            onPanEnd: _panEnd,
            child: GameWidget(game: _game!),
          ),
        ),
        Positioned(
          left: 4,
          top: 8,
          child: IgnorePointer(child: PixelText(_missionLabel(mission), color: pc(P.yellow), height: 1)),
        ),
        Positioned(
          left: BD.panelX,
          top: 28,
          child: IgnorePointer(child: PixelText('NEXT', color: pc(P.grey), height: 1)),
        ),
        Positioned(
          left: BD.panelX,
          top: 76,
          width: 48,
          child: IgnorePointer(
            child: ValueListenableBuilder<int>(
              valueListenable: _status,
              builder: (context, _, _) {
                final e = _engine;
                final lines = mission.kind == MissionKind.lines ? '${e.lines}/${mission.target}' : '${e.lines}';
                final secs = mission.kind == MissionKind.survive
                    ? (mission.target - e.elapsed).ceil().clamp(0, 999)
                    : e.elapsed.floor();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (label, value) in [('LINES', lines), ('TIME', '$secs'), ('SCORE', '${e.score}')]) ...[
                      PixelText(label, color: pc(P.grey), height: 1),
                      const SizedBox(height: 3),
                      PixelText(value, height: 1),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
        Positioned(
          left: 3,
          right: 3,
          top: BD.buttonsY,
          height: BD.buttonH,
          child: Row(
            children: [
              _Button(label: '<', color: P.blue, onTap: () => _act((g) => g.moveLeft())),
              _Button(label: '>', color: P.blue, onTap: () => _act((g) => g.moveRight())),
              _Button(label: 'ROT', color: P.green, onTap: () => _act((g) => g.rotate())),
              _Button(label: 'DROP', color: P.orange, onTap: () => _act((g) => g.drop())),
            ],
          ),
        ),
      ],
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.label, required this.color, required this.onTap});

  final String label;
  final int color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => onTap(),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: pc(color),
            border: Border(bottom: BorderSide(color: pc(P.ink), width: 3)),
          ),
          child: PixelText(label, color: pc(P.navy), height: 1),
        ),
      ),
    );
  }
}
