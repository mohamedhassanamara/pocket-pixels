import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';

/// Services the shell provides to a running game.
class GameScope extends InheritedWidget {
  const GameScope({
    required super.child,
    required this.audio,
    required this.haptics,
    required this.paused,
    required this.clock,
    required this.progress,
    required this.reduceMotion,
    required this.shapeMode,
    this.hero,
    this.bankroll,
    super.key,
  });

  final AudioService audio;
  final HapticsService haptics;

  /// True while the pause menu, tutorial or results are shown.
  final ValueListenable<bool> paused;

  /// Play time, excluding pauses.
  final Stopwatch clock;

  /// 0..1 progress the game may report for the HUD bar.
  final ValueNotifier<double> progress;
  final bool reduceMotion;
  final bool shapeMode;

  /// Set for Adventure games.
  final HeroContext? hero;

  /// Set for Casino games.
  final BankrollService? bankroll;

  Duration get elapsed => clock.elapsed;

  void sfx(Sfx s) => audio.play(s);
  void haptic(Haptic h) => haptics.fire(h);

  static GameScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<GameScope>();
    assert(scope != null, 'GameScope not found: games must run inside GameShell');
    return scope!;
  }

  static GameScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<GameScope>();

  @override
  bool updateShouldNotify(GameScope old) =>
      old.reduceMotion != reduceMotion || old.shapeMode != shapeMode || old.paused != paused;
}
