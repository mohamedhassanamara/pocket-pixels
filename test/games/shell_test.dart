import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

class _FakeGame extends MiniGame {
  const _FakeGame({this.stars = 2, this.note});

  final int stars;
  final String? note;

  @override
  String? preLevelNote(LevelConfig config) => note;

  @override
  String get id => 'fake';
  @override
  String get title => 'Fake';
  @override
  String get tagline => 'Test game';
  @override
  String get howToPlay => 'Tap.\nWin.';
  @override
  GameCategory get category => GameCategory.play;
  @override
  Sprite get iconSprite => List.filled(16, '4' * 16);

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) => GestureDetector(
    onTap: () =>
        onFinish(LevelResult(completed: stars > 0, stars: stars, score: 123, time: const Duration(seconds: 9))),
    child: const ColoredBox(color: Color(0xFF000000), child: SizedBox.expand()),
  );
}

void main() {
  testWidgets('finishing shows results and records progress', (tester) async {
    final container = await pumpGame(tester, const _FakeGame());
    await tester.pump();
    await tester.tap(find.byType(GestureDetector).last);
    await tester.pump();
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
    expect(find.text('NEXT'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    final p = container.read(progressProvider);
    expect(p.game('fake').level(0).stars, 2);
    expect(p.xp, greaterThan(0));
    // Retry starts a fresh attempt.
    await tester.tap(find.text('RETRY'));
    await tester.pump();
    expect(find.text('LEVEL CLEAR!'), findsNothing);
  });

  testWidgets('failing offers no next level', (tester) async {
    await pumpGame(tester, const _FakeGame(stars: 0));
    await tester.pump();
    await tester.tap(find.byType(GestureDetector).last);
    await tester.pump();
    expect(find.text('TRY AGAIN'), findsOneWidget);
    expect(find.text('NEXT'), findsNothing);
  });

  testWidgets('Your Mix goes on after a loss', (tester) async {
    await pumpGame(tester, const _FakeGame(stars: 0), mix: true);
    await tester.pump();
    await tester.tap(find.byType(GestureDetector).last);
    await tester.pump();
    expect(find.text('TRY AGAIN'), findsOneWidget);
    expect(find.text('NEXT GAME'), findsOneWidget);
  });

  testWidgets('pause menu opens and resumes', (tester) async {
    await pumpGame(tester, const _FakeGame());
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Pause'));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    await tester.tap(find.text('RESUME'));
    await tester.pump();
    expect(find.text('PAUSED'), findsNothing);
  });

  testWidgets('pre-level note shows before play', (tester) async {
    await pumpGame(tester, const _FakeGame(note: 'Remember the rules.'));
    await tester.pump();
    expect(find.text('Remember the rules.'), findsOneWidget);
    await tester.tap(find.text('START'));
    await tester.pump();
    expect(find.text('Remember the rules.'), findsNothing);
  });

  testWidgets('leaving the app pauses the game', (tester) async {
    await pumpGame(tester, const _FakeGame());
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
  });
}
