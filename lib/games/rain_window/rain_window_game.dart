import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/synth.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/rain_window/rain_window_view.dart';

class RainWindowGame extends MiniGame {
  const RainWindowGame();

  @override
  String get id => 'rain_window';
  @override
  String get title => 'Rain Window';
  @override
  String get tagline => 'Trace drops across a rainy window.';
  @override
  String get howToPlay =>
      'Trace a drop into others to merge them.\nLead the right amount of water into each ring.\n'
      'Too much? Tap the drop to split it.';
  @override
  GameCategory get category => GameCategory.calm;
  @override
  Track get track => const Track('rain', _rain);

  /// Steady rain with a few drips, eight seconds long.
  static List<Note> _rain() {
    final rng = SeededRng(5);
    return [
      for (var i = 0; i < 4; i++)
        Note(freq: 7000, ms: 2600, at: i * 2000, wave: Wave.noise, volume: 0.05, attackMs: 600, releaseMs: 600),
      for (var i = 0; i < 4; i++)
        Note(freq: 1400, ms: 2600, at: i * 2000, wave: Wave.noise, volume: 0.04, attackMs: 600, releaseMs: 600),
      for (var i = 0; i < 34; i++)
        Note(
          freq: 900 + rng.nextDouble() * 1500,
          toFreq: 400,
          ms: 40,
          at: rng.nextInt(7900),
          wave: Wave.sine,
          volume: 0.03 + rng.nextDouble() * 0.04,
        ),
    ];
  }

  @override
  Sprite get iconSprite => const [
    'ffffffffffffffff',
    'f22222222222222f',
    'f22222b22222222f',
    'f2222bbb222b222f',
    'f2222b4b222b222f',
    'f2222bbb22b4b22f',
    'f222222222bbb22f',
    'f22b22222222222f',
    'f2bbb2222200000f',
    'f2b4b2220007070f',
    'f2bbb2220000000f',
    'f00002000707070f',
    'f07070000000000f',
    'f00000707070707f',
    'ffffffffffffffff',
    'eeeeeeeeeeeeeeee',
  ];

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      RainWindowView(config: config, onFinish: onFinish);
}
