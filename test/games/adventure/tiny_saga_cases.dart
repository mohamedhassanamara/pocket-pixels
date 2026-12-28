import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_battle.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_foes.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_map.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_rules.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/tiny_saga_game.dart';

import '../../helpers/campaign_harness.dart';
import '../../helpers/parts.dart';
import '../../helpers/saga_bot.dart';

const _game = TinySagaGame();

SagaSim _sim([int stage = 0, Map<String, dynamic>? data]) => SagaSim(runOf(_game, stage, data: data));

void _run(SagaSim s, int steps, [StagePad pad = StagePad.none]) {
  for (var i = 0; i < steps; i++) {
    s
      ..advance(pad)
      ..cues.clear();
  }
}

/// A battle with the band number [band], ready for the first choice.
SagaSim _battle(int stage, {int band = 0, Map<String, dynamic>? data}) {
  final s = _sim(stage, data)..meetFirst(band);
  _run(s, 1);
  while (s.battle!.phase != BattlePhase.choose) {
    if (s.battle!.strike case final k? when k.timer == k.ring - 1) {
      _run(s, 1, const StagePad(pressed: 1));
    } else {
      _run(s, 1);
    }
  }
  return s;
}

extension on SagaSim {
  void meetFirst(int band) => meet(bands[band]);
}

void tinySagaCases(Part part) {
  final test = part.test;
  checkCampaignData(_game);
  checkCampaignOnScreen(_game);
  checkCampaignDrawing(
    _game,
    steps: 700,
    prepare: (sim) {
      final s = sim as SagaSim;
      if (s.stage.index.isEven) s.meet(s.bands.last);
    },
  );

  group('maps', () {
    test('places are well formed', () {
      SagaMaps.places.forEach((name, rows) {
        expect(rows.length, kPlaceHigh, reason: name);
        for (final r in rows) {
          expect(r.length, kPlaceWide, reason: '$name: $r');
          expect(r, matches(RegExp(r'^[#.w"~AIPVFCSKDEMXB]+$')), reason: name);
        }
      });
      expect(SagaMaps.stages.length, 35);
    });

    test('everything in every stage can be reached, the way out only with the key', () {
      for (final (i, plan) in SagaMaps.stages.indexed) {
        final map = SagaMap(plan);
        final why = 'map $i';
        for (final r in plan) {
          expect(r.length, plan.first.length, reason: why);
        }
        final boss = i == 34 || (i < 30 && i % 5 == 4);
        expect((map.boss != null, map.exit != null, map.key != null), (boss, !boss, !boss), reason: why);
        if (i < 30) expect(map.secrets.length, boss ? 1 : 3, reason: why);
        expect(map.shop, isNotNull, reason: why);
        expect(map.inn != null || map.fires.isNotEmpty, isTrue, reason: why);
        for (final t in [...map.secrets, ...map.chests, ...map.foes, ?map.key, ?map.exit, ?map.boss]) {
          expect(SagaBot.way(map, map.start, t), isNotNull, reason: '$why $t');
        }
        for (final t in [...map.fires, ...map.folk, ?map.shop, ?map.inn]) {
          expect(SagaBot.way(map, map.start, t, beside: true), isNotNull, reason: '$why $t');
        }
        if (map.key == null) continue;
        // Neither the key nor a note may lie behind the gate.
        for (var y = 0; y < map.high; y++) {
          for (var x = 0; x < map.wide; x++) {
            if (map.at(x, y) == 'D') map.cells[y][x] = '#';
          }
        }
        expect(SagaBot.way(map, map.start, map.exit!), isNull, reason: why);
        for (final t in [map.key!, ...map.secrets]) {
          expect(SagaBot.way(map, map.start, t), isNotNull, reason: '$why $t');
        }
      }
    });
  });

  group('rules', () {
    test('damage grows with power and shrinks with defence', () {
      expect(damage(power: 40, defence: 0), 40);
      expect(damage(power: 40, defence: 40), 20);
      expect(damage(power: 40, defence: 40, skill: 2), 40);
      expect(damage(power: 1, defence: 999), 1);
      expect(damage(power: 100, defence: 0, roll: 0), 92);
      expect(damage(power: 100, defence: 0, roll: 1), 108);
    });

    test('elements, timing and protection', () {
      expect(elementFactor(Element.fire, weak: Element.fire), 1.6);
      expect(elementFactor(Element.fire, weak: Element.leaf, strong: Element.fire), 0.5);
      expect(elementFactor(Element.none, weak: Element.none), 1);
      expect(damage(power: 100, defence: 0, attack: Timing.good), 125);
      expect(damage(power: 100, defence: 0, attack: Timing.perfect), 150);
      expect(damage(power: 100, defence: 0, block: Timing.good), 50);
      expect(damage(power: 100, defence: 0, block: Timing.perfect), 0);
      expect(damage(power: 100, defence: 0, guards: true), 50);
      expect(damage(power: 100, defence: 0, wall: true), 55);
    });

    test('levels, skills and the save', () {
      final p = Party();
      final h = p.heroes.first;
      expect(h.learn(xpFor(1) - 1), isFalse);
      h.hp = 3;
      expect(h.learn(1), isTrue);
      expect((h.level, h.xp, h.hp), (2, 0, h.maxHp));
      h.learn(100000);
      expect(h.level, kMaxLevel);
      for (final k in p.heroes) {
        expect(k.kind.skills.length, 4);
        k.level = 14;
        expect(k.skills.length, 4, reason: k.kind.name);
      }
      p
        ..coins = 77
        ..bag[Item.tea] = 5;
      p.heroes[1].weapon = 3;
      final data = <String, dynamic>{};
      p.save(data);
      final q = Party.of(data);
      expect((q.coins, q.bag[Item.tea], q.heroes[1].weapon, q.heroes[0].level), (77, 5, 3, 14));
      // Broken data does no harm.
      expect(Party.of({'party': 'x'}).coins, 30);
      expect(
        Party.of({
          'party': {
            'heroes': [
              [999, -4, 99, null],
            ],
          },
        }).heroes.first.weapon,
        kMaxGear,
      );
    });

    test("every element is somebody's weakness in every world", () {
      for (final w in kFoes) {
        expect({for (final f in w) f.weak}.length, greaterThan(1));
        for (final f in w) {
          expect(f.weak == f.strong, isFalse, reason: f.name);
        }
      }
    });
  });

  group('battles', () {
    test('a press as the ring closes counts, mashing does not', () {
      int hit(int? at, {bool mash = false}) {
        final s = _battle(0);
        final b = s.battle!;
        b.menu!.choose('ATTACK');
        final foe = b.foes.first;
        b.menu?.items.first.pick();
        final before = foe.hp;
        final k = b.strike!;
        while (b.strike != null) {
          _run(s, 1, StagePad(pressed: (mash && k.timer.isOdd) || k.timer + 1 == at ? 1 : 0));
        }
        return before - foe.hp;
      }

      final plain = hit(null);
      expect(hit(44), greaterThan(plain));
      expect(hit(44), greaterThanOrEqualTo(hit(37)));
      expect(hit(20), plain);
      expect(hit(null, mash: true), plain);
    });

    test('every move of every foe can be dodged', () {
      for (final kind in [
        for (final w in kFoes) ...w,
        for (final b in [...kSagaBosses, kFirstEcho]) ...[b.first, b.second],
      ]) {
        for (final m in kind.moves.where((m) => !m.gather && m.heal == 0)) {
          final s = _sim();
          final foe = FoeFighter(FoeKind(kind.name, weak: kind.weak, moves: [m]), 5);
          final b = SagaBattle(s, s.party, [foe], seed: 3);
          // Everybody guards until the foe has had its turn.
          var struck = false;
          for (var i = 0; i < 1500 && !(struck && b.strike == null); i++) {
            final k = b.strike;
            struck |= k != null;
            if (b.phase == BattlePhase.choose) b.menu!.choose('GUARD');
            b.step(StagePad(pressed: k != null && k.timer == k.ring - 1 ? 1 : 0));
          }
          expect(struck, isTrue);
          expect(s.party.heroes.every((h) => h.hp == h.maxHp), isTrue, reason: '${kind.name}: ${m.name}');
          expect(b.perfects, m.times, reason: m.name);
        }
      }
    });

    test('bosses change weakness and moves at half strength', () {
      expect({for (final b in kSagaBosses) b.name}.length, 6);
      for (final (w, who) in kSagaBosses.indexed) {
        final s = _battle(w * 5 + 4, band: _sim(w * 5 + 4).bands.length - 1);
        final b = s.battle!;
        final foe = b.boss!;
        expect(foe.name, who.name);
        expect({for (final m in who.first.moves) m.name}.length, greaterThanOrEqualTo(3));
        expect({for (final m in who.second.moves) m.name}.length, greaterThanOrEqualTo(4));
        expect(who.second.weak, isNot(who.first.weak));
        b.menu!.choose('GUARD');
        _run(s, 1);
        expect(foe.second, isFalse);
        foe.hp = foe.maxHp ~/ 2;
        for (var i = 0; i < 200 && !foe.second; i++) {
          _run(s, 1);
        }
        expect(foe.second, isTrue, reason: who.name);
        expect(foe.kind.weak, who.second.weak);
      }
    });

    test('skills cost MP, heal, protect and hit weak spots', () {
      final s = _battle(20);
      final b = s.battle!;
      final h = b.active!;
      expect(h.name, 'Lark');
      final mp = h.state.mp;
      b.menu!
        ..choose('SKILL')
        ..step(StagePad.none);
      b.menu!.choose('Lullaby');
      while (b.strike != null) {
        _run(s, 1);
      }
      expect(h.state.mp, mp - 4);
      expect(b.foes.every((f) => f.soft > 0 && f.boost < 1), isTrue);
    });

    test('a lost battle leads back to the bed with everything that was earned', () {
      final s = _battle(3);
      s.party.coins = 55;
      s.party.bag[Item.bun] = 0;
      final level = s.party.heroes.first.level;
      for (final h in s.party.heroes) {
        h.hp = 0;
      }
      s.battle!.menu!.choose('GUARD');
      for (var i = 0; i < 400 && s.battle != null; i++) {
        _run(s, 1);
      }
      expect((s.battle, s.falls, s.party.coins, s.party.heroes.first.level), (null, 1, 55, level));
      expect((s.party.bag[Item.bun], s.party.heroes.first.hp), (3, s.party.heroes.first.maxHp));
      expect(s.tile, s.map.start);
    });
  });

  group('on the road', () {
    test('shop, bed and somebody to talk to', () {
      final s = _sim();
      final bot = SagaBot(s);
      s.party.coins = 200;
      s.party.heroes.first.hp = 1;
      bot.goShopping();
      expect(s.party.heroes.every((h) => h.weapon == 1), isTrue);
      expect(s.party.coins, lessThan(100));
      expect(bot.use(s.map.inn!), isTrue);
      expect(s.menu!.choose('SLEEP'), isTrue);
      expect(s.party.heroes.first.hp, s.party.heroes.first.maxHp);
      expect(s.lit, s.map.inn);
      _run(s, 20);
      _run(s, 1, const StagePad(pressed: 1));
      expect(bot.use(s.map.folk.first), isTrue);
      expect(s.talk, isNotEmpty);
    });

    test('menus work with the pad and with taps', () {
      final s = _battle(0);
      final b = s.battle!;
      _run(s, 1, const StagePad(y: 1));
      expect(b.menu!.index, 1);
      _run(s, 8);
      _run(s, 1, const StagePad(pressed: 1));
      expect(b.menu!.title, contains('skills'));
      _run(s, 8);
      _run(s, 1, const StagePad(pressed: 2));
      expect(b.menu!.items.first.label, 'ATTACK');
      _run(s, 1, const StagePad(taps: [Offset(60, 176 + 12 + 3 * 11 + 5)]));
      expect(b.active!.guards || b.phase == BattlePhase.pause, isTrue);
    });

    test('who skips ahead gets a party that can cope', () {
      final s = _sim(24);
      expect(s.party.heroes.every((h) => h.level >= 14 && h.weapon >= 4), isTrue);
      final old = <String, dynamic>{};
      (Party()..heroes.first.level = 30).save(old);
      expect(_sim(24, old).party.heroes.first.level, 30);
    });
  });

  group('the whole saga', () {
    // From meeting two rings of three to none at all.
    for (final (every, falls) in [(2, 0), (3, 2), (0, 12)]) {
      test('can be played through, meeting ${every == 0 ? 'no ring' : 'one ring in $every'}', () {
        final data = <String, dynamic>{};
        var fell = 0;
        for (final stage in [..._game.spec.stages, ..._game.spec.postStages]) {
          final s = SagaSim(StageRun(stage, data: data));
          expect(
            SagaBot(s, every: every).play(notes: every == 2),
            isNull,
            reason: stage.label,
          );
          fell += s.falls;
          if (every != 2 || stage.isPost) continue;
          expect(s.secrets, (1 << stage.secrets) - 1, reason: stage.label);
          expect(s.time, inInclusiveRange(60, stage.targetSeconds.toDouble()), reason: stage.label);
        }
        expect(fell, lessThanOrEqualTo(falls));
        expect(Party.of(data).heroes.first.level, greaterThan(17));
      });
    }

    test('every boss falls to a party that only just caught up, with gear from the shop', () {
      for (var w = 0; w < 6; w++) {
        final s = _sim(w * 5 + 4);
        for (final h in s.party.heroes) {
          h
            ..weapon = s.tier
            ..armour = s.tier;
        }
        s
          ..meet(s.bands.last)
          ..advance(StagePad.none);
        SagaBot(s).fight();
        expect((s.won, s.falls), (true, 0), reason: kSagaBosses[w].name);
      }
    });
  });
}
