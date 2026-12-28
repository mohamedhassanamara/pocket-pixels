import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/pixel_quest_game.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_boss.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_extras.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_map.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import 'pixel_quest_bot.dart';

const _game = PixelQuestGame();

String _tiles(QuestMap m) => m.rows.map((r) => r.join()).join('\n');

void main() {
  checkCampaignExtras(_game);

  group('Master stages', () {
    test('have more spikes and tougher creatures; the campaign has not', () {
      for (final stage in _game.spec.stages) {
        final easy = QuestSim(StageRun(stage));
        final hard = QuestSim(StageRun(stage, kind: PlayKind.master));
        expect(_tiles(QuestSim.mapFor(easy.run)), _tiles(QuestMap.join(QuestSim.chunksFor(stage))));
        expect(
          hard.map.find('^').length + hard.map.find('c').length,
          greaterThan(easy.map.find('^').length + easy.map.find('c').length),
          reason: stage.label,
        );
        expect(_tiles(QuestSim.mapFor(hard.run)), _tiles(QuestSim.mapFor(hard.run)), reason: 'always the same');
        expect(easy.foes.every((f) => f.pace == 1 && f.haste == 1), isTrue);
        for (final (i, f) in hard.foes.indexed) {
          final up = kMasterFoes[easy.foes[i].kind]!;
          expect((f.kind, f.pace, f.haste), (up.kind, up.pace, up.haste));
          expect(f.pace > 1 || f.haste < 1 || f.kind != easy.foes[i].kind, isTrue, reason: f.kind.name);
        }
      }
    });

    for (var w = 0; w < 6; w++) {
      test('world ${w + 1}: bell, checkpoints and star coins can still be reached', () {
        for (final stage in _game.spec.stages.skip(w * 5).take(5)) {
          final map = QuestSim.mapFor(StageRun(stage, kind: PlayKind.master));
          final reach = explore(map);
          expect(reach.any((t) => t.$1 >= map.width - 6), isTrue, reason: stage.label);
          for (final s in [...map.find('*'), ...map.find('C')]) {
            expect(reach.contains(s), isTrue, reason: '${stage.label}: $s');
          }
        }
      });
    }
  });

  test('a copy goes its own way', () {
    final a = QuestSim(runOf(_game, 0));
    for (var i = 0; i < 200; i++) {
      a.advance(const StagePad(x: 1));
    }
    final b = QuestSim.copy(a);
    final x = a.body.x;
    final before = _tiles(a.map);
    b.map.set(5, 5, '#');
    for (var i = 0; i < 60; i++) {
      b.advance(const StagePad(x: -1));
    }
    expect((a.body.x, _tiles(a.map)), (x, before));
    expect(b.body.x, lessThan(x));
  });

  test('rooms start at their checkpoint, a senseless one is ignored', () {
    final stage = _game.spec.stages[0];
    final flags = QuestMap.join(QuestSim.chunksFor(stage)).find('C');
    for (final (from, x) in [(0, 3), (1, flags[0].$1), (2, flags[1].$1), (9, 3), (-1, 3)]) {
      expect(QuestSim(StageRun(stage, kind: PlayKind.room, from: from)).body.x, x * kTile);
    }
  });

  group('Master bosses', () {
    QuestSim fight(int world, {double at = 90, QuestAttack? only, bool second = false}) {
      final s = QuestSim(runOf(_game, world * 5 + 4, master: true))..enterArena(at: at);
      final b = s.fight!..only = only;
      if (second) b.hp = b.full ~/ 2;
      return s;
    }

    test('one attack more in both halves, and shorter warnings', () {
      expect(kMasterMoves.toSet(), hasLength(6));
      for (var w = 0; w < 6; w++) {
        for (final second in [false, true]) {
          final b = fight(w, second: second).fight!;
          final list = second ? b.plan.second : b.plan.first;
          expect(list.where((a) => a == kMasterMoves[w]), hasLength(1));
          expect((second ? kBossPlans[w].second : kBossPlans[w].first).contains(kMasterMoves[w]), isFalse);
          expect(b.tellSteps, inInclusiveRange(21, second ? 28 : 35));
        }
      }
    });

    for (var w = 0; w < 6; w++) {
      test('every attack of ${QuestBoss.names[w]} can be dodged from anywhere', () {
        for (final second in [false, true]) {
          final plan = masterPlan(w);
          for (final attack in {...second ? plan.second : plan.first}) {
            for (final at in const [40.0, 90.0, 150.0]) {
              final ok = canDodge(
                () => fight(w, at: at, only: attack, second: second),
                kDodges,
                steps: 700,
                until: (s) => (s as QuestSim).fight?.weak ?? false,
              );
              expect(ok, isTrue, reason: '${attack.name} at $at, second half: $second');
            }
          }
        }
      });
    }
  });
}
