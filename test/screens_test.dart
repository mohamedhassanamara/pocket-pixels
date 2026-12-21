import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';

import 'helpers/test_app.dart';

void main() {
  testWidgets('splash types out and goes home', (tester) async {
    await pumpApp(tester, location: '/splash');
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('POCKET PIXELS'), findsOneWidget);
    expect(find.textContaining('MISSIONS'), findsOneWidget);
  });

  for (final route in [
    '/',
    '/stats',
    '/shop',
    '/achievements',
    '/settings',
    '/gallery',
    '/hero',
    '/camp',
    '/story',
    '/credits',
  ]) {
    testWidgets('screen $route renders', (tester) async {
      await pumpApp(tester, location: route);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  }

  for (final c in GameCategory.values) {
    testWidgets('category ${c.name} renders', (tester) async {
      await pumpApp(tester, location: '/category/${c.name}');
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('level select renders for every game', (tester) async {
    for (final g in gameRegistry) {
      await pumpApp(tester, location: '/game/${g.id}');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(g.title.toUpperCase()), findsWidgets);
    }
  });
}
