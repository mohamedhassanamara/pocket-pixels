import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/app/router.dart';
import 'package:pocket_pixels/app/theme.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

/// Picks the palette for the current settings and cosmetics.
Palette paletteFor(PlayerProfile p) =>
    p.settings.highContrast ? Palette.highContrast : (Palette.all[p.theme] ?? Palette.standard);

class PocketPixelsApp extends ConsumerStatefulWidget {
  const PocketPixelsApp({super.key});

  @override
  ConsumerState<PocketPixelsApp> createState() => _PocketPixelsAppState();
}

class _PocketPixelsAppState extends ConsumerState<PocketPixelsApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.read(progressProvider.notifier).refreshDay();
        ref.read(audioServiceProvider).resume();
      },
      onPause: () => ref.read(audioServiceProvider).suspend(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _rebuildAll() {
    void mark(Element e) {
      e
        ..markNeedsBuild()
        ..visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(progressProvider);
    final s = profile.settings;
    ref.read(audioServiceProvider)
      ..sfxEnabled = s.sfx
      ..musicEnabled = s.music;
    if (!s.music) {
      ref.read(audioServiceProvider)
        ..stopAmbient()
        ..stopTrack();
    }
    ref.read(hapticsProvider).enabled = s.haptics;

    final palette = paletteFor(profile);
    if (!identical(palette, Palette.current)) {
      Palette.current = palette;
      SpriteAtlas.instance.invalidate();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _rebuildAll();
      });
    }

    return MaterialApp.router(
      title: 'Pocket Pixels',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
