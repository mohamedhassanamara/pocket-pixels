import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_rules.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/tiny_saga_game.dart';

import '../../helpers/campaign_harness.dart';
import '../../helpers/saga_bot.dart';

const _game = TinySagaGame();

void main() {
  test('the bot reaches gold in every time trial with a party that just got there', () {
    for (final stage in _game.spec.stages) {
      final gold = _game.spec.trial(stage.index).gold;
      final times = [
        for (final (rest, sneaks) in const [(false, true), (false, false), (true, true)])
          () {
            final s = SagaSim(StageRun(stage, kind: PlayKind.trial));
            // Two thirds of a second for every choice, like a quick hand.
            SagaBot(s, every: 1, perfect: true, wait: 40, sneaks: sneaks).play(notes: false, shop: false, rest: rest);
            return s.won ? s.time : double.infinity;
          }(),
      ];
      expect(times.any((t) => t <= gold), isTrue, reason: '${stage.label}: $gold, needed $times');
    }
  });

  // A party that was only just raised, and one as the ending leaves it.
  for (final level in [1, 20]) {
    test('the Master Quest can be played through from level $level', () {
      final p = Party();
      for (final h in p.heroes) {
        h
          ..level = level
          ..weapon = level == 1 ? 0 : 6
          ..armour = level == 1 ? 0 : 6;
      }
      final data = <String, dynamic>{};
      p.save(data);
      var fell = 0;
      for (final stage in _game.spec.stages) {
        SagaSim play(int every) {
          final s = SagaSim(runOf(_game, stage.index, data: {...data}, master: true));
          expect(SagaBot(s, every: every).play(), isNull, reason: '${stage.label} every $every');
          expect(s.secrets, stage.allSecrets, reason: stage.label);
          return s;
        }

        // Who meets every ring gets all stars at once.
        final best = play(1);
        expect((best.falls, best.hits), (0, 0), reason: stage.label);
        expect(CampaignRules.goalsOf(best, found: 0), Goal.all, reason: stage.label);
        // Who meets half of them has to rest now and then.
        final half = play(2);
        expect(half.falls, lessThanOrEqualTo(2), reason: stage.label);
        fell += half.falls;
      }
      expect(fell, lessThanOrEqualTo(6));
    });
  }
}
