import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/adventure_daily.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/composer.dart';
import 'package:pocket_pixels/games/adventure/shared/fx.dart';
import 'package:pocket_pixels/games/adventure/shared/ghost.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/games/shared/game_loop.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:sensors_plus/sensors_plus.dart';

enum _Part { before, play, ending, credits }

/// One visit to a stage: story, play, ending, saving.
class CampaignPage extends ConsumerStatefulWidget {
  const CampaignPage({required this.game, required this.config, required this.onFinish, super.key});

  final CampaignGame game;
  final LevelConfig config;
  final FinishCallback onFinish;

  @override
  ConsumerState<CampaignPage> createState() => CampaignPageState();
}

@visibleForTesting
class CampaignPageState extends ConsumerState<CampaignPage> {
  CampaignSpec get spec => widget.game.spec;
  late final PlayKind kind = PlayKind.of(widget.config.mode);

  StageSpec get stage => sim.stage;

  late final StageSim sim = _createSim();
  late final List<Scene> _before = _scenesBefore();
  late _Part _part = _before.isEmpty ? _Part.play : _Part.before;
  LevelResult? _result;

  StageSim _createSim() {
    final p = ref.read(progressProvider);
    final c = p.peekCampaign(widget.game.id);
    final i = widget.config.levelIndex;
    // A copy, so leaving a stage changes nothing.
    final data = jsonDecode(jsonEncode(c?.data ?? const <String, dynamic>{})) as Map<String, dynamic>;
    final StageRun run;
    switch (kind) {
      case PlayKind.campaign:
        run = StageRun(spec.stageAt(i), found: c?.secret(i) ?? 0, data: data);
      case PlayKind.master:
        run = StageRun(spec.stages[i], found: c?.masterSecrets[i] ?? 0, data: data, kind: kind);
      case PlayKind.trial:
        run = StageRun(spec.stages[i], data: data, kind: kind);
      case PlayKind.room:
        final r = spec.rooms[i];
        run = StageRun.room(r, spec.stages[r.stage], data: data);
      case PlayKind.daily:
        final daily = AdventureDaily.of(p, gameRegistry, i);
        final s = daily.game.id == widget.game.id ? daily.stage : spec.stages.first;
        run = StageRun(s, data: data, kind: kind, rule: daily.twist.ruleFor(s), mirrored: daily.twist.mirrored);
    }
    return widget.game.createSim(run);
  }

  List<Scene> _scenesBefore() {
    if (kind != PlayKind.campaign && kind != PlayKind.master) return const [];
    final c = ref.read(progressProvider).peekCampaign(widget.game.id);
    final boss = spec.worlds[stage.world].boss;
    return [
      if (kind == PlayKind.campaign && stage.index == 0 && !(c?.introSeen ?? false)) ...spec.intro,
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
    if (kind == PlayKind.campaign && stage.index == 0) {
      ref.read(progressProvider.notifier).update((p) => p.campaign(widget.game.id).introSeen = true);
    }
    // Reading the story does not count: stars use the time in the stage.
    GameScope.of(context).clock.reset();
    setState(() => _part = _Part.play);
  }

  void _stageOver() {
    switch (kind) {
      case PlayKind.campaign:
        _campaignOver();
      case PlayKind.master:
        final first = !(ref.read(progressProvider).peekCampaign(widget.game.id)?.masterSeen ?? false);
        final last = stage.index == kCampaignStages - 1 && sim.won;
        final goals = ref.read(progressProvider.notifier).update((p) {
          final c = p.campaign(widget.game.id);
          if (last) c.masterSeen = true;
          return CampaignRules.recordMaster(c, sim);
        });
        _result = _resultOf(sim.won ? Goal.count(goals) : 0, {'goals': goals, 'swiftSeconds': stage.targetSeconds});
        if (last && first && spec.masterEnding.isNotEmpty) {
          setState(() => _part = _Part.ending);
        } else {
          widget.onFinish(_result!);
        }
      case PlayKind.trial:
        final ms = (sim.time * 1000).round();
        var place = 0;
        if (sim.won) {
          place = ref
              .read(progressProvider.notifier)
              .update((p) => CampaignRules.recordTrial(p.campaign(widget.game.id), stage.index, ms));
        }
        final best = ref.read(progressProvider).peekCampaign(widget.game.id)?.boards[stage.index]?.first;
        widget.onFinish(
          _resultOf(sim.won ? spec.trial(stage.index).medal(sim.time) : 0, {
            'place': place,
            'trialMs': ?sim.won ? ms : null,
            'bestMs': ?best,
          }),
        );
      case PlayKind.room:
        widget.onFinish(_resultOf(CampaignRules.roomStars(spec.rooms[widget.config.levelIndex], sim), const {}));
      case PlayKind.daily:
        widget.onFinish(_resultOf(CampaignRules.dailyStars(sim), const {}));
    }
  }

  LevelResult _resultOf(int stars, Map<String, num> stats) => LevelResult(
    completed: sim.won,
    stars: stars,
    score: CampaignRules.scoreOf(sim),
    time: Duration(milliseconds: (sim.time * 1000).round()),
    stats: {...stats, 'falls': sim.falls, if (sim.ruleBroken) 'ruleBroken': 1},
  );

  void _campaignOver() {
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
    // Only the controls may leave the picture.
    if (_part == _Part.play) return StageView(game: widget.game, sim: sim, onOver: _stageOver);
    return ClipRect(child: _story(context));
  }

  Widget _story(BuildContext context) {
    final scope = GameScope.of(context);
    final still = scope.reduceMotion;
    switch (_part) {
      case _Part.before:
        return ScenePlayer(scenes: _before, still: still, onLine: () => scope.sfx(Sfx.tick), onDone: _startPlay);
      case _Part.play:
        return StageView(game: widget.game, sim: sim, onOver: _stageOver);
      case _Part.ending:
        return ScenePlayer(
          scenes: kind == PlayKind.master ? spec.masterEnding : spec.ending,
          still: still,
          onLine: () => scope.sfx(Sfx.tick),
          onDone: () => kind == PlayKind.master ? widget.onFinish(_result!) : setState(() => _part = _Part.credits),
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

  /// Time trials of games with ghosts keep the best run and race it.
  late final bool _haunted = sim.run.kind == PlayKind.trial && sim.ghostPose != null;
  late final String _ghostKey = '${widget.game.id}.${sim.stage.index}';
  late final GhostTape? _ghost = !_haunted
      ? null
      : GhostTape.tryDecode(ref.read(progressRepositoryProvider).ghost(_ghostKey));
  final GhostTape _tape = GhostTape();
  late final StageArtist _artist = widget.game.createArtist(sim);
  late final PadInput pad = PadInput(_geometry(null))..onPress = () => scope.haptic(Haptic.light);

  PadGeometry _geometry(ViewportRoom? v) {
    final layout = widget.game.padFor(sim.stage);
    final settings = ref.read(progressProvider).settings;
    return v == null ? PadGeometry(layout, settings) : PadGeometry(layout, settings, room: v.room, unit: v.scale);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final v = ViewportRoom.maybeOf(context);
    if (v == null || (v.room == pad.geometry.room && v.scale == pad.geometry.unit)) return;
    pad
      ..release()
      ..geometry = _geometry(v);
  }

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
    GestureBinding.instance.pointerRouter.addGlobalRoute(_outside);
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
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_outside);
    _artist.dispose();
    _padPainter.dispose();
    _fx.dispose();
    _frame.dispose();
    super.dispose();
  }

  bool _key(KeyEvent e) {
    if (!scope.paused.value) return pad.key(e);
    // A key let go during a pause must not stay down.
    if (e is KeyUpEvent) pad.key(e);
    return false;
  }

  /// Fingers that landed beside or below the picture, and where they are.
  final Map<int, Offset> _strays = {};

  /// Thumbs often rest on the empty border around the lower half of the
  /// picture; they count as well.
  void _outside(PointerEvent e) {
    if (e is PointerDownEvent) {
      if (scope.paused.value || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final p = box.globalToLocal(e.position);
      if (p.dy < kGameSize.height / 2 || (Offset.zero & kGameSize).contains(p)) return;
      _strays[e.pointer] = p;
      pad.down(e.pointer, p);
      return;
    }
    final last = _strays[e.pointer];
    if (last == null) return;
    if (e is PointerMoveEvent) {
      final p = (context.findRenderObject()! as RenderBox).globalToLocal(e.position);
      _strays[e.pointer] = p;
      pad.move(e.pointer, p, p - last);
    } else if (e is PointerUpEvent || e is PointerCancelEvent) {
      _strays.remove(e.pointer);
      pad.up(e.pointer, e is PointerUpEvent ? last : const Offset(-99, -99));
    }
  }

  @override
  void tick(double dt) {
    _left += dt;
    while (_left >= kStep - 1e-9) {
      _left -= kStep;
      if (_freeze > 0) {
        _freeze--;
        continue;
      }
      var input = pad.take();
      if (sim.run.mirrored) input = _turned(input);
      if (_haunted) input = GhostTape.rounded(input);
      sim.advance(input);
      if (_haunted && !sim.failed && _overIn < 0) _tape.add(input, sim.ghostPose!);
      if (sim.cues.isNotEmpty) _play();
    }
    _fx.update(dt);
    scope.progress.value = sim.progress.clamp(0, 1);
    if (_overIn < 0 && (sim.won || sim.failed)) {
      _overIn = sim.won && sim.stage.isBoss ? 1.6 : 0.7;
      if (sim.won && _haunted && _tape.steps < (_ghost?.steps ?? 1 << 30)) {
        unawaited(ref.read(progressRepositoryProvider).saveGhost(_ghostKey, _tape.encode()));
      }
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

  /// Turns the input of a mirrored stage round.
  static StagePad _turned(StagePad p) => StagePad(
    x: -p.x,
    y: p.y,
    held: p.held,
    pressed: p.pressed,
    drag: Offset(-p.drag.dx, p.drag.dy),
    taps: [for (final t in p.taps) Offset(kGameSize.width - t.dx, t.dy)],
    touching: p.touching,
    thumbs: p.thumbs,
  );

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
      ..clipRect(Offset.zero & size)
      ..translate(o.dx, o.dy);
    final look = StageLook(
      time: v.loopTime,
      reduceMotion: v.scope.reduceMotion,
      shapeMode: v.scope.shapeMode,
      fx: v._fx,
      ghost: v._ghost?.at(v.sim.frame),
    );
    if (v.sim.run.mirrored) {
      Mirror.paint(canvas, () => v._artist.paint(canvas, look));
    } else {
      v._artist.paint(canvas, look);
    }
    canvas.restore();
    v._padPainter.paint(canvas);
  }

  @override
  bool shouldRepaint(_StagePainter old) => true;
}
