import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/rain_window/rain_window_game.dart';
import 'package:pocket_pixels/games/rain_window/rain_window_logic.dart';
import 'package:pocket_pixels/games/rain_window/rain_window_view.dart';

import '../helpers/game_harness.dart';

RainLevel levelOf(int i) => RainWindowGenerator.generate(LevelConfig.forLevel('rain_window', i));

/// Leads [d] to ([x], [y]) around the drops in the way, like a person would,
/// and lets go. [onto] is the drop it is meant to touch, if any.
void lead(RainWindow w, RainDrop d, double x, double y, {RainDrop? onto}) {
  double clearance(double ax, double ay, double bx, double by) {
    var best = double.infinity;
    for (final o in w.drops) {
      if (o == d || o == onto || o.ring != null) continue;
      for (var k = 0; k <= 30; k++) {
        final px = ax + (bx - ax) * k / 30;
        final py = ay + (by - ay) * k / 30;
        best = math.min(best, math.sqrt(math.pow(px - o.x, 2) + math.pow(py - o.y, 2)) - o.radius - d.radius);
      }
    }
    return best;
  }

  var way = (x, y);
  var room = clearance(d.x, d.y, x, y);
  for (var wx = kGlassLeft + 12; wx < kGlassRight - 10 && room < 2; wx += 12) {
    for (var wy = kGlassTop + 12; wy < kGlassBottom - 10 && room < 2; wy += 12) {
      final r = math.min(clearance(d.x, d.y, wx, wy), clearance(wx, wy, x, y));
      if (r > room) {
        room = r;
        way = (wx, wy);
      }
    }
  }
  w
    ..grab(d.x, d.y)
    ..held = d;
  for (final (tx, ty) in [way, (x, y)]) {
    w.lead(tx, ty);
    for (var i = 0; i < 50; i++) {
      w.update(1 / 60);
    }
  }
  w
    ..letGo()
    ..update(1 / 60);
}

/// Fills one ring after another: gathers drops until there is enough and
/// splits off what is too much. Returns the number of moves.
int solve(RainWindow w) {
  var moves = 0;
  while (!w.complete && moves < 400) {
    moves++;
    final free = w.drops.where((d) => d.ring == null).toList()..sort((a, b) => b.size.compareTo(a.size));
    final ring = w.rings.where((r) => !r.full).reduce((a, b) => a.size >= b.size ? a : b);
    final fit = free.where((d) => d.size == ring.size).firstOrNull;
    if (fit != null) {
      lead(w, fit, ring.x, ring.y);
      continue;
    }
    final big = free.first;
    if (big.size > ring.size) {
      w.split(big.x, big.y);
    } else {
      final other = free.where((d) => d != big && d.size <= ring.size - big.size).firstOrNull;
      if (other != null) {
        lead(w, other, big.x, big.y, onto: big);
      } else {
        final next = free.firstWhere((d) => d != big);
        w.split(next.x, next.y);
      }
    }
  }
  return moves;
}

void main() {
  test('30 levels: water matches the rings exactly and levels grow', () {
    var rings = 0;
    for (var i = 0; i < 30; i++) {
      final l = levelOf(i);
      expect(l.drops.fold(0, (a, d) => a + d.$3), l.rings.fold(0, (a, r) => a + r.$3), reason: 'level ${i + 1}');
      expect(l.rings.length, greaterThanOrEqualTo(rings));
      rings = l.rings.length;
      for (final (x, y, s) in [...l.rings, ...l.drops]) {
        expect(x, inInclusiveRange(kGlassLeft + dropRadius(s), kGlassRight - dropRadius(s)));
        expect(y, inInclusiveRange(kGlassTop + dropRadius(s), kGlassBottom - dropRadius(s)));
      }
      expect(levelOf(i).drops, l.drops, reason: 'same every time');
    }
    expect(levelOf(0).rings, hasLength(2));
    expect(levelOf(29).rings, hasLength(7));
  });

  test('every level can be finished in a sensible number of traces', () {
    for (var i = 0; i < 30; i++) {
      final w = RainWindow(levelOf(i));
      final moves = solve(w);
      expect(
        w.complete,
        isTrue,
        reason:
            'level ${i + 1}: rings ${[for (final r in w.rings) (r.x, r.y, r.size, r.full)]} '
            'drops ${[for (final d in w.drops) (d.x.round(), d.y.round(), d.size, d.ring != null)]}',
      );
      expect(moves, lessThan(80), reason: 'level ${i + 1}');
    }
  });

  test('water is never lost by merging and splitting', () {
    final w = RainWindow(levelOf(12));
    final total = w.water;
    final a = w.drops[0];
    lead(w, a, w.drops[1].x, w.drops[1].y);
    expect(w.water, total);
    final big = w.drops.firstWhere((d) => d.size > 1);
    expect(w.split(big.x, big.y), isTrue);
    expect(w.water, total);
  });

  testWidgets('drops follow a finger and a level can be finished', (tester) async {
    await pumpGame(tester, const RainWindowGame());
    await tester.pump(const Duration(milliseconds: 33));
    expect(find.text('RINGS 0/2'), findsOneWidget);
    final view = tester.state<RainWindowViewState>(find.byType(RainWindowView));
    final box = tester.getRect(find.byType(RainWindowView));
    final unit = box.width / 180;
    final d = view.window.drops.first;
    final (x, y) = (d.x, d.y);
    await tester.dragFrom(box.topLeft + Offset(x, y) * unit, Offset(0, -30 * unit));
    await tester.pump(const Duration(milliseconds: 33));
    expect(tester.takeException(), isNull);
    solve(view.window);
    expect(view.window.complete, isTrue);
    view.window.rings.first.full = false;
    view.window.drops.firstWhere((d) => d.ring == view.window.rings.first).ring = null;
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
  });
}
