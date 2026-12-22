import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/mine_runner_game.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/ghost.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/parts.dart';
import 'mine_runner_bot.dart';

/// The bot runs every time trial faster than gold, and its tape does it again.
void mineRunnerTrialCases(Part part) {
  final spec = const MineRunnerGame().spec;
  for (final stage in spec.stages) {
    part.test('trial ${stage.label}: gold can be reached', () {
      final run = StageRun(stage, kind: PlayKind.trial);
      final bot = RunnerBot(run);
      final pads = bot.play();
      expect(pads, isNotNull, reason: bot.stuck);
      final live = RunnerSim(run);
      final tape = GhostTape();
      for (final p in pads!.map(GhostTape.rounded)) {
        live
          ..advance(p)
          ..cues.clear();
        tape.add(p, live.ghostPose);
      }
      expect((live.won, live.hits), (true, 0));
      final gold = spec.trial(stage.index).gold;
      expect(gold / live.time, inInclusiveRange(1.03, 1.13), reason: 'gold $gold, bot ${live.time}');
      final again = RunnerSim(StageRun(stage, kind: PlayKind.trial));
      for (final p in GhostTape.tryDecode(tape.encode())!.replay) {
        again
          ..advance(p)
          ..cues.clear();
      }
      expect((again.won, again.frame, again.hero.x), (true, live.frame, live.hero.x));
      if (stage.isBoss) return;
      // Without a single gem the way takes longer than gold allows.
      final way = (live.map.width - 120) / RunnerSim.speedOf(stage.world, chase: live.chase);
      expect(way, greaterThan(gold), reason: 'gold needs gems');
    });
  }
}
