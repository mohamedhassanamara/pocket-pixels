import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/breath_orb/breath_orb_game.dart';
import 'package:pocket_pixels/games/breath_orb/breath_orb_logic.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import '../helpers/game_harness.dart';

BreathMission _m(int i) => BreathOrbGenerator.generate(LevelConfig.forLevel('breath_orb', i));

void main() {
  test('patterns have the right timings', () {
    expect(BreathPattern.box.cycleSeconds, 16);
    expect(BreathPattern.relax.cycleSeconds, 19);
    expect(BreathPattern.coherent.cycleSeconds, 10);
  });

  test('missions begin with the classics, stay under 5 minutes and get longer', () {
    expect([for (var l = 0; l < 3; l++) _m(l).pattern], BreathPattern.all);
    for (var l = 0; l < 30; l++) {
      expect(_m(l).cycles, greaterThanOrEqualTo(2));
      expect(_m(l).totalSeconds + BreathOrbGenerator.leadIn, lessThan(300), reason: 'level $l');
    }
    expect(_m(29).totalSeconds, greaterThan(_m(2).totalSeconds * 2));
  });

  test('gentle rhythms never ask for more than is comfortable', () {
    for (final p in BreathPattern.gentle) {
      expect(p.cycleSeconds, lessThanOrEqualTo(20), reason: p.name);
    }
    expect(BreathPattern.gentle.length, greaterThan(180));
    expect(BreathPattern.of(4, 4, 4, 4), same(BreathPattern.box));
    expect(BreathPattern.of(4, 0, 6, 0).name, '4-6');
  });

  test('session walks through phases and counts cycles', () {
    final s = BreathSession(const BreathMission(BreathPattern.box, 2));
    expect(s.phase, isNull);
    expect(s.countdown, 3);
    expect(s.update(3.01), isTrue);
    expect(s.phase, BreathPhase.inhale);
    expect(s.size, lessThan(0.1));
    s.update(2);
    expect(s.size, closeTo(0.5, 0.05));
    expect(s.update(2.5), isTrue);
    expect(s.phase, BreathPhase.hold);
    expect(s.size, 1);
    s.update(4);
    expect(s.phase, BreathPhase.exhale);
    s.update(4);
    expect(s.phase, BreathPhase.rest);
    expect(s.size, 0);
    s.update(4);
    expect(s.cyclesDone, 1);
    expect(s.done, isFalse);
    s.update(16);
    expect(s.done, isTrue);
    expect(s.cyclesDone, 2);
    expect(s.progress, 1);
  });

  test('stars are always 3', () {
    expect(BreathOrbGenerator.stars(), 3);
    expect(BreathOrbGenerator.score(5), 50);
  });

  testWidgets('level 1 runs a few seconds without errors', (tester) async {
    await pumpGame(tester, const BreathOrbGame());
    await skipNote(tester);
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('INHALE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
