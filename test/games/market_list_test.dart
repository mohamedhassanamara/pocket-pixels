import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/market_list/market_list_game.dart';
import 'package:pocket_pixels/games/market_list/market_list_logic.dart';
import 'package:pocket_pixels/games/market_list/market_list_sprites.dart';

import '../helpers/game_harness.dart';

MarketLevel _gen(int l) => MarketGenerator.generate(LevelConfig.forLevel('market_list', l), foodCount: Foods.count);

void main() {
  test('food sprites are 10x10, valid and distinct', () {
    expect(Foods.count, greaterThanOrEqualTo(16));
    expect(Foods.names.length, Foods.count);
    final valid = RegExp(r'^[0-9a-f.]{10}$');
    for (final (i, s) in Foods.sprites.indexed) {
      expect(s.length, 10, reason: Foods.names[i]);
      expect(s.every(valid.hasMatch), isTrue, reason: Foods.names[i]);
    }
    expect(Foods.sprites.map((s) => s.join()).toSet().length, Foods.count);
  });

  test('every list item is on the shelf, shelf ids distinct, difficulty rises', () {
    var lastLen = 0;
    var lastShelf = 0;
    for (var l = 0; l < 30; l++) {
      final level = _gen(l);
      expect(level.shelf.toSet().length, level.shelf.length);
      expect(level.shelf.length, level.cols * level.rows);
      expect(level.shelf.toSet().containsAll(level.list), isTrue);
      expect(level.list.toSet().length, level.list.length);
      expect(level.shelf.length - level.list.length, greaterThanOrEqualTo(4)); // decoys
      expect(level.list.length, greaterThanOrEqualTo(lastLen));
      expect(level.shelf.length, greaterThanOrEqualTo(lastShelf - 1));
      if (l < MarketGenerator.orderedFrom) expect(level.ordered, isFalse);
      lastLen = level.list.length;
      lastShelf = level.shelf.length;
    }
    expect(_gen(0).list.length, 3);
    expect(_gen(29).list.length, 8);
  });

  test('deterministic per seed', () {
    expect(_gen(11).shelf, _gen(11).shelf);
    expect(_gen(11).list, _gen(11).list);
  });

  test('unordered picking: correct, decoy, clear', () {
    final logic = MarketLogic(
      const MarketLevel(list: [3, 5], shelf: [1, 3, 5, 7], cols: 2, ordered: false, memoTime: 5),
    );
    expect(logic.pick(1), PickOutcome.ignored); // still memorising
    expect(logic.ready(), isFalse); // too early
    logic.tick(1.2);
    expect(logic.ready(), isTrue);
    expect(logic.pick(2), PickOutcome.correct);
    expect(logic.pick(2), PickOutcome.ignored);
    expect(logic.pick(0), PickOutcome.wrong);
    expect(logic.pick(0), PickOutcome.ignored);
    expect(logic.pick(1), PickOutcome.cleared);
    expect(logic.mistakes, 1);
  });

  test('ordered picking and failing after three mistakes', () {
    final logic = MarketLogic(const MarketLevel(list: [3, 5], shelf: [1, 3, 5, 7], cols: 2, ordered: true, memoTime: 1))
      ..tick(2);
    expect(logic.phase, MarketPhase.pick);
    expect(logic.pick(2), PickOutcome.outOfOrder);
    expect(logic.pick(1), PickOutcome.correct);
    expect(logic.pick(0), PickOutcome.wrong);
    expect(logic.pick(3), PickOutcome.failed);
    expect(logic.phase, MarketPhase.failed);
  });

  test('stars by mistakes', () {
    expect(MarketLogic.stars(0), 3);
    expect(MarketLogic.stars(1), 2);
    expect(MarketLogic.stars(2), 1);
  });

  testWidgets('level runs, skip memorise, tap shelf', (tester) async {
    await pumpGame(tester, const MarketListGame());
    await skipNote(tester);
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.tap(find.text('GOT IT'));
    await tester.pump();
    await tester.tapAt(const Offset(180, 500));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(tester.takeException(), isNull);
  });
}
