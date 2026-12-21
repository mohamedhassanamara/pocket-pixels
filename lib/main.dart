import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/app/app.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/sprites.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/pets.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/progress/progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Press Start 2P'], text);
  });
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

  final prefs = await SharedPreferences.getInstance();
  final repo = SharedPrefsProgressRepository(prefs);
  final profile = await repo.load();
  Palette.current = paletteFor(profile);

  SpriteAtlas.instance.warmUp([
    ...Sprites.all,
    ...Sprites.moods,
    for (final pet in Pets.all) ...pet.frames,
    // Each game's own sprites are rendered when it opens (see GameShell).
    for (final g in gameRegistry) g.iconSprite,
  ]);

  final audio = ChiptuneAudioService();
  await audio.init();

  runApp(
    ProviderScope(
      overrides: [
        progressRepositoryProvider.overrideWithValue(repo),
        initialProfileProvider.overrideWithValue(profile),
        audioServiceProvider.overrideWithValue(audio),
      ],
      child: const PocketPixelsApp(),
    ),
  );
}
