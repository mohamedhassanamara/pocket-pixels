import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_game.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_generator.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_logic.dart';

import '../games/lantern_drift_test.dart' show play;
import 'depth_check.dart';

void main() {
  checkDepth<LanternLevel>(
    const LanternDriftGame(),
    build: LanternLevel.of,
    print: (l) => [l.shape!.name, l.shape!.points],
    valid: (c, l) {
      final shape = l.shape!;
      expect(shape.points, hasLength(SkyShapeGenerator.starsFor(c)));
      expect(shape.lines.expand((s) => s).toSet(), containsAll([for (var i = 0; i < shape.points.length - 1; i++) i]));
      final sky = LanternSky(l);
      for (final a in sky.spots) {
        expect(a.x, inInclusiveRange(12, 168));
        expect(a.y, inInclusiveRange(kSkyTop + 10, kSkyBottom - 18));
        for (final b in sky.spots) {
          if (a != b) expect((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y), greaterThan(16 * 16));
        }
      }
    },
    rising: {'stars': (l) => l.shape!.points.length, 'wind': (l) => l.wind},
    falling: {'reach': (l) => l.catchRadius},
  );

  test('a relaxed player completes a spread of the skies in under five minutes', () {
    for (var i = 4; i < 200; i += 5) {
      final sky = LanternSky(LanternLevel.of(LevelConfig.world(const LanternDriftGame(), i)));
      expect(play(sky), lessThan(270), reason: 'level ${i + 1}');
      expect(sky.complete, isTrue);
    }
  });
}
