import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/xp.dart';

void main() {
  group('Xp', () {
    test('level thresholds follow the triangular curve', () {
      expect(Xp.xpForLevel(1), 0);
      expect(Xp.xpForLevel(2), 50);
      expect(Xp.xpForLevel(3), 150);
      expect(Xp.xpForLevel(4), 300);
    });

    test('levelForXp is the inverse of xpForLevel', () {
      for (var l = 1; l < 40; l++) {
        expect(Xp.levelForXp(Xp.xpForLevel(l)), l);
        expect(Xp.levelForXp(Xp.xpForLevel(l + 1) - 1), l);
      }
    });

    test('progress is within 0..1', () {
      for (var xp = 0; xp < 5000; xp += 37) {
        final v = Xp.levelProgress(xp);
        expect(v, inInclusiveRange(0, 1));
      }
    });

    test('titles ladder starts at Rookie and caps', () {
      expect(Xp.titleFor(1), 'Rookie');
      expect(Xp.titleFor(13), 'Pixel Knight');
      expect(Xp.titleFor(999), Xp.titles.last);
    });
  });

  group('star helpers', () {
    test('lower is better', () {
      expect(starsLowerBetter(5, 5, 10), 3);
      expect(starsLowerBetter(8, 5, 10), 2);
      expect(starsLowerBetter(30, 5, 10), 1);
    });

    test('higher is better', () {
      expect(starsHigherBetter(0.95, 0.9, 0.7), 3);
      expect(starsHigherBetter(0.8, 0.9, 0.7), 2);
      expect(starsHigherBetter(0.5, 0.9, 0.7), 1);
      expect(starsHigherBetter(0.2, 0.9, 0.7, 0.4), 0);
    });
  });

  test('LevelConfig difficulty spans 0..1 over 30 levels', () {
    expect(LevelConfig.forLevel('x', 0).difficulty, 0);
    expect(LevelConfig.forLevel('x', 29).difficulty, 1);
    expect(LevelConfig.forLevel('x', 5).seed, LevelConfig.forLevel('x', 5).seed);
    expect(LevelConfig.forLevel('x', 5).seed, isNot(LevelConfig.forLevel('y', 5).seed));
  });
}
