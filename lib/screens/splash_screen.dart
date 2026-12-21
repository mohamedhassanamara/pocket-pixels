import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

/// Types out the logo, plays the level-up jingle, then goes home (<1.5 s).
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  static const logo = 'POCKET PIXELS';

  /// Always counted from the registry.
  static String get countLine => '${gameCountLabel().toUpperCase()} · ${GameCategory.values.length} WORLDS OF FUN';

  /// Letters of the whole splash, typed one after another.
  static int get letters => logo.length + countLine.length;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  int _chars = 0;
  Timer? _typer;
  Timer? _done;

  @override
  void initState() {
    super.initState();
    final reduce = ref.read(progressProvider).settings.reduceMotion;
    ref.read(audioServiceProvider).play(Sfx.levelUp);
    if (reduce) {
      _chars = SplashScreen.letters;
    } else {
      _typer = Timer.periodic(const Duration(milliseconds: 22), (t) {
        if (!mounted) return;
        setState(() => _chars++);
        if (_chars >= SplashScreen.letters) t.cancel();
      });
    }
    _done = Timer(const Duration(milliseconds: 1300), () {
      if (mounted) context.go('/');
    });
  }

  @override
  void dispose() {
    _typer?.cancel();
    _done?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const logo = SplashScreen.logo;
    final line = SplashScreen.countLine;
    final text = logo.substring(0, _chars.clamp(0, logo.length));
    final count = line.substring(0, (_chars - logo.length).clamp(0, line.length));
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.go('/'),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SpriteView(Sprites.appIcon, cell: 6),
              const SizedBox(height: 24),
              SizedBox(height: 40, child: PixelText(text, size: 16, color: pc(P.yellow), shadow: true)),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: PixelText(count, color: pc(P.grey), align: TextAlign.center),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
