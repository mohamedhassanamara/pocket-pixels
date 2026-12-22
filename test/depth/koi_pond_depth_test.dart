import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_game.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_logic.dart';

import '../games/koi_pond_test.dart' show feedHome;
import 'depth_check.dart';

void main() {
  checkDepth<KoiPondLevel>(
    const KoiPondGame(),
    build: KoiPondGenerator.generate,
    print: (l) => [
      for (final s in [...l.lilies, ...l.rocks, ...l.koiStarts]) (s.x, s.y),
    ],
    valid: (c, l) {
      expect(l.koiStarts, hasLength(KoiPondGenerator.koiFor(c.tier)));
      final things = [...l.lilies, ...l.rocks];
      for (final (i, a) in things.indexed) {
        for (final b in things.skip(i + 1)) {
          expect(a.distanceTo(b.x, b.y), greaterThanOrEqualTo(44));
        }
      }
      for (final (i, s) in l.koiStarts.indexed) {
        expect(l.lilies[i].distanceTo(s.x, s.y), greaterThanOrEqualTo(79));
      }
    },
    rising: {'koi': (l) => l.koiStarts.length, 'rocks': (l) => l.rocks.length},
    falling: {'notice': (l) => l.notice},
  );

  test('a simple bot brings every koi home on a spread of the levels', () {
    for (var i = 4; i < 200; i += 5) {
      final pond = KoiPond(KoiPondGenerator.generate(LevelConfig.world(const KoiPondGame(), i)));
      final seconds = feedHome(pond);
      expect(pond.done, isTrue, reason: 'level ${i + 1}');
      expect(seconds, lessThan(200), reason: 'level ${i + 1}');
    }
  });
}
