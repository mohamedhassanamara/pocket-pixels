import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/n_back_blocks/n_back_blocks_game.dart';
import 'package:pocket_pixels/games/n_back_blocks/n_back_blocks_logic.dart';

import '../helpers/game_harness.dart';

NBackLevel _gen(int l) => NBackGenerator.generate(LevelConfig.forLevel('n_back_blocks', l));

/// Ticks until the next step starts (or the run ends).
void _nextStep(NBackLogic l) {
  for (var i = 0; i < 1000; i++) {
    final e = l.tick(0.02);
    if (e != NBackEvent.none) return;
  }
}

void main() {
  test('every level hits the match ratio and stays short', () {
    for (var l = 0; l < 30; l++) {
      final level = _gen(l);
      expect(level.n, l < 10 ? 1 : (l < 20 ? 2 : 3));
      expect(level.positions.every((p) => p >= 0 && p < 9), isTrue);
      final ratio = level.matchCount / level.scoredSteps;
      expect(level.matchCount, greaterThanOrEqualTo(NBackGenerator.minMatches));
      expect(ratio, inInclusiveRange(0.25, 0.35), reason: 'level $l');
      expect(level.length * level.interval, lessThan(120));
    }
  });

  test('difficulty rises within each band', () {
    for (final band in [0, 10, 20]) {
      final first = _gen(band);
      final last = _gen(band + 9);
      expect(last.scoredSteps, greaterThan(first.scoredSteps));
      expect(last.interval, lessThan(first.interval));
    }
  });

  test('deterministic per seed', () {
    expect(_gen(14).positions, _gen(14).positions);
  });

  test('perfect play scores 100 %, judging covers every scored step', () {
    final level = _gen(22);
    final logic = NBackLogic(level);
    while (!logic.finished) {
      _nextStep(logic);
      if (!logic.finished && level.isMatch(logic.step)) expect(logic.press(), NBackPress.hit);
    }
    expect(logic.judged, level.scoredSteps);
    expect(logic.hits, level.matchCount);
    expect(logic.accuracy, 100);
  });

  test('misses, false alarms and ignored presses', () {
    const level = NBackLevel(n: 1, positions: [0, 0, 1, 2, 2], interval: 1);
    final logic = NBackLogic(level);
    _nextStep(logic); // step 0
    expect(logic.press(), NBackPress.ignored); // nothing to compare yet
    _nextStep(logic); // step 1: match, let it pass
    _nextStep(logic); // step 2: no match
    expect(logic.misses, 1);
    expect(logic.lastWasMiss, isTrue);
    expect(logic.press(), NBackPress.falseAlarm);
    expect(logic.press(), NBackPress.ignored);
    _nextStep(logic); // step 3: no match, stay quiet
    _nextStep(logic); // step 4: match
    expect(logic.press(), NBackPress.hit);
    _nextStep(logic);
    expect(logic.finished, isTrue);
    expect(logic.correctRejections, 1);
    expect(logic.accuracy, 50);
  });

  test('stars by accuracy and pre-level note mentions N', () {
    expect(NBackLogic.stars(100), 3);
    expect(NBackLogic.stars(80), 2);
    expect(NBackLogic.stars(60), 1);
    expect(NBackLogic.stars(59), 0);
    const game = NBackBlocksGame();
    expect(game.preLevelNote(LevelConfig.forLevel(game.id, 0)), contains('1-BACK'));
    expect(game.preLevelNote(LevelConfig.forLevel(game.id, 25)), contains('3-BACK'));
  });

  testWidgets('level runs and MATCH can be tapped', (tester) async {
    await pumpGame(tester, const NBackBlocksGame());
    await skipNote(tester);
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.tap(find.text('MATCH'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(tester.takeException(), isNull);
  });
}
