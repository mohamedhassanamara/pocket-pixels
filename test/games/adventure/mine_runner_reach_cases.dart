import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/mine_runner_game.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sim.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_tracks.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import '../../helpers/parts.dart';
import 'mine_runner_bot.dart';

/// Name of the piece at a column.
String _piece(String route, int column) {
  final m = RunnerMap();
  for (final c in route.split('')) {
    m.add(c);
    if (m.length > column) return '$c (starts ${m.length})';
  }
  return 'end';
}

void mineRunnerReachCases(Part part, {bool master = false}) {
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
        final run = runOf(const MineRunnerGame(), w * 5 + s, master: master);
        final map = RunnerSim.mapFor(run)..flat(8);
        final speed = RunnerSim.speedOf(w, chase: s == 2);
        var (wrong, plan) = search(map, speed, 40);
        if (wrong != null) (wrong, plan) = search(map, speed, 300);
        if (wrong != null) {
          wrongs.add('${w + 1}-${s + 1} in piece ${_piece(route, int.parse(wrong.split(' ').last))}');
          continue;
        }
        // The same inputs in the real stage.
        final sim = RunnerSim(run);
        for (final k in plan) {
          sim
            ..advance(kPads[k])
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
