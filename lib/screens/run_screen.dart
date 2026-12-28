import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/depth/play_modes.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/games/shared/game_shell.dart';
import 'package:pocket_pixels/meta/runs.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

/// Plays Endless: one generated level after the other in the usual shell.
class EndlessRunScreen extends ConsumerStatefulWidget {
  const EndlessRunScreen({required this.game, super.key, this.seed});

  final MiniGame game;

  /// Fixed in tests.
  final int? seed;

  @override
  ConsumerState<EndlessRunScreen> createState() => _EndlessRunScreenState();
}

class _EndlessRunScreenState extends ConsumerState<EndlessRunScreen> {
  int _runs = 0;
  late EndlessRun _run = _newRun();
  late RunHost _host = _hostFor();
  late int _best = _saved;

  int get _saved => ref.read(progressProvider).peekGame(widget.game.id)?.record(LevelMode.endless, 0)?.bestScore ?? 0;

  EndlessRun _newRun() =>
      EndlessRun(widget.seed ?? ref.read(clockProvider)().millisecondsSinceEpoch.remainder(0x7FFFFFFF));

  RunHost _hostFor() => RunHost(
    config: LevelConfig.endlessStage(widget.game, _run.seed, _run.round),
    onResult: _finished,
    summary: (context) => [
      Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < EndlessRun.startHearts; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: SpriteView(Sprites.heart, cell: 3, opacity: i < _run.hearts ? 1 : 0.25),
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      PixelText(
        _run.over ? 'RUN OVER: ${_run.cleared} CLEARED' : 'ROUNDS CLEARED: ${_run.cleared}',
        color: pc(P.yellow),
        align: TextAlign.center,
      ),
      const SizedBox(height: 6),
      PixelText(
        _run.cleared > _best
            ? 'NEW BEST RUN!'
            : _run.over || _best > 0
            ? 'BEST RUN $_best'
            : 'Fewer than ${EndlessRun.starsToKeep} stars cost a heart.',
        size: 7,
        color: pc(_run.cleared > _best ? P.green : P.grey),
        align: TextAlign.center,
      ),
      const SizedBox(height: 10),
    ],
  );

  void _finished(LevelResult r) {
    _run.finishRound(r);
    ref.read(progressProvider.notifier).recordEndless(widget.game.id, _run.cleared);
    _host
      ..nextLabel = _run.over ? 'NEW RUN' : 'NEXT ROUND'
      ..onNext = () => setState(() {
        if (_run.over) {
          _runs++;
          _best = _saved;
          _run = _newRun();
        }
        _host = _hostFor();
      });
  }

  @override
  Widget build(BuildContext context) =>
      GameShell.round(key: ValueKey('$_runs/${_run.round}/${identityHashCode(_host)}'), game: widget.game, run: _host);
}

/// Plays the five rounds of the Weekly Gauntlet of [week].
class GauntletRunScreen extends ConsumerStatefulWidget {
  const GauntletRunScreen({required this.week, super.key});

  final int week;

  @override
  ConsumerState<GauntletRunScreen> createState() => _GauntletRunScreenState();
}

class _GauntletRunScreenState extends ConsumerState<GauntletRunScreen> {
  late final GauntletPlan _plan = GauntletPlan.forWeek(widget.week, gameRegistry);
  final List<int> _points = [];
  int _stars = 0;
  int _round = 0;
  bool _best = false;
  late RunHost _host = _hostFor();

  int get _total => _points.fold(0, (a, p) => a + p);

  RunHost _hostFor() => RunHost(
    config: LevelConfig.gauntlet(_plan.games[_round], widget.week, _round),
    onResult: _finished,
    summary: (context) => [
      for (var i = 0; i < GauntletPlan.rounds; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              SpriteView(_plan.games[i].iconSprite, cell: 1),
              const SizedBox(width: 8),
              Expanded(
                child: PixelText(
                  _plan.games[i].title,
                  size: 7,
                  color: pc(i < _points.length ? P.white : P.grey),
                  maxLines: 1,
                ),
              ),
              PixelText(i < _points.length ? '${_points[i]}' : '-', size: 7, color: pc(P.yellow)),
            ],
          ),
        ),
      const SizedBox(height: 6),
      PixelText('GAUNTLET: $_total', size: 10, color: pc(P.yellow), align: TextAlign.center),
      if (_best) ...[
        const SizedBox(height: 6),
        PixelText('YOUR BEST THIS WEEK!', color: pc(P.green), align: TextAlign.center),
      ],
      const SizedBox(height: 10),
    ],
  );

  void _finished(LevelResult r) {
    _points.add(GauntletPlan.points(r));
    if (r.cleared) _stars += r.stars;
    if (_points.length < GauntletPlan.rounds) {
      _host.onNext = () => setState(() {
        _round++;
        _host = _hostFor();
      });
    } else {
      _best = ref.read(progressProvider.notifier).recordGauntlet(widget.week, _total, _stars);
    }
  }

  @override
  Widget build(BuildContext context) =>
      GameShell.round(key: ValueKey('$_round/${identityHashCode(_host)}'), game: _plan.games[_round], run: _host);
}
