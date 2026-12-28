import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_boss.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_extras.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sim.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/hollow_blade_game.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';

const _game = HollowBladeGame();

BladeSim _sim(int stage, {bool master = false}) => BladeSim(runOf(_game, stage, master: master));

BladeSim _with({int stage = 7, int from = 0, Map<String, num> options = const {}}) =>
    BladeSim(StageRun(_game.spec.stages[stage], kind: PlayKind.room, from: from, options: options));

void main() {
  checkCampaignExtras(_game);

  test('every creature is tougher in the Master Quest, and nothing else changes in the campaign', () {
    expect(kBeastUpgrades.keys.toSet(), BeastKind.values.toSet());
    for (final u in kBeastUpgrades.values) {
      expect(u.hp >= 0 && u.speed >= 1 && u.warn <= 1 && u.shots >= 1, isTrue);
      expect(u.warn * 28, greaterThanOrEqualTo(21), reason: 'a warning stays a warning');
    }
    for (var i = 0; i < 30; i++) {
      final (a, b) = (_sim(i), _sim(i, master: true));
      expect(a.map.rooms.every((r) => r.spikes.isEmpty), isTrue);
      for (final r in b.map.rooms) {
        for (final (x, y) in r.spikes) {
          expect((x - 7).abs() > 1 && (y - 6).abs() > 1, isTrue, reason: 'off the lines between doors');
        }
      }
      final letter = a.map.rooms.firstWhere((r) => r.has('1234')).letter;
      a.visit(letter);
      b.visit(letter);
      for (final (n, e) in a.beasts.indexed) {
        expect(e.upgrade, isNull);
        expect(b.beasts[n].hp >= e.hp, isTrue);
        expect(b.beasts[n].kind, kBeastUpgrades[e.kind]!.to);
      }
    }
  });

  test('six new tricks, one per boss, in both phases of Master bosses only', () {
    expect(kMasterAttacks.toSet(), hasLength(6));
    for (var w = 0; w < 6; w++) {
      final p = masterPlan(w);
      expect(p.first, contains(kMasterAttacks[w]));
      expect(p.second, contains(kMasterAttacks[w]));
      for (final usual in kBladePlans) {
        expect([...usual.first, ...usual.second].any(kMasterAttacks.contains), isFalse);
      }
      expect(BladeBoss(_sim(w * 5 + 4, master: true), w).hp, kBladePlans[w].hp + kMasterBoss);
      expect(BladeBoss(_sim(w * 5 + 4), w).hp, kBladePlans[w].hp);
    }
  });

  test('a room can start at the shrine, with what one would have by then', () {
    for (var i = 0; i < 30; i++) {
      final s = _with(stage: i, from: 1);
      expect((s.room.letter, s.checkRoom.letter), ('P', 'P'));
      expect(s.blocked(7, 6), isFalse);
      expect(s.keys, inInclusiveRange(0, 2));
    }
    expect(_with(from: 5).room.letter, 'S', reason: 'there is one shrine only');
  });

  test('hearts, a single tool and darkness can be set', () {
    final s = _with(options: {'hearts': 1, 'tool': 3, 'dark': 1});
    expect((s.hearts, s.maxHearts, s.tool, s.tools.length), (1, 1, Tool.lantern, 1));
    expect(s.dark, isFalse, reason: 'the first room is lit');
    s.visit('c');
    expect(s.dark, isTrue);
    expect(_with().dark, isFalse);
  });

  test('swings, tools, dashes and beaten creatures are counted', () {
    final s = _sim(5);
    for (final button in [1, 4, 8]) {
      s.advance(StagePad(held: button, pressed: button));
      for (var i = 0; i < 40; i++) {
        s.advance(StagePad.none);
      }
    }
    expect(s.counts, {'swings': 1, 'tools': 1, 'dashes': 1, 'beaten': 0, 'rooms': 1});
  });

  test('a last heart lost to a shot among other shots leads back to the start', () {
    final s = _with(options: {'hearts': 1});
    for (var i = 0; i < 3; i++) {
      s.bolts.add(Bolt(s.body.cx, s.body.cy, 1, 0));
    }
    s.advance(StagePad.none);
    expect((s.falls, s.hearts), (1, 1));
  });
}
