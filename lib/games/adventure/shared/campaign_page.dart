import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/fx.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:sensors_plus/sensors_plus.dart';

enum _Part { before, play, ending, credits }

/// One visit to a stage: story, play, ending, saving.
class CampaignPage extends ConsumerStatefulWidget {
  const CampaignPage({required this.game, required this.stage, required this.onFinish, super.key});

  final CampaignGame game;
  final StageSpec stage;
  final FinishCallback onFinish;

  @override
  ConsumerState<CampaignPage> createState() => CampaignPageState();
}

@visibleForTesting
class CampaignPageState extends ConsumerState<CampaignPage> {
  CampaignSpec get spec => widget.game.spec;
  StageSpec get stage => widget.stage;

  late final StageSim sim = _createSim();
  late final List<Scene> _before = _scenesBefore();
  late _Part _part = _before.isEmpty ? _Part.play : _Part.before;
  LevelResult? _result;

  StageSim _createSim() {
    final c = ref.read(progressProvider).peekCampaign(widget.game.id);
    return widget.game.createSim(
      StageRun(
        stage,
        found: c?.secret(stage.index) ?? 0,
        // A copy, so leaving a stage changes nothing.
        data: jsonDecode(jsonEncode(c?.data ?? const <String, dynamic>{})) as Map<String, dynamic>,
      ),
    );
  }

  List<Scene> _scenesBefore() {
    final c = ref.read(progressProvider).peekCampaign(widget.game.id);
    final boss = spec.worlds[stage.world].boss;
    return [
      if (stage.index == 0 && !(c?.introSeen ?? false)) ...spec.intro,
      if (stage.isBoss)
        Scene(
          spec.worlds[stage.world].scene.plus([
            ArtPiece(spec.hero, 42, 160, scale: 3),
            ArtPiece(boss.sprite, 130, 162, scale: boss.sprite.length > 24 ? 2 : 3, bob: 2),
          ]),
          boss.lines,
        ),
    ];
  }

  void _startPlay() {
    if (stage.index == 0) {
      ref.read(progressProvider.notifier).update((p) => p.campaign(widget.game.id).introSeen = true);
    }
    // Reading the story does not count: stars use the time in the stage.
    GameScope.of(context).clock.reset();
    setState(() => _part = _Part.play);
  }

  void _stageOver() {
    final first = !(ref.read(progressProvider).peekCampaign(widget.game.id)?.endingSeen ?? false);
    final last = stage.index == kCampaignStages - 1;
    final key = stage.mode?.recordKey(stage.variant);
    num? record() => ref.read(progressProvider).peekCampaign(widget.game.id)?.records[key];
    final before = key == null ? null : record();
    final goals = ref.read(progressProvider.notifier).update((p) {
      final c = p.campaign(widget.game.id);
      final goals = CampaignRules.record(c, sim);
      if (last && sim.won) c.endingSeen = true;
      return goals;
    });
    _result = LevelResult(
      completed: sim.won,
      stars: sim.won ? Goal.count(goals) : 0,
      score: CampaignRules.scoreOf(sim),
      time: Duration(milliseconds: (sim.time * 1000).round()),
      stats: {
        if (!stage.isPost) 'goals': goals,
        if (!stage.isPost) 'swiftSeconds': stage.targetSeconds,
        'falls': sim.falls,
        if (stage.isPost) 'previousBest': before ?? 0,
        if (stage.isPost && record() != before) 'newBest': 1,
      },
    );
    if (last && sim.won && first) {
      setState(() => _part = _Part.ending);
    } else {
      widget.onFinish(_result!);
    }
  }

  List<String> get _credits => [
    widget.game.title.toUpperCase(),
    '',
    'STARRING',
    spec.heroName,
    ...widget.game.cast,
    '',
    'WITH THE BOSSES',
    for (final w in spec.worlds) w.boss.name,
    '',
    'THROUGH',
    for (final w in spec.worlds) w.name,
    '',
    'ART, MUSIC AND MAPS',
    'made of numbers',
    'and little squares',
    '',
    'THANK YOU FOR PLAYING',
  ];

  @override
  Widget build(BuildContext context) {
    final scope = GameScope.of(context);
    final still = scope.reduceMotion;
    switch (_part) {
      case _Part.before:
        return ScenePlayer(scenes: _before, still: still, onLine: () => scope.sfx(Sfx.tick), onDone: _startPlay);
      case _Part.play:
        return StageView(game: widget.game, sim: sim, onOver: _stageOver);
      case _Part.ending:
        return ScenePlayer(
          scenes: spec.ending,
          still: still,
          onLine: () => scope.sfx(Sfx.tick),
          onDone: () => setState(() => _part = _Part.credits),
        );
      case _Part.credits:
        return CreditsRoll(
          title: widget.game.title,
          lines: _credits,
          still: still,
          onDone: () => widget.onFinish(_result!),
        );
    }
  }
}

/// Runs a [StageSim] at a fixed 60 steps a second and shows it.
class StageView extends ConsumerStatefulWidget {
  const StageView({required this.game, required this.sim, required this.onOver, super.key});

  final CampaignGame game;
  final StageSim sim;
  final VoidCallback onOver;

  @override
  ConsumerState<StageView> createState() => StageViewState();
}

@visibleForTesting
class StageViewState extends ConsumerState<StageView> with SingleTickerProviderStateMixin, GameLoopMixin<StageView> {
  StageSim get sim => widget.sim;
  late final StageArtist _artist = widget.game.createArtist(sim);
  late final PadInput pad = PadInput(PadGeometry(widget.game.padFor(sim.stage), ref.read(progressProvider).settings));
  late final PadPainter _padPainter = PadPainter(pad);
  final StageFx _fx = StageFx();
  final ValueNotifier<int> _frame = ValueNotifier(0);
  double _left = 0;
  int _freeze = 0;
  double _overIn = -1;
  StreamSubscription<AccelerometerEvent>? _tilt;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
    startLoop();
    if (pad.geometry.layout.kind == PadKind.wheel && ref.read(progressProvider).settings.tilt) {
      _tilt = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen(
        // About 25 degrees is full lock; a little around the middle is ignored.
        (e) => pad.tilt = e.x.abs() < 0.35 ? 0 : (-e.x / 4.2).clamp(-1, 1),
        // No sensor: the wheel on the screen still works.
        onError: (Object _) => pad.tilt = 0,
        cancelOnError: true,
      );
    }
  }

  @override
  void dispose() {
    unawaited(_tilt?.cancel());
    HardwareKeyboard.instance.removeHandler(_key);
    _artist.dispose();
    _padPainter.dispose();
    _fx.dispose();
    _frame.dispose();
    super.dispose();
  }

  bool _key(KeyEvent e) => !scope.paused.value && pad.key(e);

  @override
  void tick(double dt) {
    _left += dt;
    while (_left >= kStep - 1e-9) {
      _left -= kStep;
      if (_freeze > 0) {
        _freeze--;
        continue;
      }
      sim.advance(pad.take());
      if (sim.cues.isNotEmpty) _play();
    }
    _fx.update(dt);
    scope.progress.value = sim.progress.clamp(0, 1);
    if (_overIn < 0 && (sim.won || sim.failed)) {
      _overIn = sim.won && sim.stage.isBoss ? 1.6 : 0.7;
      if (sim.won && sim.stage.isBoss) scope.audio.playNotes('victory', victoryJingle());
    }
    if (_overIn > 0) {
      _overIn -= dt;
      if (_overIn <= 0) {
        stopLoop();
        widget.onOver();
        return;
      }
    }
    _frame.value++;
  }

  void _play() {
    for (final c in sim.cues) {
      if (c.sfx != null) scope.sfx(c.sfx!);
      if (c.haptic != null) scope.haptic(c.haptic!);
      if (c.shake > 0) shake(c.shake, 0.18);
      if (c.freeze > _freeze) _freeze = c.freeze;
      if (c.count > 0 || c.text != null) _fx.add(c);
    }
    sim.cues.clear();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (e) => pad.down(e.pointer, e.localPosition),
    onPointerMove: (e) => pad.move(e.pointer, e.localPosition, e.localDelta),
    onPointerUp: (e) => pad.up(e.pointer, e.localPosition),
    onPointerCancel: (e) => pad.up(e.pointer, const Offset(-99, -99)),
    child: CustomPaint(size: kGameSize, painter: _StagePainter(this, _frame)),
  );
}

class _StagePainter extends CustomPainter {
  _StagePainter(this.v, Listenable repaint) : super(repaint: repaint);

  final StageViewState v;

  @override
  void paint(Canvas canvas, Size size) {
    final o = v.shakeOffset;
    canvas
      ..save()
      ..translate(o.dx, o.dy);
    v._artist.paint(
      canvas,
      StageLook(time: v.loopTime, reduceMotion: v.scope.reduceMotion, shapeMode: v.scope.shapeMode, fx: v._fx),
    );
    canvas.restore();
    v._padPainter.paint(canvas);
  }

  @override
  bool shouldRepaint(_StagePainter old) => true;
}
