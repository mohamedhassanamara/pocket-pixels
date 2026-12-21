import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/result_dialog.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';
import 'package:pocket_pixels/games/shared/hud.dart';
import 'package:pocket_pixels/games/shared/overlays.dart';
import 'package:pocket_pixels/games/shared/results_view.dart';
import 'package:pocket_pixels/meta/daily_mix.dart';
import 'package:pocket_pixels/meta/shop.dart';
import 'package:pocket_pixels/progress/apply_result.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

enum _Phase { tutorial, note, mood, playing, results }

/// Runs a level as part of Story Mode instead of the game's own track.
class StoryRun {
  const StoryRun({required this.config, required this.label, required this.record, required this.onContinue});

  final LevelConfig config;
  final String label;
  final Reward Function(LevelResult result) record;

  /// Called from the results screen after a clear.
  final VoidCallback onContinue;
}

/// Wraps any [MiniGame] level with HUD, pause, tutorial and results.
class GameShell extends ConsumerStatefulWidget {
  const GameShell({required this.game, required this.levelIndex, super.key, this.dailyMix = false, this.story});

  final MiniGame game;
  final int levelIndex; // -1 = endless
  final bool dailyMix;
  final StoryRun? story;

  @override
  ConsumerState<GameShell> createState() => _GameShellState();
}

class _GameShellState extends ConsumerState<GameShell> {
  late LevelConfig _config;
  late _Phase _phase;
  final _paused = ValueNotifier<bool>(true);
  final _progress = ValueNotifier<double>(0);
  final _clock = Stopwatch();
  bool _menuOpen = false;
  bool _howToOpen = false;
  int _attempt = 0;
  bool _moodGiven = false;
  LevelResult? _result;
  late final AppLifecycleListener _lifecycle;
  late final AudioService _audio = ref.read(audioServiceProvider);
  Reward? _reward;
  HeroContext? _hero;
  Timer? _casinoTimer;
  int? _reminderMinutes;

  MiniGame get game => widget.game;
  bool get _casino => game.category == GameCategory.casino;
  bool get _calm => game.category == GameCategory.calm;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _pause);
    _config =
        widget.story?.config ??
        (widget.levelIndex < 0
            ? LevelConfig.endless()
            : LevelConfig.forLevel(game.id, widget.levelIndex, levelCount: game.levelCount));
    if (_casino) {
      ref.read(bankrollServiceProvider).enterGame(game.id);
      _casinoTimer = Timer.periodic(const Duration(seconds: 1), (_) => _casinoTick());
    }
    SpriteAtlas.instance.warmUp(game.sprites);
    final profile = ref.read(progressProvider);
    final seen = profile.peekGame(game.id)?.tutorialSeen ?? false;
    _phase = !seen ? _Phase.tutorial : _afterTutorial();
    if (_phase == _Phase.playing) _beginPlay();
    final track = game.track;
    if (track != null) {
      _audio.startTrack(track);
    } else if (_calm) {
      _audio.startAmbient();
    }
  }

  void _casinoTick() {
    if (_phase != _Phase.playing || _menuOpen) return;
    ref.read(bankrollServiceProvider).addVisitTime(const Duration(seconds: 1));
    final minutes = ref.read(casinoSessionProvider).add(const Duration(seconds: 1));
    if (minutes != null && ref.read(progressProvider).settings.sessionReminder) {
      setState(() => _reminderMinutes = minutes);
    }
  }

  String? get _note => _config.mission?.objective ?? game.preLevelNote(_config);

  _Phase _afterTutorial() {
    if (_note != null) return _Phase.note;
    return _afterNote();
  }

  _Phase _afterNote() {
    final s = ref.read(progressProvider).settings;
    if (_calm && s.moodCheckIn && _attempt == 0) return _Phase.mood;
    return _Phase.playing;
  }

  void _go(_Phase next) {
    setState(() => _phase = next);
    if (next == _Phase.playing) _beginPlay();
  }

  void _beginPlay() {
    if (game.category == GameCategory.adventure) _hero = ref.read(heroServiceProvider).context();
    _clock
      ..reset()
      ..start();
    _paused.value = false;
  }

  void _pause() {
    if (_phase != _Phase.playing || _menuOpen) return;
    _clock.stop();
    _paused.value = true;
    setState(() => _menuOpen = true);
  }

  void _resume() {
    _clock.start();
    _paused.value = false;
    setState(() {
      _menuOpen = false;
      _howToOpen = false;
    });
  }

  void _restart() {
    setState(() {
      _attempt++;
      _menuOpen = false;
      _howToOpen = false;
      _result = null;
      _reward = null;
      _progress.value = 0;
      _phase = _Phase.playing;
    });
    _beginPlay();
  }

  Future<void> _quit() async {
    if (_casino) await leaveCasinoGame(context, ref.read(bankrollServiceProvider));
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _onFinish(LevelResult result) {
    if (_result != null || !mounted) return;
    _clock.stop();
    _paused.value = true;
    final reward =
        widget.story?.record(result) ?? ref.read(progressProvider.notifier).recordResult(game, _config, result);
    final audio = ref.read(audioServiceProvider);
    if (result.cleared || _config.isEndless) {
      audio.play(Sfx.success);
      ref.read(hapticsProvider).fire(Haptic.medium);
    } else {
      audio.play(Sfx.fail);
      ref.read(hapticsProvider).fire(Haptic.heavy);
    }
    if (widget.dailyMix && result.cleared) {
      final mix = dailyMixFor(dateKey(DateTime.now()), gameRegistry);
      final idx = mix.indexOf(game.id);
      final notifier = ref.read(progressProvider.notifier);
      if (idx >= 0 && notifier.dailyMixStepToday() <= idx) notifier.setDailyMixStep(idx + 1);
    }
    setState(() {
      _result = result;
      _reward = reward;
      _phase = _Phase.results;
    });
  }

  ({String label, VoidCallback action})? _next() {
    final r = _result!;
    final story = widget.story;
    if (story != null) return r.cleared ? (label: 'CONTINUE', action: story.onContinue) : null;
    if (widget.dailyMix) {
      if (!r.cleared) return null;
      final mix = dailyMixFor(dateKey(DateTime.now()), gameRegistry);
      final idx = mix.indexOf(game.id);
      if (idx < 0 || idx + 1 >= mix.length) {
        return (label: 'MIX DONE!', action: _quit);
      }
      final nextGame = gameById(mix[idx + 1])!;
      final level = ref.read(progressProvider).peekGame(nextGame.id)?.nextLevel(nextGame.levelCount) ?? 0;
      return (label: 'NEXT GAME', action: () => context.pushReplacement('/play/${nextGame.id}/$level?mix=1'));
    }
    if (_config.isEndless || !r.cleared || widget.levelIndex + 1 >= game.levelCount) return null;
    return (
      label: _casino ? 'NEXT TABLE' : 'NEXT',
      action: () => context.pushReplacement('/play/${game.id}/${widget.levelIndex + 1}'),
    );
  }

  @override
  void dispose() {
    if (game.track != null) {
      _audio.stopTrack();
    } else if (_calm) {
      _audio.stopAmbient();
    }
    _lifecycle.dispose();
    _casinoTimer?.cancel();
    _paused.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(progressProvider);
    final settings = profile.settings;
    final label =
        widget.story?.label ??
        (_config.isEndless ? (_calm ? 'ZEN' : 'ENDLESS') : '${_casino ? 'TABLE' : 'LV'} ${widget.levelIndex + 1}');
    final next = _phase == _Phase.results ? _next() : null;

    Widget overlay() {
      if (_howToOpen) {
        return TutorialOverlay(game: game, onDone: () => setState(() => _howToOpen = false), buttonLabel: 'BACK');
      }
      if (_menuOpen) {
        return PauseOverlay(
          onResume: _resume,
          onRestart: _restart,
          onHowTo: () => setState(() => _howToOpen = true),
          onQuit: _quit,
        );
      }
      switch (_phase) {
        case _Phase.tutorial:
          return TutorialOverlay(
            game: game,
            onDone: () {
              ref.read(progressProvider.notifier).markTutorialSeen(game.id);
              _go(_afterTutorial());
            },
          );
        case _Phase.note:
          return NoteOverlay(
            title: _config.mission != null ? 'MISSION' : 'GET READY',
            text: _note!,
            onDone: () => _go(_afterNote()),
          );
        case _Phase.mood:
          return MoodOverlay(
            onPick: (m) {
              _moodGiven = true;
              ref.read(progressProvider.notifier).addMoodBefore(game.id, m);
              _go(_Phase.playing);
            },
            onSkip: () => _go(_Phase.playing),
          );
        case _Phase.results:
          return ResultsView(
            game: game,
            config: _config,
            result: _result!,
            reward: _reward!,
            audio: ref.read(audioServiceProvider),
            reduceMotion: settings.reduceMotion,
            onRetry: _restart,
            onMenu: _quit,
            onNext: next?.action,
            nextLabel: next?.label ?? 'NEXT',
            askMood: _moodGiven,
            onMood: (m) => ref.read(progressProvider.notifier).addMoodAfter(m),
          );
        case _Phase.playing:
          return const SizedBox.shrink();
      }
    }

    final started = _phase == _Phase.playing || _phase == _Phase.results;
    return PopScope(
      canPop: !_casino && (_phase != _Phase.playing || _menuOpen),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_phase != _Phase.playing || _menuOpen) {
          unawaited(_quit());
        } else {
          _pause();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              GameHud(
                label: label,
                onPause: _pause,
                progress: _progress,
                clock: _clock,
                showTimer: game.showTimer,
                frameColor: pc(Shop.frameColor(profile.hudFrame)),
                accent: game.category.accent,
              ),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ValueListenableBuilder<bool>(
                      valueListenable: _paused,
                      builder: (context, paused, child) => TickerMode(enabled: !paused, child: child!),
                      child: GameScope(
                        audio: ref.read(audioServiceProvider),
                        haptics: ref.read(hapticsProvider),
                        paused: _paused,
                        clock: _clock,
                        progress: _progress,
                        reduceMotion: settings.reduceMotion,
                        shapeMode: settings.shapeMode,
                        hero: _hero,
                        bankroll: _casino ? ref.read(bankrollServiceProvider) : null,
                        child: PixelViewport(
                          child: started
                              ? KeyedSubtree(
                                  key: ValueKey(_attempt),
                                  child: Builder(builder: (ctx) => game.buildLevel(ctx, _config, _onFinish)),
                                )
                              : const SizedBox.expand(),
                        ),
                      ),
                    ),
                    overlay(),
                    if (_reminderMinutes != null)
                      Align(
                        alignment: Alignment.topCenter,
                        child: SessionReminder(
                          minutes: _reminderMinutes!,
                          onClose: () => setState(() => _reminderMinutes = null),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
