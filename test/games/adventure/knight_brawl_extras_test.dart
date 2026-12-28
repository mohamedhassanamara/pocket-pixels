import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_boss.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_extras.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_sim.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/knight_brawl_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import 'knight_brawl_bot.dart';

const _game = KnightBrawlGame();

/// Plays the same run in several ways, until [enough] says yes. Every try is
/// an honest one: the bot can be hurt and only uses what the rule allows.
BrawlSim? _best(StageRun Function() run, bool Function(BrawlSim s) enough, {bool pages = false}) {
  for (final style in BrawlStyle.values) {
    for (final (weapons, crates) in const [(false, false), (true, false), (true, true)]) {
      final s = BrawlSim(run());
      BrawlBot(s, style: style, weapons: weapons, crates: crates, pages: pages).play();
      if (s.won && enough(s)) return s;
    }
  }
  return null;
}

void main() {
  checkCampaignExtras(_game);

  group('Master Quest', () {
    test('every rascal turns into something tougher that still warns', () {
      for (final k in BruiserKind.values) {
        final up = kUpgrades[k]!;
        final old = kRules[k]!;
        expect(up.rules.hp, greaterThan(old.hp), reason: k.name);
        expect(up.rules.windup, greaterThanOrEqualTo(24), reason: k.name);
        expect(up.rules.windup, lessThan(kRules[up.kind]!.windup), reason: k.name);
      }
      final s = BrawlSim(runOf(_game, 0, master: true));
      expect(s.spawn(0, 90, 1).kind, BruiserKind.lancer);
      expect(BrawlSim(runOf(_game, 0)).spawn(0, 90, 1).kind, BruiserKind.grunt);
    });

    test('every upgraded rascal can be avoided by changing lanes', () {
      for (final MapEntry(:key, :value) in kUpgrades.entries) {
        final world = kBruisers.indexWhere((l) => l.contains(key));
        final s = BrawlSim(runOf(_game, world * 5, master: true))
          ..x = 60
          ..crates.clear()
          ..traps.clear()
          ..fights.clear()
          ..locked = true
          ..safeSteps = 0;
        final f = s.spawn(kBruisers[world].indexOf(key), 60 + value.rules.reach - 6, 1)..to(FoeState.windup);
        for (var i = 0; i < 120 && f.state != FoeState.recover; i++) {
          s
            ..advance(i == value.rules.windup - 14 ? const StagePad(y: -1) : StagePad.none)
            ..cues.clear();
        }
        expect(s.hits, 0, reason: key.name);
      }
    });

    test('more traps, always the same ones, and never both lanes closed', () {
      for (final stage in _game.spec.stages) {
        final s = BrawlSim(runOf(_game, stage.index, master: true));
        final plain = BrawlSim(runOf(_game, stage.index));
        expect(s.traps.length, greaterThanOrEqualTo(plain.traps.length + 2), reason: stage.label);
        final again = BrawlSim(runOf(_game, stage.index, master: true));
        expect([for (final t in again.traps) (t.x, t.lane)], [for (final t in s.traps) (t.x, t.lane)]);
        for (final t in s.traps.skip(plain.traps.length)) {
          expect(s.traps.where((o) => !identical(o, t) && (o.x - t.x).abs() < 60), isEmpty, reason: stage.label);
          expect(t.x, greaterThan(kView), reason: stage.label);
          if (s.bossX >= 0) expect(t.x, lessThan(s.bossX), reason: stage.label);
        }
      }
    });

    test('a fair fighter wins every stage with all pages and the time star', () {
      for (final stage in _game.spec.stages) {
        final s = _best(
          () => runOf(_game, stage.index, master: true),
          (s) => CampaignRules.goalsOf(s, found: 0) == Goal.all && s.falls == 0,
          pages: true,
        );
        expect(s, isNotNull, reason: stage.label);
      }
    });

    BrawlSim arena(int world, BrawlAttack attack, double dx, int lane, {required bool second}) {
      final s = BrawlSim(runOf(_game, world * 5 + 4, master: true))
        ..toBoss()
        ..safeSteps = 0
        ..lane = lane
        ..crates.clear();
      s
        ..x = s.camera + dx
        ..y = kLaneY[lane]
        ..fight!.only = attack;
      if (second) s.fight!.hp = s.fight!.plan.hp / 2;
      return s;
    }

    for (final (w, plan) in kMasterPlans.indexed) {
      test('${BrawlBoss.names[w]}: a new attack, shorter warnings, and all of it can be dodged', () {
        final old = {...kBrawlPlans[w].first, ...kBrawlPlans[w].second};
        expect(plan.first, contains(kMasterTricks[w]));
        expect(plan.second, contains(kMasterTricks[w]));
        expect(old, isNot(contains(kMasterTricks[w])));
        for (final (second, list) in [(false, plan.first), (true, plan.second)]) {
          expect(arena(w, list.first, 78, 1, second: second).fight!.tellSteps, inInclusiveRange(21, 35));
          for (final attack in list.toSet()) {
            for (final dx in const [14.0, 40.0, 62.0, 78.0, 104.0, 130.0, 166.0]) {
              for (final lane in const [0, 1]) {
                final s = arena(w, attack, dx, lane, second: second);
                final b = s.fight!;
                var steps = 0;
                while (b.mode != BrawlMode.open && steps++ < 1200) {
                  s
                    ..advance(dodge(s, b))
                    ..cues.clear();
                }
                expect(s.hits, 0, reason: '${attack.name} second=$second from $dx lane $lane');
                expect(steps, lessThan(1200), reason: attack.name);
              }
            }
          }
        }
      });

      test('${BrawlBoss.names[w]}: who stands still is hit by the new attack', () {
        for (final second in const [false, true]) {
          final s = arena(w, kMasterTricks[w], 78, 1, second: second);
          for (var i = 0; i < 700 && s.fight!.mode != BrawlMode.open; i++) {
            s
              ..advance(StagePad.none)
              ..cues.clear();
          }
          expect(s.hits, greaterThan(0));
        }
      });
    }
  });

  test('the bot reaches gold in every time trial from an empty save', () {
    for (final stage in _game.spec.stages) {
      final gold = _game.spec.trial(stage.index).gold;
      final s = _best(() => StageRun(stage, kind: PlayKind.trial), (s) => s.time <= gold);
      expect(s, isNotNull, reason: '${stage.label}: $gold');
    }
  });

  group('challenge rooms', () {
    for (final (i, r) in _game.spec.rooms.indexed) {
      test('${r.name} can be won with three stars', () {
        final s = _best(() => roomOf(_game, i), (s) => s.time <= r.fast, pages: r.rule.allSecrets);
        expect(s, isNotNull);
        expect(s!.ruleBroken, isFalse);
      });
    }

    test('starts at the checkpoint or at the boss, and ignores nonsense', () {
      BrawlSim from(int stage, int from) =>
          BrawlSim(StageRun(_game.spec.stages[stage], kind: PlayKind.room, from: from));
      expect(from(4, 0).x, 40);
      expect(from(0, 1).camera, 5 * kView);
      expect(from(4, 2).camera, from(4, 2).bossX);
      expect([from(0, 2).x, from(0, 7).x], [40, 40]);
      final s = from(4, 2)
        ..advance(StagePad.none)
        ..safeSteps = 0;
      expect(s.fight, isNotNull);
      for (var i = 0; i < 6; i++) {
        s
          ..safeSteps = 0
          ..hurt(0);
      }
      expect((s.falls, s.camera), (1, s.bossX));
      s.advance(StagePad.none);
      expect(s.fight, isNotNull, reason: 'the fight starts again');
    });
  });

  test("in a mirrored stage Petra's picture is tapped where it is seen", () {
    final data = <String, dynamic>{'petra': true};
    final s = BrawlSim(runOf(_game, 0, data: data, master: true))
      // The view has turned a tap on the left of the screen round.
      ..advance(const StagePad(taps: [Offset(180 - 16, 28)]));
    expect(s.hero, 1);
    s.advance(const StagePad(taps: [Offset(16, 28)]));
    expect(s.hero, 1);
  });
}
