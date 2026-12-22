import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/mine_runner_game.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_hero.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sim.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_tracks.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import '../../helpers/parts.dart';

/// Every choice a player has: press, hold, let go, slide.
const List<RunnerInput> _inputs = [
  RunnerInput.none,
  RunnerInput(jump: true, hold: true),
  RunnerInput(hold: true),
  RunnerInput(slide: true, low: true),
  RunnerInput(low: true),
];

class _Way {
  _Way(this.input, this.before);

  final int input;
  final _Way? before;
}

/// Searches many ways through a map at once, step by step. A way ends when it
/// is hurt. Returns the inputs of one way that reaches the end with every
/// fossil, or where the last way ended. Keeps at most [beam] ways: dropping some can only
/// miss a way, never invent one.
(String?, List<int>) search(RunnerMap map, double speed, int beam) {
  // The runner, the fossils it has, the button it holds and how it got there.
  var ways = <(RunnerHero, int, int, _Way?)>[(RunnerHero(map), 0, 0, null)];
  final end = (map.length - 8) * kMine;
  var deepest = 0.0;
  for (var n = 0; ; n++) {
    final x = ways.first.$1.x;
    if (x > end) {
      final plan = <int>[];
      for (var w = ways.first.$4; w != null; w = w.before) {
        plan.add(w.input);
      }
      return (null, plan.reversed.toList());
    }
    deepest = x;
    // Fossils that lie behind must have been picked up.
    var must = 0;
    for (final (i, f) in map.fossils.indexed) {
      if ((f.$1 + 2) * kMine < x) must |= 1 << i;
    }
    final next = <int, (RunnerHero, int, int, _Way?)>{};
    // New decisions every fourth step, as a hand would.
    final choices = n % 4 == 0 ? const [0, 1, 2, 3, 4] : const [-1];
    for (final (h, got, held, way) in ways) {
      for (final k in choices) {
        final input = _inputs[k < 0 ? held : k];
        final c = RunnerHero(map)..copyFrom(h);
        final t = c.step(speed, input);
        if (t.hurt || t.fell) continue;
        final now = got | RunnerSim.fossilsAt(map, c);
        if (now & must != must) continue;
        final keeps = input.hold ? 2 : (input.low ? 4 : 0);
        next.putIfAbsent((c.key * 8 + keeps) * 16 + now, () => (c, now, keeps, _Way(k < 0 ? held : k, way)));
      }
    }
    if (next.isEmpty) return ('stopped at column ${(deepest / kMine).round()}', const []);
    final all = next.values.toList();
    ways = all.length <= beam ? all : [for (var i = 0; i < beam; i++) all[i * all.length ~/ beam]];
  }
}

/// The same choices as buttons.
const List<StagePad> _pads = [
  StagePad.none,
  StagePad(held: 1, pressed: 1),
  StagePad(held: 1),
  StagePad(held: 2, pressed: 2),
  StagePad(held: 2),
];

/// Name of the piece at a column.
String _piece(String route, int column) {
  final m = RunnerMap();
  for (final c in route.split('')) {
    m.add(c);
    if (m.length > column) return '$c (starts ${m.length})';
  }
  return 'end';
}

void mineRunnerReachCases(Part part) {
  final test = part.test;
  test('pieces are well formed', () {
    RunnerTracks.tunnels.forEach((k, rows) {
      for (final r in rows) {
        expect(r.length, rows.last.length, reason: '$k: $r');
        expect(r, matches(RegExp(r'^[.#^v*Sgmbo]+$')), reason: k);
      }
      expect(rows.last, startsWith('####'), reason: k);
      expect(rows.last, endsWith('####'), reason: k);
      expect('S'.allMatches(rows.join()).length, RunnerTracks.hasFossil(k) ? 1 : 0, reason: k);
    });
    RunnerTracks.rails.forEach((k, rows) {
      expect(rows.length, 3);
      for (final r in rows) {
        expect(r.length, rows.first.length, reason: k);
        expect(r, matches(RegExp(r'^[-x*S]+$')), reason: k);
      }
      expect('S'.allMatches(rows.join()).length, RunnerTracks.hasFossil(k) ? 1 : 0, reason: k);
    });
  });

  for (var w = 0; w < 6; w++) {
    test('world ${w + 1}: every stage can be run without a hit and with every fossil', () {
      final wrongs = <String>[];
      for (var s = 0; s < 5; s++) {
        final route = RunnerTracks.routes[w * 5 + s];
        final map = RunnerMap.of(route.replaceAll('Z', ''));
        final speed = RunnerSim.speedOf(w, chase: s == 2);
        var (wrong, plan) = search(map, speed, 40);
        if (wrong != null) (wrong, plan) = search(map, speed, 300);
        if (wrong != null) {
          wrongs.add('${w + 1}-${s + 1} in piece ${_piece(route, int.parse(wrong.split(' ').last))}');
          continue;
        }
        // The same inputs in the real stage.
        final sim = RunnerSim(runOf(const MineRunnerGame(), w * 5 + s));
        for (final k in plan) {
          sim
            ..advance(_pads[k])
            ..cues.clear();
        }
        while (!sim.won && sim.fight == null) {
          sim
            ..advance(StagePad.none)
            ..cues.clear();
        }
        expect((sim.hits, sim.secrets), (0, (1 << map.fossils.length) - 1), reason: '${w + 1}-${s + 1}');
        expect(map.fossils.length, sim.stage.secrets, reason: '${w + 1}-${s + 1}');
        if (s < 4) expect(sim.time, inInclusiveRange(100, sim.stage.targetSeconds), reason: '${w + 1}-${s + 1}');
      }
      expect(wrongs, isEmpty);
    });
  }
}
