import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';

import '../helpers/game_harness.dart';

void main() {
  test('36 games, six per category', () {
    expect(gameRegistry, hasLength(36));
    for (final c in GameCategory.values) {
      expect(gamesIn(c), hasLength(6), reason: c.name);
    }
  });

  test('registry ids are unique and metadata is filled in', () {
    final ids = gameRegistry.map((g) => g.id).toSet();
    expect(ids.length, gameRegistry.length);
    for (final g in gameRegistry) {
      expect(g.title, isNotEmpty);
      expect(g.tagline, isNotEmpty);
      expect(g.howToPlay.split('\n').length, inInclusiveRange(2, 4), reason: g.id);
      expect(g.iconSprite.length, 16, reason: '${g.id} icon must be 16x16');
      expect(g.iconSprite.every((r) => r.length == 16), isTrue, reason: '${g.id} icon must be 16x16');
      expect(g.levelCount, g.category == GameCategory.casino ? 6 : 30);
    }
  });

  for (final game in gameRegistry) {
    for (final level in [0, if (game.hasEndlessMode) LevelConfig.endlessIndex]) {
      testWidgets('${game.id} level ${level + 1} runs a few frames', (tester) async {
        await pumpGame(tester, game, level: level, shapeMode: true, reduceMotion: level < 0);
        await skipNote(tester);
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        // Tap and drag across the play area too.
        final center = tester.getCenter(find.byType(PixelViewport));
        await tester.tapAt(center);
        await tester.dragFrom(center, const Offset(30, 60));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
