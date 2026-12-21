import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_game.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_logic.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_shapes.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_view.dart';

import '../helpers/game_harness.dart';

LanternSky skyOf(int level) => LanternSky(LanternLevel.of(LevelConfig.forLevel('lantern_drift', level)));

/// Brushes lanterns towards free stars a few times a second, like a relaxed
/// player. Returns the seconds needed.
double play(LanternSky sky) {
  var t = 0.0;
  var frame = 0;
  while (!sky.complete && t < 400) {
    if (frame % 90 == 0) {
      final free = sky.spots.where((s) => !s.lit).toList();
      sky.release(free[(frame ~/ 90) % free.length].x);
    }
    if (frame % 12 == 0) {
      for (final l in sky.lanterns.where((l) => l.spot == null)) {
        final free = sky.spots.where((s) => !s.lit && s.y < l.y + 20).toList();
        if (free.isEmpty) continue;
        final s = free.reduce(
          (a, b) => (a.x - l.x).abs() + (a.y - l.y).abs() < (b.x - l.x).abs() + (b.y - l.y).abs() ? a : b,
        );
        sky.breeze(l.x, l.y, ((s.x - l.x) / 8).clamp(-3, 3), math.max(0, (s.y - l.y) / 8).clamp(0, 2).toDouble());
      }
    }
    sky.update(1 / 60);
    t += 1 / 60;
    frame++;
  }
  return t;
}

void main() {
  test('30 different constellations that grow and fit the sky', () {
    expect(kSkyShapes, hasLength(30));
    expect(kSkyShapes.map((s) => s.name).toSet(), hasLength(30));
    var before = 0;
    for (var i = 0; i < 30; i++) {
      final s = kSkyShapes[i];
      expect(s.points.length, greaterThanOrEqualTo(before), reason: s.name);
      before = s.points.length;
      expect(s.lines.expand((l) => l).every((p) => p < s.points.length), isTrue, reason: s.name);
      final sky = skyOf(i);
      for (final a in sky.spots) {
        expect(a.x, inInclusiveRange(12, 168));
        expect(a.y, inInclusiveRange(kSkyTop + 10, kSkyBottom - 20));
        for (final b in sky.spots) {
          if (a != b) {
            expect(math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2)), greaterThan(16), reason: s.name);
          }
        }
      }
    }
    expect(kSkyShapes.first.points, hasLength(3));
    expect(kSkyShapes.last.points, hasLength(10));
  });

  test('a relaxed player completes every sky in under five minutes', () {
    for (var i = 0; i < 30; i++) {
      final sky = skyOf(i);
      final t = play(sky);
      expect(sky.complete, isTrue, reason: 'level ${i + 1}');
      expect(t, lessThan(240), reason: 'level ${i + 1}');
    }
  });

  test('a lost lantern costs nothing', () {
    final sky = skyOf(0);
    expect(sky.release(2), isTrue);
    for (var i = 0; i < 60 * 30; i++) {
      sky.update(1 / 60);
    }
    expect(sky.lanterns, isEmpty);
    expect(sky.release(90), isTrue);
  });

  testWidgets('level 1 can be finished on screen', (tester) async {
    await pumpGame(tester, const LanternDriftGame());
    await tester.pump(const Duration(milliseconds: 33));
    expect(find.text('STARS 0/3'), findsOneWidget);
    final view = tester.state<LanternDriftViewState>(find.byType(LanternDriftView));
    final box = tester.getRect(find.byType(LanternDriftView));
    await tester.tapAt(box.topLeft + const Offset(90, 250) * (box.width / 180));
    await tester.pump(const Duration(milliseconds: 33));
    expect(view.sky.released, 1);
    play(view.sky);
    for (final s in view.sky.spots.skip(1)) {
      s.lit = true;
    }
    view.sky.spots.first.lit = false;
    view.sky.lanterns.clear();
    view.sky.lanterns.add(Lantern(view.sky.spots.first.x, view.sky.spots.first.y + 4, 0));
    for (var i = 0; i < 130; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the free sky ends with DONE', (tester) async {
    await pumpGame(tester, const LanternDriftGame(), level: LevelConfig.endlessIndex);
    await tester.pump(const Duration(milliseconds: 33));
    await tester.tapAt(tester.getCenter(find.byType(LanternDriftView)));
    await tester.pump(const Duration(milliseconds: 33));
    expect(find.text('LANTERNS 1'), findsOneWidget);
    await tester.tap(find.text('DONE'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });
}
