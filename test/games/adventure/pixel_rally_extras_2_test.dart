import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import 'pixel_rally_pilot.dart';

void main() {
  for (var w = 0; w < kWorlds; w++) {
    final stages = rallyGame.spec.stages.sublist(w * 5, w * 5 + 5);

    test('cup ${w + 1}: a good driver reaches gold everywhere', () {
      for (final stage in stages) {
        final gold = rallyGame.spec.trial(stage.index).gold;
        final times = <double>[];
        for (final style in rallyStyles) {
          final s = RallySim(StageRun(stage, kind: PlayKind.trial));
          drive(s, RallyPilot(s, style));
          if (s.won) times.add(s.time);
        }
        times.sort();
        expect(times.first, inInclusiveRange(gold * 0.9, gold), reason: stage.label);
        expect(gold, lessThanOrEqualTo(stage.targetSeconds), reason: stage.label);
      }
    });

    test('cup ${w + 1}: every Master race can be won in time, and all rivals finish', () {
      for (final stage in stages) {
        RallySim? won;
        for (final style in rallyStyles) {
          if (won != null) break;
          final s = RallySim(runOf(rallyGame, stage.index, master: true));
          drive(s, RallyPilot(s, style));
          if (s.won && s.time <= stage.targetSeconds) won = s;
        }
        expect(won, isNotNull, reason: stage.label);
        final s = won!;
        for (var n = 0; n < 3600 && s.cars.any((c) => c.finished == null); n++) {
          s
            ..frame += 1
            ..step(StagePad.none)
            ..cues.clear();
        }
        expect(s.cars.every((c) => c.finished != null), isTrue, reason: '${stage.label}: somebody never finishes');
      }
    });
  }
}
