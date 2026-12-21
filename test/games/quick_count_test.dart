import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_game.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_logic.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_view.dart';

import '../helpers/game_harness.dart';

CountLevel levelOf(int i) => QuickCountGenerator.generate(LevelConfig.forLevel('quick_count', i));

void main() {
  test('every round has one right answer among four numbers', () {
    for (var i = 0; i < 30; i++) {
      for (final r in levelOf(i).rounds) {
        expect(r.choices.toSet(), hasLength(4));
        expect(r.choices.where((c) => c == r.answer), hasLength(1), reason: 'level ${i + 1}');
        expect(r.answer, inInclusiveRange(2, 11));
        expect(r.choices.first, greaterThanOrEqualTo(0));
      }
    }
  });

  test('crowds grow, flashes shorten and look-alikes join later', () {
    double crowd(int i) => levelOf(i).rounds.map((r) => r.crowd).reduce((a, b) => a + b) / levelOf(i).rounds.length;
    int alike(int i) =>
        levelOf(i).rounds.fold(0, (a, r) => a + r.cells.where((c) => c == lookAlikeOf(r.target)).length);
    expect(crowd(29), greaterThan(crowd(0) * 2.4));
    expect(levelOf(29).flash, lessThan(levelOf(0).flash / 2));
    for (var i = 0; i < 8; i++) {
      expect(alike(i), 0);
    }
    expect(alike(29), greaterThan(8));
  });

  test('the right answer is not always on the same button', () {
    final spots = <int>{
      for (var i = 0; i < 30; i++)
        for (final r in levelOf(i).rounds) r.choices.indexOf(r.answer),
    };
    expect(spots, {0, 1, 2, 3});
  });

  test('stars follow right answers and near misses', () {
    int starsWith(int Function(CountRound) pick) {
      final g = QuickCount(levelOf(0));
      for (var i = 0; i < 6000 && g.phase != CountPhase.done; i++) {
        g.update(1 / 60);
        if (g.phase == CountPhase.answer) g.answer(pick(g.round));
      }
      expect(g.phase, CountPhase.done);
      return g.stars;
    }

    expect(starsWith((r) => r.answer), 3);
    expect(starsWith((r) => r.answer + 1), 1);
    expect(starsWith((r) => r.answer + 3), 0);
  });

  testWidgets('level 1 can be played to the end', (tester) async {
    await pumpGame(tester, const QuickCountGame());
    await tester.pump(const Duration(milliseconds: 33));
    final view = tester.state<QuickCountViewState>(find.byType(QuickCountView));
    for (var i = 0; i < 1500 && find.text('LEVEL CLEAR!').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 33));
      if (view.mounted && view.game.phase == CountPhase.answer) {
        await tester.tap(find.byKey(ValueKey('count_${view.game.round.answer}')));
      }
    }
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
