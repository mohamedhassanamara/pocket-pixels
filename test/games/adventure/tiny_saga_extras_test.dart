import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/mirror.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/fx.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_battle.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_extras.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_foes.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_menu.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_rules.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/tiny_saga_game.dart';

import '../../helpers/campaign_harness.dart';
import '../../helpers/saga_bot.dart';

const _game = TinySagaGame();

SagaSim _master([int stage = 0, Map<String, dynamic>? data]) => SagaSim(runOf(_game, stage, data: data, master: true));

/// One foe that only knows [m] has its turns while everybody guards. Calls
/// [each] before every step, which says whether to press.
(SagaSim, SagaBattle) _oneMove(FoeKind kind, Move m, bool Function(SagaBattle b) each, {SagaBoss? boss}) {
  final s = _master();
  final foe = FoeFighter(
    FoeKind(kind.name, weak: kind.weak, strong: kind.strong, moves: [m]),
    5,
    boss: boss,
  );
  final b = SagaBattle(s, s.party, [foe], seed: 3);
  var acted = false;
  for (var i = 0; i < 1500 && !(acted && b.strike == null); i++) {
    if (b.phase == BattlePhase.choose) b.menu!.choose('GUARD');
    b.step(StagePad(pressed: each(b) ? 1 : 0));
    acted |= b.strike != null || foe.turn > 0;
  }
  return (s, b);
}

bool _meets(SagaBattle b) => b.strike != null && b.strike!.timer == b.strike!.ring - 1;

void main() {
  checkCampaignExtras(_game);

  group('Master foes', () {
    test('everybody learned one more move and got stronger', () {
      for (final (w, world) in kFoes.indexed) {
        for (final (i, k) in world.indexed) {
          final m = kMasterFoes[w][i];
          expect((m.name, m.weak, m.moves.length), (k.name, k.weak, k.moves.length + 1));
          expect(m.moves.last.trick, isNot(Trick.none), reason: k.name);
          expect(m.atk, greaterThan(k.atk));
          expect(m.hp, greaterThan(k.hp));
        }
      }
      expect({for (final t in kMasterTricks) t.trick}.length, 6, reason: 'every boss has a trick of its own');
      for (final (i, b) in kMasterBosses.indexed) {
        expect(b.first.moves, contains(kMasterTricks[i]));
        expect(b.second.moves.first, kMasterTricks[i]);
        expect(b.first.moves.length, kSagaBosses[i].first.moves.length + 1);
      }
    });

    test('every ring of every Master foe and boss gives time and can be met', () {
      for (final (kind, boss) in [
        for (final w in kMasterFoes)
          for (final k in w) (k, null),
        for (final b in kMasterBosses) ...[(b.first, b), (b.second, b)],
      ]) {
        for (final m in kind.moves.where((m) => m.strikes)) {
          var least = 999;
          final (s, b) = _oneMove(kind, m, (b) {
            if (b.strike case final k?) least = k.ring < least ? k.ring : least;
            return _meets(b);
          }, boss: boss);
          expect(s.party.heroes.every((h) => h.hp == h.maxHp && h.mp == h.maxMp), isTrue, reason: m.name);
          expect(b.perfects, m.times, reason: '${kind.name}: ${m.name}');
          expect(least, inInclusiveRange(21, 70), reason: m.name);
          expect(s.hits, 0);
          final (missed, _) = _oneMove(kind, m, (_) => false, boss: boss);
          expect(missed.hits, greaterThan(0), reason: m.name);
        }
      }
    });

    test('feints wait, hushes hide, hurries hurry', () {
      Strike strike(Trick t) => Strike(_foe(), 'x', const [], (_) {}, ring: 60, trick: t);
      final feint = strike(Trick.feint);
      final seen = [for (feint.timer = 0; feint.timer <= 60; feint.timer++) feint.seen!];
      expect(seen.where((l) => l == Strike.feintAt).length, greaterThan(10));
      expect(seen.last, 0);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], lessThanOrEqualTo(seen[i - 1]));
      }
      final hush = strike(Trick.hush)..timer = 40;
      expect(hush.seen, 20);
      hush.timer = 52;
      expect(hush.seen, isNull);
      final plain = strike(Trick.none)..timer = 52;
      expect(plain.seen, 8);
      final rings = <int>{};
      _oneMove(kFoes[0][2], kMasterMoves['Bumblebrum']!, (b) {
        if (b.strike case final k?) rings.add(k.ring);
        return false;
      });
      expect(rings.length, 3);
    });

    test('a hush is counted aloud in even steps', () {
      final ticks = <int>[];
      _oneMove(kFoes[5][0], kMasterMoves['Mumble']!, (b) {
        final k = b.strike;
        if (k != null && b.sim.cues.any((c) => c.count == 0 && c.text == null)) ticks.add(k.ring - k.timer);
        b.sim.cues.clear();
        return false;
      });
      expect(ticks.where((t) => t > 0 && t < 40), [36, 24, 12]);
    });

    test('sap takes MP, a shell holds, the tide turns the weak spot', () {
      final (s, _) = _oneMove(kFoes[1][1], kMasterMoves['Reedling']!, (_) => false);
      expect(s.party.heroes.where((h) => h.mp < h.maxMp).length, 1);

      int blow({required bool shell}) {
        final s = _master()..meet(_master().bands.first);
        final b = s.battle!;
        final foe = b.foes.first..shell = shell ? 9 : 0;
        while (b.phase != BattlePhase.choose) {
          s.advance(StagePad(pressed: _meets(b) ? 1 : 0));
        }
        final before = foe.hp;
        b.menu!.choose('ATTACK');
        b.menu?.items.first.pick();
        while (b.strike != null) {
          s.advance(StagePad.none);
        }
        return before - foe.hp;
      }

      expect(blow(shell: true), lessThan(blow(shell: false) * 0.6));
      final (_, shut) = _oneMove(kFoes[0][0], kMasterMoves['Crumbler']!, (_) => false);
      expect(shut.foes.first.shell, greaterThan(0));
      final (_, tide) = _oneMove(kFoes[4][1], kMasterMoves['Brinelet']!, (_) => false);
      final k = tide.foes.first.kind;
      expect(k.weak, isNot(kFoes[4][1].weak));
      expect(k.weak, isNot(k.strong));
    });

    test('foes keep up with a strong party, and a weak one is raised', () {
      final p = Party();
      expect(_master(29).party.heroes.every((h) => h.level == kMasterFloor && h.weapon == 5), isTrue);
      for (final h in p.heroes) {
        h.level = 34;
      }
      final data = <String, dynamic>{};
      p.save(data);
      expect(_master(29, data).level, greaterThan(_master(29).level));
      expect(_master(0, data).party.heroes.first.level, 34);
      expect(SagaSim(runOf(_game, 0)).brambles, isEmpty);
    });
  });

  group('Master maps', () {
    test('one more group and brambles that can always be walked around', () {
      for (final stage in _game.spec.stages) {
        final s = _master(stage.index);
        final map = s.map;
        expect(s.bands.length, SagaSim(runOf(_game, stage.index)).bands.length + 1, reason: stage.label);
        expect(s.brambles.length, 6 + stage.world, reason: stage.label);
        expect(_master(stage.index).brambles, s.brambles, reason: 'always the same');
        for (final t in [...map.secrets, ...map.chests, ?map.key, ?map.exit, ?map.boss, s.bands.first.tile]) {
          expect(SagaBot.way(map, map.start, t, avoid: s.brambles), isNotNull, reason: '${stage.label} $t');
        }
        for (final t in [...map.fires, ...map.folk, ?map.shop, ?map.inn]) {
          expect(SagaBot.way(map, map.start, t, beside: true, avoid: s.brambles), isNotNull, reason: stage.label);
        }
      }
    });

    test('brambles prick once per visit and leave everybody awake', () {
      final s = _master();
      for (final h in s.party.heroes) {
        h.hp = 2;
      }
      final (x, y) = s.brambles.first;
      s.body
        ..x = (x + 0.5) * 12 - 4
        ..y = (y + 0.5) * 12 - 4;
      for (var i = 0; i < 60; i++) {
        s.advance(StagePad.none);
      }
      expect((s.hits, s.counts['brambles']), (1, 1));
      expect(s.party.heroes.every((h) => h.hp == 1 || h.hp == 2), isTrue);
    });
  });

  group('challenge rooms', () {
    for (final (i, r) in _game.spec.rooms.indexed) {
      test('${r.name} can be won with three stars, whatever the save says', () {
        final rich = <String, dynamic>{};
        (Party()..heroes.first.level = 40).save(rich);
        final wins = [
          for (final sneaks in const [false, true])
            for (final data in [<String, dynamic>{}, rich])
              () {
                final s = SagaSim(roomOf(_game, i, data: {...data}));
                SagaBot(
                  s,
                  every: 1,
                  perfect: true,
                  sneaks: sneaks,
                ).play(notes: r.rule.allSecrets, shop: false, rest: false);
                return s.won && !s.ruleBroken && s.time <= r.fast;
              }(),
        ];
        expect(wins[0] && wins[1] || wins[2] && wins[3], isTrue);
      });
    }

    test('a single battle that is lost loses the room', () {
      final s = SagaSim(roomOf(_game, 0));
      expect(s.battle, isNotNull);
      for (final h in s.party.heroes) {
        h.hp = 0;
      }
      for (var i = 0; i < 1500 && !s.failed; i++) {
        s.battle?.menu?.choose('GUARD');
        s.advance(StagePad.none);
      }
      expect((s.failed, s.won), (true, false));
    });

    test('starts at the fire with the key, and ignores nonsense', () {
      SagaSim from(int stage, int from) => SagaSim(StageRun(_game.spec.stages[stage], kind: PlayKind.room, from: from));
      final s = from(3, 1);
      expect(s.key, isTrue);
      expect(s.beside, s.map.fires.first);
      expect(s.map.solid(s.tile.$1, s.tile.$2), isFalse);
      expect((from(3, 5).tile, from(3, 5).key), (s.map.start, false));
    });
  });

  test('menus of a mirrored stage take taps on the row that is seen', () {
    final s = _master()..meet(_master().bands.first);
    while (s.battle!.phase != BattlePhase.choose) {
      s.advance(StagePad(pressed: _meets(s.battle!) ? 1 : 0));
    }
    // The label is on the left of the screen; the view has turned the tap round.
    s.advance(const StagePad(taps: [Offset(180 - 30, SagaMenu.top + 12 + SagaMenu.row + 5)]));
    expect(s.battle!.menu!.title, contains('skills'));
  });

  testWidgets('every trick can be drawn from start to end', (t) async {
    final fx = StageFx();
    for (final (i, m) in [...kMasterTricks, ...kMasterMoves.values].indexed) {
      final s = _master()..meet(_master().bands.first);
      s.battle = SagaBattle(s, s.party, [
        FoeFighter(
          FoeKind('Foe', weak: Element.fire, moves: [m]),
          9,
          boss: i < 6 ? kMasterBosses[i] : null,
        ),
      ], seed: 1);
      final artist = _game.createArtist(s);
      for (var n = 0; n < 700; n++) {
        if (s.battle?.phase == BattlePhase.choose) s.battle!.menu!.choose('GUARD');
        s
          ..advance(StagePad.none)
          ..cues.clear();
        if (n % 7 != 0) continue;
        final rec = PictureRecorder();
        final canvas = Canvas(rec);
        Mirror.paint(
          canvas,
          () => artist.paint(canvas, StageLook(time: s.time, reduceMotion: false, shapeMode: false, fx: fx)),
        );
        rec.endRecording().dispose();
      }
      expect(t.takeException(), isNull, reason: m.name);
    }
  });
}

FoeFighter _foe() => FoeFighter(kFoes[0][0], 1);
