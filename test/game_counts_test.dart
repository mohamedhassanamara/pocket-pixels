import 'dart:io';

import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/screens/splash_screen.dart';

import 'helpers/test_app.dart';

void main() {
  test('48 games, exactly 8 in every category, no id twice', () {
    for (final c in GameCategory.values) {
      expect(gamesIn(c), hasLength(8), reason: c.name);
    }
    expect(gameRegistry, hasLength(48));
    expect({for (final g in gameRegistry) g.id}, hasLength(48));
    expect({for (final g in gameRegistry) g.title}, hasLength(48));
  });

  testWidgets('the splash types out the live game count', (tester) async {
    await pumpApp(tester, location: '/splash');
    await tester.pump(const Duration(milliseconds: 1200));
    final want = '${gameRegistry.length} GAMES · ${GameCategory.values.length} WORLDS OF FUN';
    expect(SplashScreen.countLine, want);
    expect(find.text(want), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('each home tile shows the count of its own category', (tester) async {
    await pumpApp(tester, size: const Size(420, 4000));
    await tester.pump(const Duration(milliseconds: 400));
    for (final c in GameCategory.values) {
      final tile = find.byWidgetPredicate((w) => w is PixelButton && w.semanticLabel == '${c.label} games');
      expect(tile, findsOneWidget, reason: c.name);
      expect(gameCountLabel(c), '${gamesIn(c).length} ${gamesIn(c).length == 1 ? 'game' : 'games'}');
      expect(
        find.descendant(of: tile, matching: find.text(gameCountLabel(c))),
        findsOneWidget,
        reason: c.name,
      );
    }
  });

  test('no source file states a number of games', () {
    final counted = RegExp(r'''['"][^'"\n]*\b\d+ (tiny |mini-?|offline )*games\b''', caseSensitive: false);
    for (final f in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      expect(counted.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });
}
