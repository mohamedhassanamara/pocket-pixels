import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_game.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import '../helpers/game_harness.dart';

BubblePopLevel _level(int i) => BubblePopGenerator.generate(LevelConfig.forLevel('bubble_pop', i));

/// Plays a level by popping every target as soon as it appears.
int _simulate(BubbleField f, {double maxSeconds = 300}) {
  var t = 0.0;
  while (!f.done && t < maxSeconds) {
    f.update(1 / 30);
    t += 1 / 30;
    for (final b in f.pool) {
      if (b.state == Bubble.alive && b.target && b.y < 250) f.tap(b.x, b.y);
    }
  }
  return t.round();
}

void main() {
  test('all 30 levels are valid, finishable quickly, and ramp up', () {
    var lastTargets = 0;
    for (var l = 0; l < 30; l++) {
      final level = _level(l);
      expect(level.targetCount, greaterThanOrEqualTo(lastTargets));
      lastTargets = level.targetCount;
      expect(level.colors.toSet().length, level.colors.length);
      expect(level.glyphs.toSet().length, level.glyphs.length);
      if (level.byGlyph) {
        expect(level.glyphs, contains(level.target));
        expect(level.glyphs.length, greaterThanOrEqualTo(2));
      } else {
        expect(level.colors, contains(level.target));
        expect(level.colors.length, greaterThanOrEqualTo(2));
      }
      final seconds = _simulate(BubbleField(level));
      expect(seconds, lessThan(180), reason: 'level $l took $seconds s');
    }
    expect(_level(0).byGlyph, isFalse);
    expect(_level(29).byGlyph, isTrue);
    expect(_level(29).spawnEvery, lessThan(_level(0).spawnEvery));
  });

  test('generation is deterministic per seed', () {
    final a = _level(11);
    final b = _level(11);
    expect(a.colors, b.colors);
    expect(a.target, b.target);
  });

  test('wrong pops are harmless and targets count', () {
    final f = BubbleField(_level(3));
    var guard = 0;
    while (f.pool.where((b) => b.state == Bubble.alive).length < 6 && guard++ < 1000) {
      f.update(0.1);
    }
    final other = f.pool.firstWhere((b) => b.state == Bubble.alive && !b.target, orElse: Bubble.new);
    if (other.state == Bubble.alive) {
      expect(f.tap(other.x, other.y), PopOutcome.other);
      expect(f.targetsPopped, 0);
    }
    final target = f.pool.firstWhere((b) => b.state == Bubble.alive && b.target);
    expect(f.tap(target.x, target.y), PopOutcome.target);
    expect(f.targetsPopped, 1);
    expect(f.tap(-50, -50), PopOutcome.miss);
  });

  test('endless runs until 5 minutes and every bubble counts', () {
    final f = BubbleField(BubblePopGenerator.generate(LevelConfig.endless(seed: 7)));
    for (var i = 0; i < 100; i++) {
      f.update(0.05);
    }
    expect(f.pool.where((b) => b.state == Bubble.alive).every((b) => b.target), isTrue);
    expect(f.done, isFalse);
    f.time = BubblePopGenerator.endlessSeconds;
    expect(f.done, isTrue);
  });

  test('stars are always 3', () {
    expect(BubblePopGenerator.stars(), 3);
    expect(BubblePopGenerator.score(targets: 5, others: 2), 54);
  });

  for (final level in [0, 20, LevelConfig.endlessIndex]) {
    testWidgets('level $level runs and accepts taps', (tester) async {
      await pumpGame(tester, const BubblePopGame(), level: level);
      await skipNote(tester);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final center = tester.getCenter(find.byType(PixelViewport));
      await tester.tapAt(center);
      await tester.pump(const Duration(milliseconds: 16));
      if (level == LevelConfig.endlessIndex) {
        await tester.tap(find.text('DONE'));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('tapping bubbles on screen counts down the target', (tester) async {
    await pumpGame(tester, const BubblePopGame());
    await skipNote(tester);
    expect(find.text('POP 6'), findsOneWidget);
    for (var i = 0; i < 300; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final area = tester.getRect(find.byType(PixelViewport));
    for (var y = area.top + 40; y < area.bottom; y += 30) {
      for (var x = area.left + 20; x < area.right; x += 30) {
        await tester.tapAt(Offset(x, y));
      }
    }
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('POP 6'), findsNothing);
  });
}
