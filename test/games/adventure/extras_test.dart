import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/pixel_quest_game.dart';
import 'package:pocket_pixels/games/adventure/shared/adventure_daily.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_state.dart';
import 'package:pocket_pixels/games/adventure/shared/ghost.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

const _stage = StageSpec(index: 3, name: 'x', secrets: 3, targetSeconds: 60);

/// Walks with the pad and counts jumps.
class _Walker extends StageSim {
  _Walker(super.run);

  double x = 0;
  int jumps = 0;

  @override
  int get hearts => 3;
  @override
  int get maxHearts => 3;
  @override
  double get progress => 0;
  @override
  Map<String, int> get counts => {'jumps': jumps};
  @override
  GhostPose get ghostPose => (x: x, y: 5, pose: jumps);

  @override
  void step(StagePad pad) {
    x += pad.x * 2 + pad.drag.dx + pad.taps.length;
    if (pad.aDown) jumps++;
  }
}

_Walker _under(StageRule rule) => _Walker(StageRun(_stage, kind: PlayKind.room, rule: rule));

void main() {
  test('one secret is not called by its plural', () {
    const game = PixelQuestGame();
    expect([game.spec.countSecrets(1), game.spec.countSecrets(3)], ['1 star coin', '3 star coins']);
  });

  group('rules', () {
    const jump = StagePad(held: 1, pressed: 1);

    test('a banned button does nothing', () {
      final s = _under(const StageRule(banned: 1))..advance(jump);
      expect((s.jumps, s.failed), (0, false));
    });

    test('going past a limit loses the stage at once', () {
      final s = _under(const StageRule(most: {'jumps': 1}))..advance(jump);
      expect(s.failed, isFalse);
      s.advance(jump);
      expect((s.failed, s.ruleBroken), (true, true));

      final hurt = _under(const StageRule(maxHits: 0))
        ..hits = 1
        ..advance(StagePad.none);
      expect(hurt.failed, isTrue);
      final fell = _under(const StageRule(maxFalls: 0))
        ..falls = 1
        ..advance(StagePad.none);
      expect(fell.failed, isTrue);
      final late = _under(const StageRule(seconds: 2));
      for (var i = 0; i < 125; i++) {
        late.advance(StagePad.none);
      }
      expect((late.failed, late.frame), (true, 121));
    });

    test('what has to be reached is checked when the stage is won', () {
      final s = _under(const StageRule(allSecrets: true, least: {'jumps': 1}));
      for (final (secrets, jumps, ok) in [(3, 1, false), (7, 0, false), (7, 1, true)]) {
        final t = _under(s.run.rule)
          ..secrets = secrets
          ..jumps = jumps;
        t
          ..won = false
          ..advance(StagePad.none);
        expect(t.failed, isFalse, reason: 'still playing');
        final done = _Winner(t.run)
          ..secrets = secrets
          ..jumps = jumps
          ..advance(StagePad.none);
        expect(done.won, ok);
        expect(done.failed, !ok);
      }
    });

    test('the campaign knows no rules', () {
      final s = _Walker(StageRun(_stage, rule: const StageRule(maxHits: 0)))
        ..hits = 5
        ..advance(StagePad.none);
      expect(s.failed, isFalse);
      expect((s.run.master, s.run.mirrored), (false, false));
      final m = StageRun(_stage, kind: PlayKind.master);
      expect((m.master, m.mirrored), (true, true));
    });
  });

  group('ghosts', () {
    test('a tape gives back the inputs and the places', () {
      final live = _Walker(StageRun(_stage, kind: PlayKind.trial));
      final tape = GhostTape();
      for (var i = 0; i < 500; i++) {
        final pad = GhostTape.rounded(
          StagePad(
            x: i < 200 ? 0.337 : -1,
            held: i % 60 < 9 ? 1 : 0,
            pressed: i % 60 == 0 ? 1 : 0,
            drag: i % 97 == 0 ? const Offset(3.21, -0.4) : Offset.zero,
            taps: i == 300 ? const [Offset(20, 30), Offset(170, 9)] : const [],
          ),
        );
        live.advance(pad);
        tape.add(pad, live.ghostPose);
      }
      final copy = GhostTape.tryDecode(tape.encode())!;
      expect(copy.steps, 500);
      final again = _Walker(StageRun(_stage, kind: PlayKind.trial));
      copy.replay.forEach(again.advance);
      expect((again.frame, again.x, again.jumps), (live.frame, live.x, live.jumps));
      expect(copy.at(0)!.x, 4);
      expect(copy.at(202)!.x, greaterThan(copy.at(100)!.x));
      expect(copy.at(500), isNull, reason: 'the run is over');
      expect(tape.encode().length, lessThan(3000));
    });

    test('a broken tape is ignored', () {
      for (final bad in [null, '', 'x', '12 %% !!', '3 AAA=']) {
        expect(GhostTape.tryDecode(bad), isNull);
      }
    });
  });

  test('medals and the board of the five best times', () {
    const t = TrialTimes(40);
    expect([t.gold, t.silver, t.bronze], [40, 50, 64]);
    expect(
      [
        for (final s in [39.9, 40.0, 50.0, 64.0, 64.1]) t.medal(s),
      ],
      [3, 3, 2, 1, 0],
    );
    final c = CampaignState();
    expect(
      [
        for (final ms in [900, 800, 850, 850, 1000, 1100, 700]) CampaignRules.recordTrial(c, 4, ms),
      ],
      [
        1, 1, 2, 3, 5, 0, 1, //
      ],
    );
    expect(c.boards[4], [700, 800, 850, 850, 900]);
    expect(formatExact(65420), '1:05.42');
  });

  test('Master stars are kept apart, also in the save', () {
    final c = CampaignState()..goals[3] = 1;
    final sim = _Walker(StageRun(_stage, kind: PlayKind.master))
      ..secrets = 7
      ..won = true;
    expect(CampaignRules.recordMaster(c, sim), Goal.all);
    c
      ..masterSeen = true
      ..boards[2] = [1200, 1300];
    final back = CampaignState.fromJson(jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>);
    expect((back.goals[3], back.masterGoals[3], back.masterSecrets[3], back.masterSeen), (1, 7, 7, true));
    expect(back.boards, {
      2: [1200, 1300],
    });

    const next = StageSpec(index: 4, name: 'y', secrets: 1, targetSeconds: 60);
    expect(CampaignRules.isMasterUnlocked(back, next), isFalse, reason: 'the ending comes first');
    back.endingSeen = true;
    expect(CampaignRules.isMasterUnlocked(back, next), isTrue);
    expect(CampaignRules.isMasterUnlocked(back, _stage), isFalse);
  });

  group('the daily stage', () {
    test('is one the player has reached, and stays the same all day', () {
      final p = PlayerProfile();
      p.campaign('star_courier').goals.addAll({for (var i = 0; i < 12; i++) i: 1});
      final stages = <String>{};
      for (var d = 1; d <= 31; d++) {
        final a = AdventureDaily.of(p, gameRegistry, 20261200 + d);
        final b = AdventureDaily.of(p, gameRegistry, 20261200 + d);
        expect((a.game.id, a.stage.index, a.twist), (b.game.id, b.stage.index, b.twist));
        expect(CampaignRules.isUnlocked(p.peekCampaign(a.game.id), a.stage), isTrue);
        stages.add('${a.game.id}${a.stage.index}');
      }
      expect(stages.length, greaterThan(8));
    });

    test('has every rule once in a while', () {
      expect({for (var d = 1; d <= 28; d++) AdventureDaily.twistOf(20261200 + d)}, hasLength(DailyTwist.values.length));
      expect(DailyTwist.brisk.ruleFor(_stage).seconds, 120);
    });
  });

  test('a mirrored picture keeps its text readable', () {
    final log = <String>[];
    final rec = PictureRecorder();
    final canvas = Canvas(rec);
    Offset place(double x) {
      final m = canvas.getTransform();
      return Offset(m[0] * x + m[12], m[0]);
    }

    Mirror.upright(canvas, 10, 20, () => log.add('${place(10)}'));
    Mirror.paint(canvas, () {
      log.add('${place(10)}');
      Mirror.upright(canvas, 10, 20, () => log.add('${place(10)}'));
      Mirror.whole(canvas, () => log.add('${place(10)}'));
    });
    rec.endRecording().dispose();
    expect(log, [
      '${const Offset(10, 1)}',
      '${const Offset(170, -1)}',
      '${const Offset(150, 1)}',
      '${const Offset(10, 1)}',
    ]);
    expect(Mirror.on, isFalse);
  });
}

/// Is won by its first step.
class _Winner extends _Walker {
  _Winner(super.run);

  @override
  void step(StagePad pad) => won = true;
}
