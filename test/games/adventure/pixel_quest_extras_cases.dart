import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/pixel_quest_game.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/ghost.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import 'pixel_quest_bot.dart';

const _game = PixelQuestGame();

/// Time trials, or Master stages: the bot plays all thirty.
void pixelQuestBotCases(PlayKind kind) {
  for (final stage in _game.spec.stages) {
    test('${kind.name} ${stage.label}: the bot rings the bell without a hit', () {
      final bot = QuestBot();
      final pads = bot.play(QuestSim(StageRun(stage, kind: kind)));
      expect(pads, isNotNull, reason: bot.stuck);
      // The same inputs from a tape, on a fresh stage.
      final tape = GhostTape();
      final live = QuestSim(StageRun(stage, kind: kind));
      for (final p in pads!.map(GhostTape.rounded)) {
        live
          ..advance(p)
          ..cues.clear();
        tape.add(p, live.ghostPose);
      }
      expect((live.won, live.hits), (true, 0));
      final again = QuestSim(StageRun(stage, kind: kind));
      replay(again, GhostTape.tryDecode(tape.encode())!.replay.toList());
      expect((again.won, again.frame, again.body.x), (true, live.frame, live.body.x));
      expect(tape.at(live.frame ~/ 2), isNotNull);
      if (kind != PlayKind.trial) return;
      final gold = _game.spec.trial(stage.index).gold;
      expect(gold / live.time, inInclusiveRange(1.03, 1.13), reason: 'gold $gold, bot ${live.time}');
    });
  }
}

/// Every challenge room, won under its own rule.
void pixelQuestRoomCases() {
  for (final (i, r) in _game.spec.rooms.indexed) {
    test('room ${i + 1}, ${r.name}, can be won with three stars', () {
      final bot = botFor(r.rule);
      final pads = bot.play(QuestSim(roomOf(_game, i)));
      expect(pads, isNotNull, reason: bot.stuck);
      final s = QuestSim(roomOf(_game, i));
      replay(s, pads!);
      expect((s.won, s.ruleBroken), (true, false));
      expect(s.time, lessThan(r.fast * 0.95), reason: 'fast has to leave some room');
    });
  }
}
