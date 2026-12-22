import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_game.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_logic.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_sprites.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_view.dart';

import '../helpers/game_harness.dart';

KoiPondLevel _level(int i) => KoiPondGenerator.generate(LevelConfig.forLevel('koi_pond', i));

/// Leads one koi after the other home, dropping one pellet at a time.
double feedHome(KoiPond pond) {
  while (!pond.done && pond.time < 400) {
    if (pond.food.every((f) => !f.active)) {
      final k = pond.koi.firstWhere((k) => !k.home);
      final lily = pond.level.lilies[k.color];
      final d = lily.distanceTo(k.x, k.y);
      final step = math.min(d, pond.level.notice * 0.6);
      pond.tap(k.x + (lily.x - k.x) / d * step, k.y + (lily.y - k.y) / d * step);
    }
    pond.update(1 / 30);
  }
  return pond.time;
}

void main() {
  test('all 30 levels are well laid out and get harder', () {
    for (var l = 0; l < 30; l++) {
      final level = _level(l);
      expect(level.koiStarts.length, KoiPondGenerator.koiFor(l));
      expect(level.lilies.length, level.koiStarts.length);
      expect(level.rocks.length, KoiPondGenerator.rocksFor(l));
      expect(level.lilies.length, lessThanOrEqualTo(kKoiColors.length));
      final things = [...level.lilies, ...level.rocks];
      for (final (i, a) in things.indexed) {
        for (final b in things.skip(i + 1)) {
          expect(a.distanceTo(b.x, b.y), greaterThanOrEqualTo(44));
        }
      }
      for (final (i, s) in level.koiStarts.indexed) {
        expect(level.lilies[i].distanceTo(s.x, s.y), greaterThanOrEqualTo(79));
      }
      if (l > 0) {
        expect(level.koiStarts.length, greaterThanOrEqualTo(_level(l - 1).koiStarts.length));
        expect(level.notice, lessThan(_level(l - 1).notice));
      }
    }
  });

  test('a simple bot brings every koi home well under 5 minutes', () {
    var longest = 0.0;
    for (var l = 0; l < 30; l++) {
      final pond = KoiPond(_level(l));
      final seconds = feedHome(pond);
      expect(pond.done, isTrue, reason: 'level $l');
      expect(seconds, lessThan(150), reason: 'level $l');
      expect(pond.bloom.every((b) => b == 3), isTrue);
      longest = math.max(longest, seconds);
    }
    printOnFailure('longest bot run $longest s');
  });

  test('levels do not finish by themselves', () {
    for (final l in [0, 10, 29]) {
      final pond = KoiPond(_level(l));
      for (var i = 0; i < 300; i++) {
        pond.update(0.1);
      }
      expect(pond.done, isFalse, reason: 'level $l');
    }
  });

  test('generation is deterministic per seed', () {
    final a = _level(17);
    final b = _level(17);
    expect([for (final s in a.lilies) (s.x, s.y)], [for (final s in b.lilies) (s.x, s.y)]);
    expect([for (final s in a.koiStarts) (s.x, s.y)], [for (final s in b.koiStarts) (s.x, s.y)]);
  });

  test('only a lily of its own colour is home, and koi stay in the water', () {
    const level = KoiPondLevel(
      koiStarts: [PondSpot(60, 100), PondSpot(150, 280)],
      lilies: [PondSpot(60, 260), PondSpot(60, 110)],
      rocks: [],
      notice: 70,
      seed: 1,
    );
    final pond = KoiPond(level);
    for (var i = 0; i < 60; i++) {
      pond.update(0.05);
    }
    expect(pond.koi.first.home, isFalse);
    for (var i = 0; i < 4000; i++) {
      pond.update(0.05);
      for (final k in pond.koi) {
        expect(k.x, inInclusiveRange(0, kPondWidth));
        expect(k.y, inInclusiveRange(kPondTop, kPondBottom));
      }
    }
  });

  test('food off rocks, header taps ignored, oldest pellet replaced', () {
    const level = KoiPondLevel(
      koiStarts: [PondSpot(20, 300)],
      lilies: [PondSpot(160, 60)],
      rocks: [PondSpot(90, 160)],
      notice: 10,
      seed: 1,
    );
    final pond = KoiPond(level);
    expect(pond.tap(50, 10), isFalse);
    expect(pond.tap(90, 160), isTrue);
    expect(level.rocks.first.distanceTo(pond.food.first.x, pond.food.first.y), greaterThan(KoiPond.rockRadius));
    for (var i = 0; i < 8; i++) {
      pond
        ..update(0.1)
        ..tap(100.0 + i, 60);
    }
    expect(pond.food.every((f) => f.active && f.y == 60), isTrue);
  });

  test('the free pond blooms on every snack and closes itself after 5 minutes', () {
    final pond = KoiPond(KoiPondGenerator.generate(LevelConfig.endless(seed: 5)));
    for (var i = 0; i < 600 && pond.fed < 3; i++) {
      if (pond.food.every((f) => !f.active)) pond.tap(pond.koi.first.x + 20, pond.koi.first.y);
      pond.update(0.05);
    }
    expect(pond.fed, 3);
    expect(pond.bloom.reduce((a, b) => a + b), 3);
    expect(pond.done, isFalse);
    pond.time = KoiPondGenerator.endlessSeconds;
    expect(pond.done, isTrue);
  });

  test('stars are always 3 and sprites are rectangular', () {
    expect(KoiPondGenerator.stars(), 3);
    for (final s in [
      ...pondStaticSprites,
      for (final c in kKoiColors) ...[
        ...KoiSprites.of(c).flower,
        for (var d = 0; d < 8; d++) ...[KoiSprites.of(c).facing(d, 0), KoiSprites.of(c).facing(d, 1)],
      ],
    ]) {
      expect(s.every((r) => r.length == s.first.length), isTrue, reason: s.join('\n'));
      expect(s.join().contains(RegExp('[xy]')), isFalse);
    }
    expect(kKoiSymbols.toSet().length, kKoiColors.length);
  });

  testWidgets('level 1 can be finished on screen', (tester) async {
    await pumpGame(tester, const KoiPondGame(), shapeMode: true);
    await skipNote(tester);
    expect(find.text('HOME 0/2'), findsOneWidget);
    final view = tester.getRect(find.byType(KoiPondView));
    // The screen runs the same simulation, so a twin tells us where to tap.
    final twin = KoiPond(_level(0));
    var last = 0;
    for (var i = 0; i < 6000 && twin.homeCount == 0; i++) {
      if (i - last > 40 && twin.food.every((f) => !f.active)) {
        last = i;
        final k = twin.koi.first;
        final lily = twin.level.lilies.first;
        final d = lily.distanceTo(k.x, k.y);
        final x = (k.x + (lily.x - k.x) / d * math.min(d, 45)).roundToDouble();
        final y = (k.y + (lily.y - k.y) / d * math.min(d, 45)).roundToDouble();
        twin.tap(x, y);
        await tester.tapAt(view.topLeft + Offset(x, y) * (view.width / 180));
      }
      await tester.pump(const Duration(milliseconds: 40));
      twin.update(0.04);
    }
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.text('HOME 0/2'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the free pond ends with DONE', (tester) async {
    await pumpGame(tester, const KoiPondGame(), level: LevelConfig.endlessIndex);
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tapAt(tester.getCenter(find.byType(PixelViewport)));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.tap(find.text('DONE'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });
}
