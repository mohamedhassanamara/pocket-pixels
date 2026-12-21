import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/result_dialog.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/game_shell.dart';
import 'package:pocket_pixels/progress/apply_result.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/progress/progress_repository.dart';

/// Pumps [game] level [level] inside the real [GameShell], tutorial and mood
/// check-in skipped, with silent audio. [storyConfig] plays it as a story
/// mission.
Future<ProviderContainer> pumpGame(
  WidgetTester tester,
  MiniGame game, {
  int level = 0,
  bool shapeMode = false,
  bool reduceMotion = false,
  HeroState? hero,
  BankrollState? bankroll,
  LevelConfig? storyConfig,
  int casinoSeed = 1234,
}) async {
  tester.view.physicalSize = const Size(1080, 2160);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final profile = PlayerProfile(hero: hero, bankroll: bankroll);
  profile.settings
    ..moodCheckIn = false
    ..shapeMode = shapeMode
    ..reduceMotion = reduceMotion;
  profile.game(game.id).tutorialSeen = true;
  final container = ProviderContainer(
    overrides: [
      audioServiceProvider.overrideWithValue(SilentAudioService()),
      progressRepositoryProvider.overrideWithValue(InMemoryProgressRepository()),
      initialProfileProvider.overrideWithValue(profile),
      casinoSeedProvider.overrideWithValue(() => casinoSeed),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: GameShell(
          game: game,
          levelIndex: level,
          story: storyConfig == null
              ? null
              : StoryRun(config: storyConfig, label: 'STORY', record: (_) => Reward(), onContinue: () {}),
        ),
      ),
    ),
  );
  return container;
}

/// Pumps frames until the pop-up of the running casino round is in place.
Future<CasinoResultDialog> finishRound(WidgetTester tester) async {
  final dialog = find.byType(CasinoResultDialog);
  for (var i = 0; i < 3000 && dialog.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 33));
  }
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 800));
  return tester.widget<CasinoResultDialog>(dialog);
}

/// Finishes the round and taps [button] in its pop-up.
Future<CasinoResultDialog> closeRound(WidgetTester tester, {String button = 'CHANGE BET'}) async {
  final dialog = await finishRound(tester);
  final target = find.text(dialog.tableDone ? 'TABLE RESULT' : button);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return dialog;
}

/// Dismisses a pre-level note if the game shows one.
Future<void> skipNote(WidgetTester tester) async {
  final start = find.text('START');
  if (start.evaluate().isNotEmpty) {
    await tester.tap(start);
    await tester.pump();
  }
}
