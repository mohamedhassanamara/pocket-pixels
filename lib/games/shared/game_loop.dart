import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/games/shared/game_scope.dart';

/// Base state for widget games with a frame loop.
abstract class GameLoopState<T extends StatefulWidget> extends State<T>
    with SingleTickerProviderStateMixin<T>, GameLoopMixin<T>;

/// Calls [tick] with a clamped delta every frame while not paused, and
/// exposes screen shake.
mixin GameLoopMixin<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  late final Ticker _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;
  bool _started = false;
  double _shakeTime = 0;
  double _shakeAmp = 0;
  double _flash = 0;

  GameScope get scope => GameScope.of(context);

  /// Seconds of unpaused play since [startLoop].
  double loopTime = 0;

  void tick(double dt);

  void startLoop() {
    if (_started) return;
    _started = true;
    _ticker.start();
  }

  void stopLoop() {
    if (_ticker.isActive) _ticker.stop();
  }

  void _onTick(Duration now) {
    final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = now;
    if (!mounted || scope.paused.value) return;
    loopTime += dt;
    if (_shakeTime > 0) _shakeTime -= dt;
    if (_flash > 0) _flash -= dt;
    tick(dt);
  }

  /// Starts a brief screen shake unless reduce motion is on.
  void shake([double amplitude = 2, double seconds = 0.2]) {
    if (scope.reduceMotion) return;
    _shakeAmp = amplitude;
    _shakeTime = seconds;
  }

  /// Starts a brief white flash unless reduce motion is on.
  void flash([double seconds = 0.08]) {
    if (scope.reduceMotion) return;
    _flash = seconds;
  }

  /// Current whole-pixel shake offset.
  Offset get shakeOffset {
    if (_shakeTime <= 0) return Offset.zero;
    final f = (loopTime * 60).floor();
    return Offset(((f * 7) % 3 - 1) * _shakeAmp, ((f * 13) % 3 - 1) * _shakeAmp);
  }

  bool get flashing => _flash > 0;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}
