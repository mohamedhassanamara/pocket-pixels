import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/depth/play_modes.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/progress/models.dart';

void main() {
  group('difficulty', () {
    test('rises like a saw over the ten Worlds', () {
      expect(difficultyFor(0), 0);
      expect(difficultyFor(kDepthLevels - 1), 1);
      for (var w = 0; w < kLevelWorlds; w++) {
        final d = [for (var i = 0; i < kWorldLevels; i++) difficultyFor(w * kWorldLevels + i)];
        expect(d.last, closeTo((w + 1) / 10, 1e-9), reason: 'Gate of World ${w + 1}');
        for (var i = 0; i < kWorldLevels - 1; i++) {
          expect(d[i], lessThan(d.last), reason: 'the Gate is the hardest');
          expect(d[i], inInclusiveRange(0, 1));
        }
        for (final breather in [4, 14]) {
          expect(d[breather], lessThan(d[breather - 1]));
          expect(d[breather], lessThan(d[breather + 1]));
        }
        expect(d[9], greaterThan(d[8]));
        expect(d[9], greaterThan(d[10]), reason: 'spike');
        if (w > 0) {
          final gate = difficultyFor(w * kWorldLevels - 1);
          expect(d.first, lessThan(gate));
          expect(d.first, greaterThan(gate - 0.1));
        }
      }
    });

    // Level number to what the curve must give.
    for (final (level, want) in const [
      (1, 0.0),
      (20, 0.1),
      (21, 0.05),
      (40, 0.2),
      (100, 0.5),
      (101, 0.45),
      (200, 1.0),
    ]) {
      test('level $level', () => expect(difficultyFor(level - 1), closeTo(want, 1e-9)));
    }

    test('Hard Mode adds a quarter, Endless rises to the cap', () {
      for (var i = 0; i < kDepthLevels; i++) {
        expect(hardDifficultyFor(i), closeTo(difficultyFor(i) + 0.25, 1e-9));
      }
      var last = 0.0;
      for (var s = 0; s < 200; s++) {
        final d = endlessDifficultyFor(s);
        expect(d, greaterThan(last));
        expect(d, lessThan(kMaxDifficulty));
        last = d;
      }
      expect(endlessDifficultyFor(25), greaterThan(1));
    });
  });

  group('Worlds', () {
    GameProgress progress({int stars = 2, int levels = 20, bool gate = true}) => GameProgress(
      levels: {
        for (var i = 0; i < levels; i++)
          if (i != 19 || gate) i: LevelRecord(stars: stars),
      },
    );

    test('open with the Gate and 24 stars', () {
      expect(WorldRules.isOpen(GameProgress(), 0), isTrue);
      expect(WorldRules.isOpen(progress(), 1), isTrue);
      expect(WorldRules.isOpen(progress(stars: 1), 1), isFalse, reason: 'only 20 stars');
      expect(WorldRules.isOpen(progress(gate: false), 1), isFalse, reason: 'no Gate');
      final exact = progress(stars: 1);
      for (var i = 0; i < 4; i++) {
        exact.levels[i] = LevelRecord(stars: 2);
      }
      expect(WorldRules.isOpen(exact, 1), isTrue, reason: 'exactly 24');
      expect(WorldRules.isOpen(progress(), 2), isFalse);
    });

    test('levels open one after another', () {
      final g = progress(levels: 5);
      expect([for (var i = 0; i < 8; i++) WorldRules.levelOpen(g, i)].where((o) => o), hasLength(6));
      expect(WorldRules.nextLevel(g), 5);
      expect(WorldRules.levelOpen(progress(), 20), isTrue);
      expect(WorldRules.nextLevel(progress(stars: 1)), 0, reason: 'more stars are needed first');
    });

    test('Endless waits for World 3 and Hard Mode for all Gates', () {
      final g = GameProgress(levels: {for (var i = 0; i < 59; i++) i: LevelRecord(stars: 3)});
      expect(WorldRules.endlessOpen(g), isFalse);
      g.levels[59] = LevelRecord(stars: 1);
      expect(WorldRules.endlessOpen(g), isTrue);
      expect(WorldRules.hardOpen(g), isFalse);
      for (var i = 60; i < 200; i++) {
        g.levels[i] = LevelRecord(stars: 2);
      }
      expect(WorldRules.hardOpen(g), isTrue);
      expect(WorldRules.isOpen(g, 0, mode: LevelMode.hard), isTrue);
      expect(WorldRules.isOpen(g, 1, mode: LevelMode.hard), isFalse);
      expect(WorldRules.isOpen(GameProgress(), 0, mode: LevelMode.hard), isFalse);
    });

    test('mastery', () {
      for (final (stars, want) in [
        (0, Mastery.none), (99, Mastery.none), (100, Mastery.bronze), (249, Mastery.bronze), (250, Mastery.silver), //
        (400, Mastery.gold),
        (519, Mastery.gold),
        (520, Mastery.platinum),
        (599, Mastery.platinum),
        (600, Mastery.diamond),
      ]) {
        expect(Mastery.forStars(stars), want, reason: '$stars stars');
      }
    });

    test('every category names ten different Worlds', () {
      for (final c in GameCategory.values.where((c) => c.index < 4)) {
        expect({for (var w = 0; w < kLevelWorlds; w++) WorldThemes.of(c, w).name}, hasLength(kLevelWorlds));
      }
    });
  });

  group('modifiers', () {
    final pool = LevelModifier.values.where((m) => !LevelModifier.gentle.contains(m)).toList();

    test('are stable, start in World 4 and never clash', () {
      final used = <LevelModifier>{};
      for (var i = 0; i < kDepthLevels; i++) {
        final seed = 1000 + i * 77;
        final a = ModifierPicker.forLevel(pool, i, seed);
        expect(ModifierPicker.forLevel(pool, i, seed), a);
        expect(a.length, lessThanOrEqualTo(2));
        if (i < 60 || isBreatherLevel(i)) expect(a, isEmpty);
        if (i >= 60 && isGateLevel(i)) expect(a, hasLength(2));
        if (a.length == 2) expect(a.first.fits(a.last), isTrue);
        used.addAll(a);
      }
      expect(used, pool.toSet());
    });

    test('Hard Mode always has two', () {
      for (var i = 0; i < 200; i++) {
        expect(ModifierPicker.draw(LevelModifier.gentle, i * 31, 2), hasLength(2));
      }
    });
  });

  test('levels of every mode have their own steady seed', () {
    for (final g in gameRegistry.where((g) => g.hasWorlds)) {
      final seeds = <int>{};
      for (var i = 0; i < kDepthLevels; i++) {
        final n = LevelConfig.world(g, i);
        final h = LevelConfig.world(g, i, hard: true);
        expect(LevelConfig.world(g, i).seed, n.seed);
        seeds.addAll([n.seed, h.seed]);
      }
      expect(seeds.length, greaterThan(395), reason: g.id);
      final day = LevelConfig.daily(g, 20261222);
      final again = LevelConfig.daily(g, 20261222);
      expect((day.seed, day.difficulty), (again.seed, again.difficulty));
      expect(day.modifiers, again.modifiers);
      expect(LevelConfig.daily(g, 20261223).seed, isNot(day.seed));
    }
  });

  test('result modifiers', () {
    LevelConfig c(LevelModifier m) => LevelConfig(levelIndex: 70, seed: 1, difficulty: 0.4, modifiers: [m]);
    LevelResult r(int stars, {int seconds = 30}) => LevelResult(
      completed: true,
      stars: stars,
      score: 100,
      time: Duration(seconds: seconds),
    );
    expect([for (var s = 0; s <= 3; s++) adjustResult(c(LevelModifier.sharp), r(s)).stars], [0, 1, 1, 3]);
    expect(adjustResult(c(LevelModifier.bonus), r(2)).score, 400);
    expect(adjustResult(c(LevelModifier.bonus), r(2, seconds: 500)).score, 100);
    expect(adjustResult(c(LevelModifier.bonus), r(0)).score, 100);
  });

  test('addresses carry the mode', () {
    expect(playPath('slide_15', 4), '/play/slide_15/4');
    expect(playPath('slide_15', 4, mode: LevelMode.hard), '/play/slide_15/4?mode=h');
    expect(modeFromCode('h'), LevelMode.hard);
    expect([modeFromCode(null), modeFromCode('zz'), modeFromCode('e')], everyElement(LevelMode.normal));
  });
}
