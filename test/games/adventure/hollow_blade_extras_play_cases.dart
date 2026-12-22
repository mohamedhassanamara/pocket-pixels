import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sim.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/hollow_blade_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import '../../helpers/parts.dart';
import 'hollow_blade_extras_bot.dart';

const _game = HollowBladeGame();

/// Whole runs in the real rules with nothing but the pad.
void hollowBladePlayCases(Part part) {
  final test = part.test;
  for (var w = 0; w < 6; w++) {
    test('world ${w + 1}: gold can be won with the tools and hearts of a first visit', () {
      for (var i = w * 5; i < w * 5 + 5; i++) {
        final stage = _game.spec.stages[i];
        final gold = _game.spec.trialGold[i];
        final (r, _) = practise(() => BladeSim(StageRun(stage, kind: PlayKind.trial)), BladeBot.new, maxHits: 1);
        expect(r.sim.won, isTrue, reason: '${stage.label} $r');
        expect(r.sim.time, lessThanOrEqualTo(gold), reason: stage.label);
        expect(gold, lessThan(r.sim.time * 1.13), reason: '${stage.label}: gold takes skill');
      }
    });

    test('world ${w + 1}: every Master stage can be won with two hits at most', () {
      for (var i = w * 5; i < w * 5 + 5; i++) {
        final (r, _) = practise(() => BladeSim(runOf(_game, i, master: true)), BladeBot.new, maxHits: 2);
        expect(r.sim.won, isTrue, reason: '${_game.spec.stages[i].label} $r');
      }
    });
  }

  for (final (i, room) in _game.spec.rooms.indexed) {
    test('room ${room.name} can be won', () {
      final rule = room.rule;
      bool may(int button) => rule.banned & button == 0;
      final hearts = BladeSim(roomOf(_game, i)).maxHearts;
      final (r, _) = practise(
        () => BladeSim(roomOf(_game, i)),
        (s) => BladeBot(
          s,
          shards: rule.allSecrets,
          sword: may(kSword),
          dash: may(kDashButton),
          useTools: may(kToolButton),
          hunt: rule.least.containsKey('beaten'),
        ),
        maxHits: rule.maxHits ?? hearts - 1,
      );
      expect(r.sim.won, isTrue, reason: '$r');
      expect(r.sim.time, lessThanOrEqualTo(room.fast), reason: 'three stars');
    });
  }
}
