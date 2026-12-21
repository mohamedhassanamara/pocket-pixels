import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/steady_path/steady_path_game.dart';
import 'package:pocket_pixels/games/steady_path/steady_path_logic.dart';
import 'package:pocket_pixels/games/steady_path/steady_path_view.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

SteadyLevel _gen(int l) => SteadyGenerator.generate(LevelConfig.forLevel('steady_path', l));

(double, double) _center(SteadyLevel level, int i) {
  final (c, r) = level.path[i];
  return (level.originX + (c + 0.5) * level.cell, level.originY + (r + 0.5) * level.cell);
}

void main() {
  test('all 30 corridors are connected (BFS), simple and on screen', () {
    for (var l = 0; l < 30; l++) {
      final level = _gen(l);
      expect(steadyConnected(level), isTrue, reason: 'level $l');
      final path = level.path;
      expect(path.first.$2, 0);
      expect(path.last.$2, level.rows - 1);
      expect(path.toSet().length, path.length, reason: 'no repeated cells');
      for (var i = 0; i < path.length; i++) {
        final (c, r) = path[i];
        expect(c >= 0 && c < level.cols && r >= 0 && r < level.rows, isTrue);
        if (i > 0) {
          final (pc, pr) = path[i - 1];
          expect((c - pc).abs() + (r - pr).abs(), 1, reason: 'consecutive cells touch');
        }
        // Corridor never touches itself: only path neighbours are adjacent.
        for (var j = i + 2; j < path.length; j++) {
          final (oc, or) = path[j];
          expect((c - oc).abs() + (r - or).abs(), greaterThan(1), reason: 'level $l cells $i/$j');
        }
      }
      expect(level.originX, greaterThanOrEqualTo(0));
      expect(level.originX + level.cols * level.cell, lessThanOrEqualTo(180));
      expect(level.originY, greaterThanOrEqualTo(SteadyLevel.areaTop));
      expect(level.originY + level.rows * level.cell, lessThanOrEqualTo(320));
      // Generous time budget keeps a level under ~2 minutes.
      expect(SteadyLogic.parSeconds(path.length), lessThan(90));
    }
  });

  test('corridors get narrower and longer', () {
    final first = _gen(0);
    final last = _gen(29);
    expect(last.cell, lessThan(first.cell));
    expect(last.path.length, greaterThan(first.path.length * 2));
    var turnsFirst = 0;
    var turnsLast = 0;
    int turns(SteadyLevel l) {
      var n = 0;
      for (var i = 2; i < l.path.length; i++) {
        final a = (l.path[i - 1].$1 - l.path[i - 2].$1, l.path[i - 1].$2 - l.path[i - 2].$2);
        final b = (l.path[i].$1 - l.path[i - 1].$1, l.path[i].$2 - l.path[i - 1].$2);
        if (a != b) n++;
      }
      return n;
    }

    turnsFirst = turns(first);
    turnsLast = turns(last);
    expect(turnsLast, greaterThan(turnsFirst));
  });

  test('deterministic per seed', () {
    expect(_gen(14).path, _gen(14).path);
  });

  test('tracing rules: start, wall resets, lift and resume, finish', () {
    final level = SteadyLevel(cols: 3, rows: 3, cell: 10, path: const [(0, 0), (0, 1), (0, 2), (1, 2), (2, 2)]);
    final logic = SteadyLogic(level);
    (double, double) at(int c, int r) => (level.originX + c * 10 + 5.0, level.originY + r * 10 + 5.0);
    final (sx, sy) = at(0, 0);
    expect(logic.down(sx + 10, sy), SteadyEvent.none, reason: 'must start on START');
    expect(logic.down(sx, sy), SteadyEvent.started);
    var (x, y) = at(0, 1);
    expect(logic.move(x, y), SteadyEvent.moved);
    expect(logic.reached, 1);
    // A fast diagonal swipe through the wall is caught.
    (x, y) = at(2, 2);
    expect(logic.move(x, y), SteadyEvent.wall);
    expect(logic.touches, 1);
    expect(logic.reached, 0);
    expect(logic.state, SteadyState.waiting);
    expect(logic.down(sx, sy), SteadyEvent.started);
    (x, y) = at(0, 2);
    expect(logic.move(x, y), SteadyEvent.moved);
    logic.up();
    expect(logic.state, SteadyState.lifted);
    final (fx, fy) = at(2, 2);
    expect(logic.down(fx, fy), SteadyEvent.none, reason: 'too far from the marker');
    expect(logic.down(x + 3, y), SteadyEvent.resumed);
    (x, y) = at(1, 2);
    expect(logic.move(x, y), SteadyEvent.moved);
    expect(logic.move(fx, fy), SteadyEvent.finished);
    expect(logic.state, SteadyState.done);
    expect(logic.progress, 1);
  });

  test('stars by touches and time', () {
    expect(SteadyLogic.stars(0, const Duration(seconds: 10), 30), 3);
    expect(SteadyLogic.stars(0, const Duration(seconds: 60), 30), 2);
    expect(SteadyLogic.stars(2, const Duration(seconds: 10), 30), 2);
    expect(SteadyLogic.stars(3, const Duration(seconds: 10), 30), 1);
  });

  testWidgets('level 1 traced cleanly earns 3 stars', (tester) async {
    final container = await pumpGame(tester, const SteadyPathGame());
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final level = _gen(0);
    final box = tester.renderObject<RenderBox>(find.byType(SteadyPathView));
    Offset global(int i) {
      final (x, y) = _center(level, i);
      return box.localToGlobal(Offset(x, y));
    }

    final gesture = await tester.startGesture(global(0));
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 1; i < level.path.length; i++) {
      await gesture.moveTo(global(i));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('RETRY'), findsOneWidget);
    expect(container.read(progressProvider).game('steady_path').level(0).stars, 3);
  });
}
