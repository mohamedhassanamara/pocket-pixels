import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/games/game_registry.dart';

import 'helpers/test_app.dart';
import 'helpers/test_profiles.dart';

/// Overflows surface as exceptions in widget tests.
void main() {
  const sizes = {'small phone': Size(320, 568), 'tablet': Size(1024, 1366)};
  final routes = [
    '/', '/category/calm', '/category/focus', '/category/memory', '/category/play', //
    '/category/adventure', '/category/casino', '/game/pixel_slots', //
    '/game/bubble_pop', '/game/brick_bounce', '/daily', '/gauntlet', '/run/gauntlet/202651', //
    '/run/endless/tidy_up', '/stats', '/shop', '/achievements', '/settings', '/trophies',
    for (final g in gameRegistry) '/play/${g.id}/0',
  ];
  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final scale in [1.0, 2.0]) {
      for (final route in routes) {
        testWidgets('$route fits a $name at text scale $scale', (tester) async {
          await pumpApp(tester, location: route, size: size, textScale: scale, profile: richProfile());
          await tester.pump(const Duration(milliseconds: 400));
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
