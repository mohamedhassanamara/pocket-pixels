import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/mine_runner_game.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_boss.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_extras.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_map.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sim.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_tracks.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import 'mine_runner_bot.dart';

const _game = MineRunnerGame();

String _tiles(RunnerMap m) => m.columns.map((c) => c.join()).join(' ');
int _count(RunnerMap m, String glyphs) => m.columns.expand((c) => c).where(glyphs.contains).length;

void _run(RunnerSim s, StagePad pad) => s
  ..advance(pad)
  ..cues.clear();

/// A Master boss on flat ground.
RunnerSim _fight(int world, {required bool second}) {
  final s = RunnerSim(runOf(_game, world * 5 + 4, master: true));
  s.map
    ..columns.clear()
    ..rail.clear()
    ..alive.clear()
    ..checks.clear()
    ..fossils.clear()
    ..flat(400);
  final b = s.fight = RunnerBoss(s, world);
  if (second) b.hp = b.full ~/ 2;
  return s;
}

void main() {
  checkCampaignExtras(_game);

  test('Master stages: quicker creatures and more in the way; the campaign has not', () {
    for (final stage in _game.spec.stages) {
      final easy = RunnerSim.mapFor(StageRun(stage));
      final hard = RunnerSim.mapFor(StageRun(stage, kind: PlayKind.master));
      expect(_tiles(easy), _tiles(RunnerMap.of(RunnerTracks.routes[stage.index])));
      expect(_tiles(hard), _tiles(RunnerSim.mapFor(StageRun(stage, kind: PlayKind.master))), reason: 'always the same');
      expect(_count(hard, '^vx'), greaterThan(_count(easy, '^vx')), reason: stage.label);
      expect((_count(hard, 'mbo'), _count(hard, 'MBO')), (0, _count(easy, 'mbo')), reason: stage.label);
      expect([hard.length, hard.fossils, hard.checks], [easy.length, easy.fossils, easy.checks]);
    }
    for (final MapEntry(:key, :value) in kMasterCreatures.entries) {
      final (was, now) = (kCreatures[key]!, kCreatures[value]!);
      expect(now.way > was.way || now.bob > was.bob, isTrue, reason: key);
    }
  });

  test('only against the clock gems make her faster, and a bump takes it away', () {
    for (final kind in [PlayKind.campaign, PlayKind.master, PlayKind.trial]) {
      final s = RunnerSim(StageRun(_game.spec.stages[0], kind: kind));
      final slow = s.speed;
      for (var c = 6; c < 16; c++) {
        s.map.set(c, kFloor - 1, '*');
      }
      while (s.hero.x < 16 * kMine) {
        _run(s, StagePad.none);
      }
      expect(s.gems, greaterThanOrEqualTo(10));
      expect(s.speed, kind == PlayKind.trial ? greaterThan(slow * 1.05) : slow);
      s.hurt();
      expect(s.speed, slow);
    }
  });

  test('a sleeping button does not wake up for a finger', () {
    final s = RunnerSim(StageRun(_game.spec.stages[0], kind: PlayKind.room, rule: const StageRule(banned: 1)));
    for (var i = 0; i < 12; i++) {
      _run(s, const StagePad(touching: true, held: 1, pressed: 1));
    }
    expect((s.jumps, s.hero.grounded), (0, true));
    _run(s, const StagePad(touching: true, drag: Offset(0, 12)));
    expect(s.slides, 1);
  });

  test('rooms start at their checkpoint, a senseless one is ignored', () {
    for (final (from, there) in [(0, false), (1, true), (7, false), (-2, false)]) {
      final s = RunnerSim(StageRun(_game.spec.stages[3], kind: PlayKind.room, from: from));
      expect(s.hero.x, there ? s.map.checks[0] * kMine : 30);
      expect(s.checksPassed, there ? 1 : 0);
    }
  });

  for (final (i, r) in _game.spec.rooms.indexed) {
    test('room ${i + 1}, ${r.name}, can be won with three stars', () {
      final bot = RunnerBot(roomOf(_game, i));
      final pads = bot.play();
      expect(pads, isNotNull, reason: bot.stuck);
      final s = RunnerSim(roomOf(_game, i));
      for (final p in pads!) {
        _run(s, p);
      }
      expect((s.won, s.ruleBroken), (true, false));
      expect(s.time, lessThan(r.fast - 1));
    });
  }

  group('Master bosses', () {
    for (var w = 0; w < 6; w++) {
      final name = RunnerBoss.names[w];
      test('$name: one attack more, shorter warnings, and all can be dodged', () {
        for (final second in [false, true]) {
          final plan = _fight(w, second: second).fight!.plan;
          final list = second ? plan.second : plan.first;
          expect(list.where((a) => a == kMasterMoves[w]), hasLength(1));
          expect((second ? kRunnerPlans[w].second : kRunnerPlans[w].first).contains(kMasterMoves[w]), isFalse);
          for (final attack in list) {
            final s = _fight(w, second: second);
            final b = s.fight!..now(attack);
            expect(b.tellSteps, inInclusiveRange(21, second ? 26 : 32));
            final player = RunnerPlayer();
            for (var i = 1; i < b.tellSteps; i++) {
              _run(s, player.next(s));
              expect(b.hazards, isEmpty, reason: 'a warning first');
            }
            var thrown = 0;
            var n = 0;
            while (b.mode != RunnerMode.open && n++ < 900) {
              _run(s, player.next(s));
              if (b.hazards.length > thrown) thrown = b.hazards.length;
            }
            expect(n, lessThan(900), reason: '$attack never ends');
            expect(s.hits, 0, reason: '$attack second=$second');
            if (attack == kMasterMoves[w]) expect(thrown, greaterThan(0));
          }
        }
      });

      test('$name, Master Quest, can be beaten without a hit', () {
        final s = RunnerSim(runOf(_game, w * 5 + 4, master: true))..toBoss();
        final player = RunnerPlayer();
        _run(s, StagePad.none);
        while (!s.won && s.time < 200) {
          _run(s, player.next(s));
        }
        expect((s.won, s.hits), (true, 0));
      });
    }

    test('doing nothing is no way through an extra attack', () {
      for (var w = 0; w < 6; w++) {
        final s = _fight(w, second: false);
        final b = s.fight!..now(kMasterMoves[w]);
        for (var n = 0; b.mode != RunnerMode.open && n < 900; n++) {
          _run(s, StagePad.none);
        }
        expect(s.hits, greaterThan(0), reason: RunnerBoss.names[w]);
      }
    });
  });
}
