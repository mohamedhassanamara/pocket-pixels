import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_boss.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_extras.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_guard.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_map.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_sim.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_step_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import 'shadow_step_extras_bot.dart';
import 'shadow_step_extras_runs.dart';

const _game = ShadowStepGame();

ShadowSim _with({int stage = 0, int from = 0, Map<String, num> options = const {}, StageRule rule = StageRule.none}) =>
    ShadowSim(StageRun(_game.spec.stages[stage], kind: PlayKind.room, from: from, options: options, rule: rule));

void main() {
  checkCampaignExtras(_game);

  test('Master guards are better at everything, those of the campaign as ever', () {
    expect(kMasterGuards.keys.toSet(), GuardKind.values.toSet());
    for (final g in kMasterGuards.values) {
      expect(g.range > 1 && g.ears >= 1 && g.eye > 1 && g.beat <= kBeat, isTrue);
    }
    var gates = 0;
    for (var i = 0; i < 30; i++) {
      final (a, b) = (ShadowSim(runOf(_game, i)), ShadowSim(runOf(_game, i, master: true)));
      expect(a.map.guards.every((g) => identical(g.skill, GuardSkill.usual)), isTrue);
      expect(b.map.guards.every((g) => identical(g.skill, kMasterGuards[g.kind])), isTrue);
      expect(a.map.guards.length, b.map.guards.length);
      int barred(ShadowSim s) => s.map.cells.where((r) => r.join() == ShadowMap.barrierGate).length;
      gates += barred(b) - barred(a);
    }
    expect(gates, greaterThan(40), reason: 'light barriers in the doorways');
  });

  test('every owner has one new sense, in both phases of Master bosses only', () {
    for (var w = 0; w < 6; w++) {
      final p = masterHeist(w);
      expect(p.first, contains(kMasterSenses[w]));
      expect(p.second, contains(kMasterSenses[w]));
      expect([...kHeists[w].first, ...kHeists[w].second].any(kMasterSenses.contains), isFalse);
      final usual = ShadowSim(runOf(_game, w * 5 + 4))..toBoss();
      final master = ShadowSim(runOf(_game, w * 5 + 4, master: true))..toBoss();
      for (final s in [usual, master]) {
        s.advance(StagePad.none);
      }
      expect(usual.fight!.tell, ShadowBoss.tellSteps);
      expect(master.fight!.tell, inInclusiveRange(21, ShadowBoss.tellSteps - 5));
    }
  });

  test('a room can start at the flag', () {
    for (var i = 0; i < 30; i++) {
      final s = _with(stage: i, from: 1);
      final flag = s.map.flags.first;
      expect((s.tile, s.checked(flag)), (flag, true));
      expect(s.map.treasure == null || s.map.treasure!.$2 < flag.$2, isTrue, reason: 'the treasure is still ahead');
      s
        ..advance(StagePad.none)
        ..caught();
      expect(s.tile, flag);
    }
    expect(_with(from: 3).tile, _with().tile, reason: 'there is one flag only');
  });

  test('hearts, pebbles and hounds can be set', () {
    final s = _with(options: {'hearts': 1, 'pebbles': 0, 'hounds': 1});
    expect((s.hearts, s.maxHearts, s.pebbles), (1, 1, 0));
    expect(s.map.guards.any((g) => g.kind == GuardKind.watch), isFalse);
    s.caught();
    expect((s.falls, s.hearts, s.pebbles, s.counts['caught']), (1, 1, 0, 1));
  });

  test('alerts, pebbles and noises are counted, and one alert too many loses', () {
    final s = _with(rule: const StageRule(most: {'alerts': 0}));
    final g = s.map.guards.firstWhere((g) => g.kind != GuardKind.lamp);
    s
      ..advance(const StagePad(held: 1, pressed: 1))
      ..noise(g.x, g.y, 20);
    expect((s.counts['pebbles'], s.counts['heard'], s.failed), (1, 1, false));
    s
      ..hits = 1
      ..advance(StagePad.none);
    expect((s.counts['alerts'], s.ruleBroken, s.failed), (1, true, true));
  });

  for (var w = 0; w < 6; w++) {
    test('world ${w + 1}: an unseen way through every Master stage, with every toy, boss included', () {
      for (var i = w * 5; i < w * 5 + 5; i++) {
        final (s, wrong) = sneak(() => runOf(_game, i, master: true));
        expect(wrong, isNull, reason: s.stage.label);
        expect((s.hits, s.secrets), (0, s.stage.allSecrets), reason: s.stage.label);
      }
    });

    test('world ${w + 1}: gold can be won', () {
      for (var i = w * 5; i < w * 5 + 5; i++) {
        final (:quick, :detours) = kGoldRuns[i];
        final stage = _game.spec.stages[i];
        final gold = _game.spec.trialGold[i];
        final r = race(
          () => ShadowSim(StageRun(stage, kind: PlayKind.trial)),
          quick: quick,
          detours: detours,
        );
        expect(r.sim.won, isTrue, reason: '${stage.label} $r');
        expect(r.sim.time, lessThanOrEqualTo(gold), reason: stage.label);
        expect(gold, lessThan(r.sim.time * 1.13), reason: '${stage.label}: gold takes skill');
      }
    });
  }

  for (final (i, room) in _game.spec.rooms.indexed) {
    test('room ${room.name} can be won', () {
      final (s, wrong) = sneak(() => roomOf(_game, i), secrets: room.rule.allSecrets);
      var won = s;
      var why = '$wrong ${s.time} ${s.counts}';
      if (!s.won || s.time > room.fast) {
        // Those against the clock are for runners.
        final r = race(() => ShadowSim(roomOf(_game, i)));
        won = r.sim;
        why = '$why, $r';
      }
      expect(won.won, isTrue, reason: why);
      expect(won.time, lessThanOrEqualTo(room.fast), reason: 'three stars: $why');
    });
  }
}
