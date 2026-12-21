import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/adventure/story/dialogue_view.dart';
import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/adventure/story/story_models.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/games/shared/game_shell.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';
import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

void main() {
  Future<void> settle(WidgetTester tester) => tester.pump(const Duration(milliseconds: 500));

  testWidgets('first visit asks for a class, then shows the hub', (tester) async {
    final c = await pumpApp(tester, location: '/category/adventure');
    await settle(tester);
    expect(find.text('CHOOSE YOUR HERO'), findsOneWidget);
    await tester.tap(find.text('MAGE'));
    await settle(tester);
    expect(c.read(progressProvider).hero.cls.name, 'mage');
    expect(find.text('STORY MODE'), findsOneWidget);
  });

  testWidgets('the home shortcut asks for a class too', (tester) async {
    await pumpApp(tester, location: '/story');
    await settle(tester);
    await tester.tap(find.text('RANGER'));
    await settle(tester);
    expect(find.textContaining('MOSSY VALE'), findsOneWidget);
  });

  testWidgets('the map opens the current node and a scene can be read to its end', (tester) async {
    final c = await pumpApp(tester, location: '/story', profile: storyProfile('c1-1'));
    await settle(tester);
    expect(find.textContaining('MOSSY VALE'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^The Great Lantern')));
    await tester.pump();
    await settle(tester);
    expect(find.byType(DialogueView), findsOneWidget);
    // Two taps per line: finish typing, then continue.
    for (var i = 0; i < StoryData.node('c1-1')!.node.intro.length; i++) {
      await tester.tapAt(const Offset(180, 400));
      await tester.pump();
      if (find.byType(DialogueView).evaluate().isEmpty) break;
      await tester.tapAt(const Offset(180, 400));
      await tester.pump();
    }
    await settle(tester);
    await settle(tester);
    expect(c.read(progressProvider).story.isDone('c1-1'), isTrue);
    expect(find.byType(DialogueView), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^Turnip Cellar, 0 stars')), findsOneWidget);
  });

  testWidgets('typewriter reveals text over time', (tester) async {
    await pumpApp(tester, location: '/story/c1-1', profile: storyProfile('c1-1'));
    final full = StoryData.node('c1-1')!.node.intro.first.text;
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(full), findsOneWidget, reason: 'only the invisible sizing copy');
    await tester.pump(const Duration(seconds: 4));
    expect(find.text(full), findsNWidgets(2));
  });

  testWidgets('a chapter boss runs: talk, fight, then the way back', (tester) async {
    await pumpApp(tester, location: '/story/c1-boss', profile: storyProfile('c1-boss'));
    await settle(tester);
    expect(find.text('OLD MOSSWHISKER'), findsOneWidget);
    await tester.tap(find.text('SKIP'));
    await settle(tester);
    expect(find.byType(GameShell), findsOneWidget);
    expect(find.text('CH1 BOSS'), findsOneWidget);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('locked nodes cannot be opened by a link', (tester) async {
    await pumpApp(tester, location: '/story/c6-boss', profile: storyProfile('c1-2'));
    await settle(tester);
    expect(find.text('KING UMBRA'), findsNothing);
    expect(find.byType(GameShell), findsNothing);
  });

  testWidgets('credits scroll and remember they were seen', (tester) async {
    final c = await pumpApp(tester, location: '/credits', profile: richProfile());
    await settle(tester);
    expect(c.read(progressProvider).story.creditsSeen, isTrue);
    await tester.pump(const Duration(seconds: 60));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Thank you for playing!'), findsOneWidget);
  });

  for (final p in StoryData.places.where((p) => p.node.kind != NodeKind.scene)) {
    testWidgets('mission ${p.id} runs', (tester) async {
      await pumpGame(tester, gameById(p.node.gameId!)!, storyConfig: p.node.config);
      await skipNote(tester);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
