import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_game.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_logic.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_view.dart';

import '../helpers/game_harness.dart';

GemLevel levelOf(int i) => GemSwapGenerator.generate(LevelConfig.forLevel('gem_swap', i));

/// The same level with other gems falling in.
GemLevel reseeded(GemLevel l, int seed) => GemLevel(
  board: l.board,
  ice: l.ice,
  kinds: l.kinds,
  moves: l.moves,
  colors: l.colors,
  acorns: l.acorns,
  seed: seed,
);

/// A sensible, not brilliant player: takes the swap that helps the goal most
/// now and with one more swap, without knowing what falls in from above.
(int, int) bestMove(GemBoard g) {
  final wanted = {
    for (final e in g.left.entries)
      if (e.value > 0) e.key,
  };
  return _best(g.kinds, g.ice, wanted, 2)!.$1;
}

((int, int), double)? _best(List<int> k, List<bool> ice, Set<int> wanted, int depth) {
  (int, int)? best;
  var bestValue = -1.0;
  for (final (a, b) in GemRules.moves(k)) {
    final after = List.of(k)
      ..[a] = k[b]
      ..[b] = k[a];
    final hit = [
      for (var i = 0; i < 64; i++)
        if (GemRules.matchAt(after, i)) i,
    ];
    final iceAfter = List.of(ice);
    var v = 0.0;
    for (final i in hit) {
      v += wanted.contains(after[i]) ? 1.2 : 0.1;
      if (ice[i]) v += 3;
      iceAfter[i] = false;
    }
    for (final i in hit) {
      after[i] = -1;
    }
    for (var x = 0; x < 8; x++) {
      var to = 7;
      for (var y = 7; y >= 0; y--) {
        final c = after[y * 8 + x];
        if (c < 0) continue;
        if (c == Gem.acornKind) v += (to - y) * 2.5;
        after[y * 8 + x] = -1;
        after[to * 8 + x] = c;
        to--;
      }
    }
    if (depth > 1) v += 0.8 * (_best(after, iceAfter, wanted, depth - 1)?.$2 ?? 0);
    if (v > bestValue) {
      bestValue = v;
      best = (a, b);
    }
  }
  return best == null ? null : (best, bestValue);
}

GemBoard play(GemLevel level) {
  final g = GemBoard(level);
  for (var i = 0; i < 200000 && g.phase != GemPhase.won && g.phase != GemPhase.lost; i++) {
    if (g.phase == GemPhase.idle) {
      final (a, b) = bestMove(g);
      g.swap(a, b);
    }
    g.update(0.2);
  }
  return g;
}

/// Plays every [parts]th of the 200 levels and 50 hard ones, starting at
/// [part], 16 times each, and expects most tries to win.
void expectWinnable(int part, int parts) {
  const game = GemSwapGame();
  const tries = 16;
  final bad = <String>[];
  final early = <double>[];
  final late = <double>[];
  for (var i = part; i < 250; i += parts) {
    final config = i < 200 ? LevelConfig.world(game, i) : LevelConfig.world(game, (i - 200) * 4 + i % 4, hard: true);
    final level = GemSwapGenerator.generate(config);
    var won = 0;
    for (var s = 0; s < tries; s++) {
      if (play(reseeded(level, s + 1)).phase == GemPhase.won) won++;
    }
    final rate = won / tries;
    (config.difficulty < 0.5 ? early : late).add(rate);
    if (rate < 0.3) bad.add('level ${i + 1}: ${(rate * 100).round()}% in ${level.moves} moves');
  }
  double mean(List<double> v) => v.reduce((a, b) => a + b) / v.length;
  expect(bad, isEmpty);
  expect(mean(early), greaterThan(0.85));
  expect(mean(late), inInclusiveRange(0.65, 0.95));
}

void main() {
  test('start boards rest, have a move and a goal', () {
    for (var i = 0; i < 30; i++) {
      final l = levelOf(i);
      for (var c = 0; c < l.board.length; c++) {
        expect(GemRules.matchAt(l.board, c), isFalse, reason: 'level ${i + 1}');
      }
      expect(GemRules.moves(List.of(l.board)), isNotEmpty);
      expect(l.board.where((k) => k == Gem.acornKind).length, l.acorns);
      expect(l.colors.length + l.iceCount + l.acorns, greaterThan(0));
      expect(levelOf(i).board, l.board);
    }
  });

  test('boards always come to rest full, without matches', () {
    final g = GemBoard(levelOf(20));
    for (var m = 0; m < 12 && g.phase == GemPhase.idle; m++) {
      final (a, b) = bestMove(g);
      g.swap(a, b);
      while (g.phase != GemPhase.idle && g.phase != GemPhase.won && g.phase != GemPhase.lost) {
        g.update(1 / 30);
      }
      expect(g.cells.every((c) => c != null), isTrue);
      final k = g.kinds;
      expect([
        for (var i = 0; i < 64; i++)
          if (GemRules.matchAt(k, i)) i,
      ], isEmpty);
    }
  });

  test('a useless swap goes back and costs nothing', () {
    final l = levelOf(0);
    final good = GemRules.moves(List.of(l.board)).toSet();
    final g = GemBoard(l);
    final before = g.kinds;
    final bad = [
      for (var i = 0; i < 64; i++)
        if (i % 8 < 7 && !good.contains((i, i + 1)) && l.board[i] != l.board[i + 1]) i,
    ].first;
    g.swap(bad, bad + 1);
    var events = <GemEvent>{};
    for (var i = 0; i < 60; i++) {
      events.add(g.update(1 / 30));
    }
    expect(events, contains(GemEvent.badSwap));
    expect(g.kinds, before);
    expect(g.movesLeft, l.moves);
    events = {};
  });

  test('reshuffling keeps the gems, gives a move and makes no match', () {
    for (var i = 0; i < 30; i++) {
      final g = GemBoard(levelOf(i));
      final before = g.kinds..sort();
      final acorns = [
        for (final (n, c) in g.cells.indexed)
          if (c!.isAcorn) n,
      ];
      g.reshuffleForTest();
      final after = g.kinds;
      expect([
        for (final (n, c) in g.cells.indexed)
          if (c!.isAcorn) n,
      ], acorns);
      expect(GemRules.moves(List.of(after)), isNotEmpty);
      expect([
        for (var c = 0; c < 64; c++)
          if (GemRules.matchAt(after, c)) c,
      ], isEmpty);
      expect(after..sort(), before);
    }
  });

  test('four in a row leaves a burst gem that clears its neighbours', () {
    final rng = SeededRng(4);
    // Checker of two kinds that never match, with a prepared row of four.
    final b = [for (var i = 0; i < 64; i++) (i % 8 + (i ~/ 8) * 2) % 4 + 1];
    for (final x in [0, 1, 3]) {
      b[5 * 8 + x] = 0;
    }
    b[4 * 8 + 2] = 0;
    final g = GemBoard(
      GemLevel(
        board: b,
        ice: List.filled(64, false),
        kinds: 6,
        moves: math.max(5, rng.nextInt(3)),
        colors: const {0: 40},
        acorns: 0,
        seed: 1,
      ),
    )..swap(4 * 8 + 2, 5 * 8 + 2);
    while (g.phase != GemPhase.falling) {
      g.update(1 / 30);
    }
    expect(g.cells.where((c) => c!.burst), hasLength(1));
    expect(g.cells[5 * 8 + 2]!.burst, isTrue);
  });

  testWidgets('level 1 can be played by dragging', (tester) async {
    await pumpGame(tester, const GemSwapGame());
    await tester.pump(const Duration(milliseconds: 33));
    final view = tester.state<GemSwapViewState>(find.byType(GemSwapView));
    final box = tester.getRect(find.byType(GemSwapView));
    final unit = box.width / 180;
    Offset at(int c) => box.topLeft + Offset(2 + (c % 8 + 0.5) * 22, 66 + (c ~/ 8 + 0.5) * 22) * unit;
    for (var i = 0; i < 4000 && find.byType(GemSwapView).evaluate().isNotEmpty; i++) {
      if (view.board.phase == GemPhase.won || view.board.phase == GemPhase.lost) break;
      if (view.board.phase == GemPhase.idle) {
        final (a, b) = bestMove(view.board);
        final finger = await tester.startGesture(at(a));
        await finger.moveTo(at(a) + (at(b) - at(a)) * 0.5);
        await finger.moveTo(at(b));
        await finger.up();
      }
      await tester.pump(const Duration(milliseconds: 40));
    }
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(view.board.phase, GemPhase.won);
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
