import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_boss.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_extras.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_waves.dart';

import '../../helpers/campaign_harness.dart';
import 'star_courier_pilot.dart';

StarSim _boss(int world, {StarAttack? only, bool second = false, double x = 90}) {
  final s = StarSim(runOf(starGame, world * 5 + 4, master: true))..toBoss();
  for (var i = 0; i < 3; i++) {
    s.advance(StagePad.none);
  }
  s
    ..x = x
    ..y = 262
    ..safeSteps = 0
    ..fight!.only = only;
  if (second) s.fight!.parts.clear();
  return s;
}

void main() {
  group('Master routes', () {
    test('have more in the way, but keep a way through and every parcel in reach', () {
      for (final (i, route) in StarWaves.routes.indexed) {
        final label = starGame.spec.stageAt(i).label;
        final plain = [
          for (final c in route.split(''))
            if (StarWaves.all.containsKey(c)) ...[for (final r in StarWaves.rowsOf(c)) (r, 0)] else (c, 0),
        ];
        final hard = List.of(plain);
        StarExtras.harden(hard, i);
        final again = List.of(plain);
        StarExtras.harden(again, i);
        expect(hard, again, reason: '$label is the same every time');
        final added = [
          for (final (n, r) in hard.indexed)
            if (r != plain[n]) r,
        ];
        expect(added.length, greaterThan(5), reason: label);
        final rows = [
          for (final (r, _) in hard)
            if (r.length == StarWaves.columns) r,
        ];
        final ways = starWays(rows);
        for (final (n, r) in rows.indexed) {
          expect(ways[n], isNotEmpty, reason: '$label row $n');
          if (r.contains('P')) expect(ways[n], contains(r.indexOf('P')), reason: '$label parcel in row $n');
        }
      }
    });

    test('creatures are upgraded only there', () {
      expect(kFoeUpgrades.keys.toSet(), FoeKind.values.toSet());
      for (final kind in FoeKind.values) {
        final plain = StarSim(runOf(starGame, 7)).spawn(0, 90, 40, kind: kind);
        final hard = StarSim(runOf(starGame, 7, master: true)).spawn(0, 90, 40, kind: kind);
        expect(identical(plain.up, FoeUpgrade.none), isTrue);
        expect(hard.hp, greaterThan(plain.hp), reason: kind.name);
        expect(hard.wait(60), inInclusiveRange(40, 60), reason: kind.name);
      }
    });
  });

  group('Master bosses', () {
    test('have one attack more each, in both phases, and shorter warnings that can still be seen', () {
      expect(kMasterAttacks.toSet(), hasLength(6));
      for (var w = 0; w < 6; w++) {
        final plan = kStarPlans[w];
        final plain = StarSim(runOf(starGame, w * 5 + 4))..toBoss();
        for (var i = 0; i < 3; i++) {
          plain.advance(StagePad.none);
        }
        expect(plain.fight!.attacks, plan.first);
        for (final second in [false, true]) {
          final b = _boss(w, second: second).fight!;
          final usual = second ? plan.second : plan.first;
          expect(usual, isNot(contains(kMasterAttacks[w])));
          expect(b.attacks, [...usual, kMasterAttacks[w]]);
          expect(b.tellSteps, inInclusiveRange(21, second ? 30 : 36));
        }
      }
    });

    for (var w = 0; w < 6; w++) {
      test('${StarBoss.names[w]}: every attack can be dodged from three places', () {
        for (final second in [false, true]) {
          for (final attack in _boss(w, second: second).fight!.attacks.toSet()) {
            for (final x in [90.0, 40.0, 140.0]) {
              final s = _boss(w, only: attack, second: second, x: x);
              final pilot = StarPilot(s, layers: 26);
              var steps = 0;
              // Holds the boss after its attack until the sky is clear.
              var over = false;
              while (!(over && s.pellets.isEmpty) && steps++ < 1000) {
                over |= s.fight!.mode == StarMode.open;
                if (over) s.fight!.timer = 0;
                s
                  ..advance(pilot.next())
                  ..cues.clear();
              }
              expect(s.hits, 0, reason: '${attack.name} second=$second from $x');
              expect(steps, lessThan(1000), reason: '${attack.name} never ends');
            }
          }
        }
      });

      test('${StarBoss.names[w]}: the new attack hurts whoever ignores it', () {
        var hits = 0;
        for (final x in [40.0, 65.0, 90.0, 115.0, 140.0]) {
          final s = _boss(w, only: kMasterAttacks[w], x: x);
          // The gun is still, so nothing gets shot out of the way.
          for (var i = 0; i < 520; i++) {
            s.shots.clear();
            s
              ..advance(StagePad.none)
              ..cues.clear();
          }
          hits += s.hits;
        }
        expect(hits, greaterThan(0));
      });
    }
  });

  group('rooms', () {
    test('start where they say', () {
      StarSim at(int stage, int from) =>
          StarSim(StageRun(starGame.spec.stages[stage], kind: PlayKind.room, from: from));
      expect(at(0, 0).row, 0);
      expect(at(0, 1).progress, inExclusiveRange(0.3, 0.6));
      expect(at(4, 2).progress, greaterThan(0.95));
      final post = StageRun(starGame.spec.postStages.first, kind: PlayKind.room, from: 2);
      expect(StarSim(post).row, 0, reason: 'nothing to start from');
    });

    for (final (i, r) in starGame.spec.rooms.indexed) {
      test('${r.name} can be won in time for three stars', () {
        StarSim? won;
        for (final weapon in [null, Weapon.homing, Weapon.laser]) {
          for (final layers in [15, 24]) {
            if (won != null) break;
            final s = StarSim(roomOf(starGame, i));
            fly(
              s,
              StarPilot(
                s,
                weapon: weapon,
                layers: layers,
                parcels: r.rule.allSecrets,
                rocks: r.rule.least.containsKey('rocks'),
                capsules: !r.rule.most.containsKey('capsules'),
                bombBoss: r.rule.banned == 0,
              ),
            );
            if (s.won && s.time <= r.fast) won = s;
          }
        }
        expect(won, isNotNull);
        expect(won!.time, greaterThan(r.fast * 0.8), reason: 'three stars need some speed');
      });
    }

    test('without trying they are lost', () {
      for (final (i, r) in starGame.spec.rooms.indexed) {
        final s = StarSim(roomOf(starGame, i));
        while (!s.won && !s.failed && s.time < 200) {
          s
            ..advance(StagePad.none)
            ..cues.clear();
        }
        expect(s.won, isFalse, reason: r.name);
      }
    });
  });

  test('gold times cover all stages, bosses are quicker', () {
    expect(starTrialGold, hasLength(kCampaignStages));
    for (final s in starGame.spec.stages) {
      expect(starTrialGold[s.index], lessThan(s.targetSeconds), reason: s.label);
    }
  });
}
