import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/app/app.dart';
import 'package:pocket_pixels/app/router.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/progress/progress_repository.dart';

/// Pumps the full app at [location] with silent audio and in-memory storage.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  String location = '/',
  PlayerProfile? profile,
  Size size = const Size(360, 720),
  double textScale = 1,
}) async {
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      audioServiceProvider.overrideWithValue(SilentAudioService()),
      progressRepositoryProvider.overrideWithValue(InMemoryProgressRepository()),
      initialProfileProvider.overrideWithValue(profile ?? PlayerProfile()),
      routerProvider.overrideWithValue(buildRouter(initialLocation: location)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const PocketPixelsApp()));
  await tester.pump();
  return container;
}
