import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sim.dart';

import '../../helpers/campaign_harness.dart';
import 'star_courier_pilot.dart';

void main() {
  for (var w = 0; w < kWorlds; w++) {
    final stages = starGame.spec.stages.sublist(w * 5, w * 5 + 5);

    test('sector ${w + 1}: a good pilot reaches gold everywhere', () {
      for (final stage in stages) {
        final gold = starGame.spec.trial(stage.index).gold;
        final times = <double>[];
        for (final weapon in [null, Weapon.homing, Weapon.laser]) {
          if (times.any((t) => t <= gold)) break;
          final s = StarSim(StageRun(stage, kind: PlayKind.trial));
          fly(s, StarPilot(s, weapon: weapon, bombBoss: true));
          if (s.won) times.add(s.time);
        }
        expect(times.any((t) => t <= gold), isTrue, reason: '${stage.label}: $times, gold $gold');
        // Gold is close to what the pilot can do.
        expect(times.last, greaterThan(gold * 0.9), reason: stage.label);
      }
    });

    test('sector ${w + 1}: every Master stage can be flown to its end within the target time', () {
      for (final stage in stages) {
        final seen = <String>[];
        var done = false;
        for (final weapon in [null, Weapon.homing, Weapon.laser]) {
          if (done) break;
          final s = StarSim(runOf(starGame, stage.index, master: true));
          fly(s, StarPilot(s, weapon: weapon, bombBoss: true));
          seen.add('${s.time} falls ${s.falls}');
          done = s.won && s.falls == 0 && s.time <= stage.targetSeconds;
        }
        expect(done, isTrue, reason: '${stage.label}: $seen');
      }
    });
  }
}
