import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_game.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_level.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_logic.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_painter.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_sprites.dart';
import 'package:pocket_pixels/games/arrow_ranger/arrow_ranger_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import '../helpers/game_harness.dart';

const double _dt = 1 / 60;

LevelConfig _config(int i) => LevelConfig.forLevel('arrow_ranger', i);
RangerLevel _level(int i) => ArrowRangerGenerator.generate(_config(i));

/// Aims at the foe closest to biting, with a little wobble and a pause
/// between shots like a person would need.
class _Bot {
  _Bot(this.world, int seed) : wobble = 0.08, reaction = 0.25, _rng = math.Random(seed);

  final double reaction;
  final double wobble;

  final RangerWorld world;
  final math.Random _rng;
  late double _wait = reaction;

  Foe? _target() {
    Foe? best;
    var soonest = double.infinity;
    for (final f in world.foes) {
      if (!f.active || f.y < 4) continue;
      final t = (RangerWorld.gateY - f.y) / f.kind.speed;
      if (t < soonest) {
        soonest = t;
        best = f;
      }
    }
    return best;
  }

  void act() {
    if (world.mode == RangerMode.pick) {
      world.pick(_rng.nextInt(world.offers.length));
      _wait = reaction;
      return;
    }
    if (world.mode != RangerMode.wave) return;
    if (!world.drawing) {
      _wait -= _dt;
      if (_wait <= 0 && _target() != null) world.startDraw();
      return;
    }
    if (world.charge < 1) return;
    final f = _target();
    if (f == null) return;
    final flight = (RangerWorld.bowY - f.y) / RangerWorld.arrowSpeed;
    final angle = math.atan2(f.x - RangerWorld.bowX, RangerWorld.bowY - f.y - f.kind.speed * flight);
    final miss = (_rng.nextDouble() - 0.5) * wobble;
    world
      ..aim = (angle + miss).clamp(-RangerWorld.maxAngle, RangerWorld.maxAngle)
      ..release();
    _wait = reaction;
  }

  void run() {
    for (var i = 0; i < 60 * 400 && !world.over; i++) {
      world.step(_dt);
      act();
    }
  }
}

void main() {
  test('30 levels: deterministic, on the field, and harder over time', () {
    double load(int i) => _level(i).waves.fold(0, (s, w) => s + w.totalHp);
    for (var i = 0; i < 30; i++) {
      final a = _level(i);
      final b = _level(i);
      expect(a.waves.length, inInclusiveRange(3, 5));
      for (final (w, wave) in a.waves.indexed) {
        expect(wave.spawns.length, b.waves[w].spawns.length);
        var last = 0.0;
        for (final (k, s) in wave.spawns.indexed) {
          final o = b.waves[w].spawns[k];
          expect((s.at, s.kind, s.x), (o.at, o.kind, o.x));
          expect(s.at, greaterThan(last));
          expect(s.x, inInclusiveRange(ArrowRangerGenerator.minX, ArrowRangerGenerator.maxX));
          last = s.at;
        }
      }
      expect(a.waves.last.spawns.any((s) => s.kind == FoeKind.ogre), (i + 1) % 5 == 0);
    }
    for (var i = 0; i + 10 < 30; i++) {
      expect(load(i + 10), greaterThan(load(i)), reason: 'level $i');
    }
  });

  test('sprites are well formed', () {
    for (final s in [...RangerSprites.all, const ArrowRangerGame().iconSprite]) {
      expect(s.every((r) => r.length == s.first.length && RegExp(r'^[0-9a-f.]+$').hasMatch(r)), isTrue, reason: '$s');
    }
    expect(const ArrowRangerGame().iconSprite.length, 16);
    expect(const ArrowRangerGame().iconSprite.first.length, 16);
    expect(RangerSprites.foes.keys, containsAll(FoeKind.values));
    expect(RangerSprites.upgrades.keys, containsAll(Upgrade.values));
  });

  for (final cls in HeroClass.values) {
    test('a bot saves the gate in all 30 levels as ${cls.label}', () {
      final stats = HeroContext.starter(cls).stats;
      final log = StringBuffer();
      for (var i = 0; i < 30; i++) {
        final w = RangerWorld(_level(i), stats, seed: _config(i).seed);
        _Bot(w, i).run();
        log.write('L${i + 1}:${w.gate}/${w.gateMax},${w.elapsed.round()}s ');
        expect(w.mode, RangerMode.won, reason: 'level ${i + 1} wave ${w.wave + 1}\n$log');
        // Leaves 10 s per upgrade pick.
        expect(w.elapsed + w.wave * 10, lessThan(300), reason: 'level ${i + 1}');
        expect(w.stars, greaterThanOrEqualTo(1));
      }
      printOnFailure('$log');
    });
  }

  test('every story mission can be won by a starter hero', () {
    for (final p in StoryData.places.where((p) => p.node.gameId == 'arrow_ranger')) {
      for (final cls in HeroClass.values) {
        final w = RangerWorld(
          ArrowRangerGenerator.generate(p.node.config),
          HeroContext.starter(cls).stats,
          seed: p.node.seed,
        );
        _Bot(w, 1).run();
        expect(w.mode, RangerMode.won, reason: '${p.id} ${cls.name}');
        expect(w.elapsed + w.wave * 10, lessThan(300), reason: p.id);
      }
    }
  });

  test('an idle hero loses the gate, every level ends', () {
    for (final i in [0, 14, 29]) {
      final w = RangerWorld(_level(i), HeroContext.starter().stats, seed: 1);
      for (var k = 0; k < 60 * 400 && !w.over; k++) {
        w.step(_dt);
        if (w.mode == RangerMode.pick) w.pick(0);
      }
      expect(w.mode, RangerMode.lost);
      expect(w.stars, 0);
    }
  });

  group('rules', () {
    RangerWorld world() => RangerWorld(_level(0), HeroContext.starter().stats, seed: 1);

    test('aim points at the finger, and pulls back below the wall', () {
      final w = world()..aimAt(RangerWorld.bowX, 50);
      expect(w.aim, closeTo(0, 1e-9));
      w.aimAt(150, RangerWorld.bowY - 60);
      expect(w.aim, closeTo(math.pi / 4, 1e-9));
      w.aimAt(RangerWorld.bowX - 30, RangerWorld.bowY + 30);
      expect(w.aim, closeTo(math.pi / 4, 1e-9));
      w.aimAt(500, RangerWorld.bowY - 1);
      expect(w.aim, lessThanOrEqualTo(RangerWorld.maxAngle));
    });

    test('a full draw hits harder than a quick tap', () {
      final w = world()
        ..startDraw()
        ..release();
      final weak = w.arrows.first.damage;
      w.step(0.5);
      w
        ..startDraw()
        ..step(1);
      expect(w.charge, 1);
      w.release();
      final strong = w.arrows.firstWhere((a) => a.active && a.damage != weak).damage;
      expect(strong, closeTo(w.damage, 1e-9));
      expect(weak, lessThan(strong / 2));
    });

    test('upgrades change the numbers', () {
      final w = world();
      final dmg = w.damage;
      final draw = w.fullDraw;
      for (final u in Upgrade.values) {
        w
          ..mode = RangerMode.pick
          ..wave = 0
          ..gate = 3
          ..offers = [u]
          ..pick(0);
        expect(w.upgrades[u], 1);
      }
      expect(w.damage, greaterThan(dmg));
      expect(w.fullDraw, lessThan(draw));
      expect(w.gate, 7);
      w
        ..startDraw()
        ..release();
      expect(w.arrows.where((a) => a.active).length, 2);
      expect(w.arrows.first.pierce, 1);
    });

    test('hero stats help modestly', () {
      const big = HeroStats(hp: 40, atk: 18, def: 14, spd: 11);
      final low = HeroContext.starter().stats;
      expect(RangerWorld.baseDamage(big) / RangerWorld.baseDamage(low), inInclusiveRange(1.3, 2));
      expect(RangerWorld.gateBonus(big), inInclusiveRange(3, 6));
      expect(RangerWorld.gateBonus(low), 0);
    });

    test('stars follow the gate', () {
      final w = world()..mode = RangerMode.won;
      for (final (gate, stars) in [(10, 3), (8, 3), (7, 2), (4, 2), (3, 1), (1, 1)]) {
        w.gate = gate;
        expect(w.stars, stars);
      }
    });
  });

  testWidgets('drag to aim, release to shoot', (tester) async {
    await pumpGame(tester, const ArrowRangerGame());
    await tester.pump(const Duration(milliseconds: 16));
    final view = tester.state<ArrowRangerViewState>(find.byType(ArrowRangerView));
    final box = tester.renderObject<RenderBox>(find.byType(ArrowRangerView));
    final finger = await tester.startGesture(box.localToGlobal(const Offset(90, 100)));
    expect(view.world.drawing, isTrue);
    await finger.moveTo(box.localToGlobal(const Offset(150, RangerWorld.bowY - 60)));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(view.world.aim, closeTo(math.pi / 4, 0.01));
    await finger.up();
    expect(view.world.shots, 1);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('story mission sets waves and gate, upgrades are picked by tap', (tester) async {
    await pumpGame(
      tester,
      const ArrowRangerGame(),
      storyConfig: const LevelConfig(
        levelIndex: 0,
        seed: 11,
        difficulty: 0.2,
        mission: StoryMission(objective: 'Hold the gate.', params: {'waves': 2, 'gate': 5}),
      ),
    );
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final view = tester.state<ArrowRangerViewState>(find.byType(ArrowRangerView));
    final world = view.world;
    expect(world.level.waves.length, 2);
    expect(world.gateMax, 5);
    expect(find.text('WAVE 1/2'), findsOneWidget);
    final box = tester.renderObject<RenderBox>(find.byType(ArrowRangerView));
    final bot = _Bot(world, 3);
    var picked = false;
    for (var i = 0; i < 60 * 200 && view.lastResult == null; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (world.mode == RangerMode.pick) {
        await tester.tapAt(box.localToGlobal(PickLayout.cards[1].center));
        picked = true;
      } else {
        bot.act();
      }
    }
    expect(picked, isTrue);
    expect(world.wave, 1);
    expect(view.lastResult!.completed, isTrue);
    expect(view.lastResult!.stats['waves'], 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('losing the gate ends in a normal failed result', (tester) async {
    await pumpGame(
      tester,
      const ArrowRangerGame(),
      storyConfig: const LevelConfig(
        levelIndex: 0,
        seed: 11,
        difficulty: 0.2,
        mission: StoryMission(objective: 'Hold the gate.', params: {'waves': 1, 'gate': 1}),
      ),
    );
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final view = tester.state<ArrowRangerViewState>(find.byType(ArrowRangerView));
    for (var i = 0; i < 60 * 60 && view.lastResult == null; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(view.lastResult!.completed, isFalse);
    expect(view.lastResult!.stars, 0);
    expect(tester.takeException(), isNull);
  });
}
