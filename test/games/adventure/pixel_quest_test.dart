import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/pixel_quest_game.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_boss.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_hero.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_map.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sim.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_page.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

import '../../helpers/campaign_harness.dart';
import '../../helpers/game_harness.dart';
import 'pixel_quest_bot.dart';

const _game = PixelQuestGame();
const _jump = StagePad(held: 1, pressed: 1);
const _hold = StagePad(held: 1);

QuestHero _onGround({double x = 60}) {
  final row = List.filled(40, '.');
  final map = QuestMap([
    for (var y = 0; y < QuestMap.height; y++)
      if (y >= QuestMap.height - 2) ('#' * 20 + '.' * 20).split('') else [...row],
  ]);
  final h = QuestHero(map)..place(x, (QuestMap.height - 2) * kTile);
  for (var i = 0; i < 3; i++) {
    h.step(StagePad.none);
  }
  return h;
}

/// Highest point of a jump held for [hold] steps.
double _height(int hold) {
  final h = _onGround();
  final start = h.body.y;
  var top = start;
  h.step(_jump);
  for (var i = 1; i < 90; i++) {
    h.step(i < hold ? _hold : StagePad.none);
    if (h.body.y < top) top = h.body.y;
  }
  return start - top;
}

void main() {
  checkCampaignData(_game);
  checkCampaignOnScreen(_game);
  checkCampaignDrawing(_game);

  testWidgets('thumbs on the border below the picture play too, but not during a pause', (t) async {
    await pumpGame(t, _game);
    await skipScenes(t);
    final view = t.state<StageViewState>(find.byType(StageView));
    final box = t.getRect(find.byType(StageView));
    final scale = box.width / 180;
    final g = view.pad.geometry;
    Offset below(double x) => Offset(box.left + x * scale, box.bottom + 6);

    final walk = await t.startGesture(below(g.padCenter.dx + 14), pointer: 7);
    final jump = await t.startGesture(below(g.button(0).dx), pointer: 8);
    expect(view.pad.direction, (1, 0));
    expect(view.pad.held, 1);
    await walk.up();
    await jump.up();
    expect(view.pad.direction, (0, 0));
    expect(view.pad.held, 0);

    await t.binding.handlePopRoute();
    await t.pump();
    expect(view.scope.paused.value, isTrue);
    final late = await t.startGesture(below(g.button(0).dx), pointer: 9);
    expect(view.pad.held, 0);
    await late.up();
  });

  group('movement', () {
    test('jump height depends on how long A is held', () {
      expect(_height(1), inInclusiveRange(8, 26));
      expect(_height(9), greaterThan(_height(1) + 6));
      expect(_height(60), inInclusiveRange(48, 56));
    });

    test('a jump just after leaving a ledge still works, a late one does not', () {
      for (final (late, works) in [(4, true), (12, false)]) {
        final h = _onGround(x: 20 * kTile - 6);
        while (h.grounded) {
          h.step(const StagePad(x: 1));
        }
        for (var i = 0; i < late; i++) {
          h.step(const StagePad(x: 1));
        }
        expect(h.step(const StagePad(x: 1, held: 1, pressed: 1)).jumped, works, reason: '$late steps late');
      }
    });

    test('a jump pressed just before landing is kept', () {
      for (final (early, works) in [(5, true), (16, false)]) {
        final h = _onGround()..step(_jump);
        var steps = 0;
        // Finds out how long a tapped jump lasts, then presses early.
        final probe = _onGround()..step(_jump);
        do {
          probe.step(StagePad.none);
          steps++;
        } while (!probe.grounded);
        var again = false;
        for (var i = 1; i <= steps + 3; i++) {
          again |= h.step(i == steps - early ? _jump : StagePad.none).jumped;
        }
        expect(again, works, reason: '$early steps early');
      }
    });

    test('speed builds up and slides off; ice slides longer', () {
      final h = _onGround()..step(const StagePad(x: 1));
      expect(h.body.vx, inExclusiveRange(1, 30));
      for (var i = 0; i < 20; i++) {
        h.step(const StagePad(x: 1));
      }
      expect(h.body.vx, QuestHero.speed);
      h.step(StagePad.none);
      expect(h.body.vx, inExclusiveRange(40, QuestHero.speed));
      int slide(String tile) {
        final s = _onGround();
        for (var x = 0; x < 20; x++) {
          s.map.set(x, QuestMap.height - 2, tile);
        }
        s.body.vx = 90;
        var n = 0;
        while (s.body.vx.abs() > 1 && n < 200) {
          s.step(StagePad.none);
          n++;
        }
        return n;
      }

      expect(slide('i'), greaterThan(slide('#') * 2));
    });
  });

  group('stage rules', () {
    QuestSim sim([int stage = 0]) => QuestSim(runOf(_game, stage));

    test('stomping, being hit, power and hearts', () {
      final s = sim();
      final foe = s.foes.first;
      s.hero.place(foe.body.x, foe.body.y + 3);
      s.body.vy = 100;
      s.step(StagePad.none);
      expect(foe.gone, isTrue);
      expect(s.body.vy, lessThan(0), reason: 'bounces off');
      s
        ..power = QuestPower.big
        ..hurt();
      expect((s.hearts, s.power, s.hits), (3, QuestPower.small, 1));
      s.hurt();
      expect(s.hits, 1, reason: 'safe for a moment');
      s
        ..safeSteps = 0
        ..hurt();
      expect(s.hearts, 2);
    });

    test('losing every heart goes back to the checkpoint, not to the start', () {
      final s = sim();
      final (cx, _) = s.map.find('C').first;
      s.hero.place(cx * kTile, QuestSim.floorY);
      s.step(StagePad.none);
      s.hero.place((cx + 30) * kTile, 40);
      for (var i = 0; i < 3; i++) {
        s
          ..safeSteps = 0
          ..hurt();
      }
      expect(s.falls, 1);
      expect(s.hearts, 3);
      expect(s.body.x, closeTo(cx * kTile, 1));
    });

    test('the last heart may go to a shot', () {
      final s = sim();
      s.shots.addAll([for (var i = 0; i < 3; i++) Shot(s.body.cx, s.body.cy, 0, 0)]);
      s
        ..hurt()
        ..safeSteps = 0
        ..hurt()
        ..safeSteps = 0
        ..advance(StagePad.none);
      expect((s.falls, s.hearts, s.shots.length), (1, 3, 0));
    });

    test('blocks give coins and power, sparks need the bloom', () {
      final s = sim();
      final (px, py) = s.map.find('P').first;
      s.hero.place(px * kTile + 2, (py + 4) * kTile);
      s.hero.grounded = true;
      s.advance(_jump);
      for (var i = 0; i < 200 && s.power == QuestPower.small; i++) {
        final item = s.items.isEmpty ? null : s.items.first.body;
        final dx = item == null ? 0.0 : (item.cx - s.body.cx);
        s.advance(StagePad(x: dx.abs() < 2 ? 0 : dx.sign, held: i < 20 ? 1 : 0));
      }
      expect(s.map.at(px, py), 'U');
      expect(s.power, QuestPower.big);
      s.advance(const StagePad(held: 2, pressed: 2));
      expect(s.shots.where((x) => x.friendly), isEmpty);
      s
        ..power = QuestPower.spark
        ..advance(const StagePad(held: 2, pressed: 2));
      expect(s.shots.where((x) => x.friendly).length, 1);
    });

    test('the bell ends the stage and star coins become star bits', () {
      final s = sim();
      for (final (x, y) in s.map.find('*')) {
        s.hero.place(x * kTile, (y + 1) * kTile);
        s.step(StagePad.none);
      }
      expect(s.secrets, 7);
      s.hero.place((s.bellAt + 1) * kTile, QuestSim.floorY);
      for (var i = 0; i < 100; i++) {
        s.advance(StagePad.none);
      }
      expect(s.won, isTrue);
      expect(CampaignRules.goalsOf(s, found: 0), 7);
    });

    test('moving platforms carry the hero', () {
      final s = sim(2);
      final m = s.movers.first;
      s.hero.place(m.x + 14, m.y);
      final from = m.x;
      for (var i = 0; i < 60; i++) {
        s.advance(StagePad.none);
      }
      expect((m.x - from).abs(), greaterThan(8));
      expect(s.body.x - m.x, closeTo(14, 1.5));
      expect(s.hits, 0);
    });
  });

  group('bosses', () {
    QuestSim fight(int world, {double at = 90, QuestAttack? only, int? hp}) {
      final s = QuestSim(runOf(_game, world * 5 + 4))..enterArena(at: at);
      s.fight!
        ..only = only
        ..hp = hp ?? s.fight!.hp;
      return s;
    }

    test('six fights, each with three or more attacks and its own mix', () {
      final mixes = <String>{};
      for (final p in kBossPlans) {
        final kinds = {...p.first, ...p.second};
        expect(kinds.length, greaterThanOrEqualTo(3));
        mixes.add((kinds.map((k) => k.index).toList()..sort()).join(','));
      }
      expect(mixes.length, 6);
    });

    test('a tell comes before every attack and lasts long enough to react', () {
      for (var w = 0; w < 6; w++) {
        final s = fight(w);
        var tell = 0;
        var last = BossMode.enter;
        for (var i = 0; i < 1500; i++) {
          s
            ..safeSteps = 60
            ..advance(StagePad.none);
          s.cues.clear();
          final m = s.fight!.mode;
          if (m == BossMode.tell) tell++;
          if (m == BossMode.act && last != BossMode.act) {
            expect(tell, greaterThanOrEqualTo(30), reason: 'world ${w + 1}');
            tell = 0;
          }
          last = m;
        }
      }
    });

    test('phase two starts at half strength, and stomps win the fight', () {
      for (var w = 0; w < 6; w++) {
        final s = fight(w);
        final b = s.fight!;
        final full = b.hp;
        var guard = 0;
        while (!s.won && guard++ < 20000) {
          expect(b.second, b.hp * 2 <= full);
          s.safeSteps = 60;
          if (b.weak) {
            s.hero.place(b.x - 4, b.y - QuestBoss.tall + 2);
            s.body.vy = 120;
          }
          s.advance(StagePad.none);
          s.cues.clear();
        }
        expect(s.won, isTrue, reason: 'world ${w + 1}');
        expect(b.hp, 0);
      }
    });

    test('losing against a boss restarts the fight in front of the arena', () {
      final s = fight(0);
      for (var i = 0; i < 3; i++) {
        s
          ..safeSteps = 0
          ..hurt();
      }
      expect(s.fight, isNull);
      expect(s.body.x, lessThan(s.arenaX));
      expect(s.map.solid((s.arenaX / kTile).floor(), 10), isFalse, reason: 'the gate opens again');
    });

    for (var w = 0; w < 6; w++) {
      test('every attack of ${QuestBoss.names[w]} can be dodged from anywhere', () {
        final plan = kBossPlans[w];
        for (final attack in {...plan.first, ...plan.second}) {
          for (final hp in [if (plan.first.contains(attack)) plan.hp, if (plan.second.contains(attack)) plan.hp ~/ 2]) {
            for (final at in const [40.0, 90.0, 150.0]) {
              final ok = canDodge(
                () => fight(w, at: at, only: attack, hp: hp),
                kDodges,
                steps: 700,
                until: (s) => (s as QuestSim).fight?.weak ?? false,
              );
              expect(ok, isTrue, reason: '${attack.name} at $at with $hp left');
            }
          }
        }
      });
    }
  });
}
