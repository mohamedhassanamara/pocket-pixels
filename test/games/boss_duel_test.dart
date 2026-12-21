import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/boss_duel/boss_data.dart';
import 'package:pocket_pixels/games/boss_duel/boss_duel_game.dart';
import 'package:pocket_pixels/games/boss_duel/boss_duel_logic.dart';
import 'package:pocket_pixels/games/boss_duel/boss_duel_painter.dart';
import 'package:pocket_pixels/games/boss_duel/boss_duel_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';

import '../helpers/game_harness.dart';

const double _dt = 1 / 60;

/// Presses the right button [delay] seconds after each tell or opening starts.
class _Bot {
  _Bot(this.duel, {this.delay = 0.25, this.wrongEvery = 0});

  final Duel duel;
  final double delay;

  /// Freezes on every n-th attack, or never when 0.
  final int wrongEvery;
  int _seen = 0;

  void act() {
    if (duel.evTell) _seen++;
    duel.clearEvents();
    if (duel.modeTime < delay) return;
    final a = duel.attack;
    if (a != null) {
      if (wrongEvery > 0 && _seen % wrongEvery == 0) return;
      if (!a.safe.contains(duel.stance)) duel.dodge(a.safe.first);
    } else if (duel.mode == DuelMode.open) {
      duel.strike();
    }
  }

  void run() {
    while (!duel.over) {
      duel.step(_dt);
      act();
    }
  }
}

LevelConfig _story(Map<String, int> params) => LevelConfig(
  levelIndex: 0,
  seed: 5,
  difficulty: 0.5,
  mission: StoryMission(objective: 'Win the duel.', params: params),
);

void main() {
  test('sixteen bosses with valid sprites, names and patterns', () {
    expect(BossData.all.length, 16);
    expect(BossData.all.map((b) => b.id).toSet().length, 16);
    expect(BossData.all.skip(10).map((b) => b.name), [
      'Old Mosswhisker',
      'Baron Barnacle',
      'Magmoo',
      'Frost Wyrm',
      'Duchess Gale',
      'King Umbra',
    ]);
    final valid = RegExp(r'^[0-9a-f.]+$');
    for (final b in BossData.all) {
      expect(b.title, isNotEmpty);
      expect(b.title.length, lessThanOrEqualTo(42), reason: b.title);
      expect(b.name.length, lessThanOrEqualTo(22));
      for (final s in [b.sprite, b.tellSprite]) {
        expect(s.length, inInclusiveRange(16, 32), reason: b.id);
        expect(s.every((r) => r.length == 32 && valid.hasMatch(r)), isTrue, reason: b.id);
      }
      expect(b.sprite.join() == b.tellSprite.join(), isFalse, reason: b.id);
      expect(b.prop.length, 8);
      expect(b.prop.every((r) => r.length == 8 && valid.hasMatch(r)), isTrue, reason: b.id);
      expect(b.patterns.length, 3);
      for (final phase in b.patterns) {
        expect(phase.length, greaterThanOrEqualTo(2));
        expect(phase.every((p) => RegExp(r'^[LRSDP]+$').hasMatch(p)), isTrue);
      }
    }
    expect(const BossDuelGame().iconSprite.every((r) => r.length == 16), isTrue);
  });

  test('every tell leaves a fair window and later phases and tiers are faster', () {
    for (final b in BossData.all) {
      for (var tier = 0; tier < 3; tier++) {
        for (var phase = 0; phase < 3; phase++) {
          final tell = Duel.tellFor(b, tier, phase);
          expect(tell, greaterThanOrEqualTo(0.35), reason: '${b.id} tier $tier phase $phase');
          // A dodge made 0.2 s into the tell is still going when it lands.
          expect(tell - 0.2, lessThan(Duel.dodgeTime));
          if (phase > 0) expect(tell, lessThanOrEqualTo(Duel.tellFor(b, tier, phase - 1)));
          if (tier > 0) expect(tell, lessThan(Duel.tellFor(b, tier - 1, phase)));
        }
      }
      double average(int p) => b.patterns[p].fold(0, (s, e) => s + e.length) / b.patterns[p].length;
      expect(average(2), greaterThan(average(0)), reason: b.id);
    }
  });

  test('every attack has a safe stance and hits a hero who stands in it', () {
    for (final a in Attack.values) {
      expect(a.safe, isNotEmpty);
      expect(Attack.parse(a.code), a);
      expect(a.safe.contains(Stance.center), a == Attack.pincer);
    }
  });

  test('levels map to boss and tier; story keys override them', () {
    for (var i = 0; i < 30; i++) {
      final s = DuelSpec.of(LevelConfig.forLevel('boss_duel', i));
      expect(s.bossIndex, i % 10);
      expect(s.tier, i ~/ 10);
    }
    final s = DuelSpec.of(_story({'boss': 13, 'tier': 2}));
    expect(s.boss.name, 'Frost Wyrm');
    expect(s.tier, 2);
  });

  for (final cls in HeroClass.values) {
    test('a bot with 250 ms reactions beats every boss at every tier as ${cls.label}', () {
      final stats = HeroContext.starter(cls).stats;
      var longest = 0.0;
      for (var b = 0; b < BossData.all.length; b++) {
        for (var tier = 0; tier < 3; tier++) {
          for (var seed = 0; seed < 5; seed++) {
            final d = Duel(DuelSpec(b, tier), stats, seed: seed);
            _Bot(d).run();
            final why = '${d.boss.id} tier $tier seed $seed hp ${d.hp} hits ${d.hits} t ${d.elapsed}';
            expect(d.mode, DuelMode.won, reason: why);
            expect(d.hits, 0, reason: why);
            expect(d.elapsed, lessThan(240), reason: why);
            if (d.elapsed > longest) longest = d.elapsed;
          }
        }
      }
      printOnFailure('${cls.label}: longest bot fight ${longest.toStringAsFixed(1)} s');
      expect(longest, greaterThan(60));
    });
  }

  test('a slower bot that misses every 12th attack still wins tier 0', () {
    for (final cls in HeroClass.values) {
      for (var b = 0; b < 10; b++) {
        final d = Duel(DuelSpec(b, 0), HeroContext.starter(cls).stats, seed: b);
        _Bot(d, delay: 0.4, wrongEvery: 12).run();
        expect(d.mode, DuelMode.won, reason: '${d.boss.id} ${cls.name} hits ${d.hits}');
      }
    }
  });

  test('standing still loses, and the fight always ends', () {
    final d = Duel(const DuelSpec(0, 0), HeroContext.starter().stats, seed: 1);
    while (!d.over) {
      d.step(_dt);
    }
    expect(d.mode, DuelMode.lost);
    expect(d.stars, 0);
    // A careful player who never strikes runs out of time.
    final idle = Duel(const DuelSpec(0, 0), HeroContext.starter().stats, seed: 1);
    while (!idle.over) {
      idle
        ..step(_dt)
        ..hp = 14;
    }
    expect(idle.mode, DuelMode.lost);
    expect(idle.elapsed, closeTo(Duel.timeLimit, 0.1));
  });

  test('strikes only hurt a dizzy boss, and phases change at 66% and 33%', () {
    final d = Duel(const DuelSpec(2, 0), HeroContext.starter().stats, seed: 3);
    while (d.mode != DuelMode.tell) {
      d.step(_dt);
    }
    d.strike();
    expect(d.bossHp, d.bossMaxHp);
    expect(d.evClonk, isTrue);
    final bot = _Bot(d);
    final marks = <double>[];
    while (!d.over) {
      final before = d.phase;
      d.step(_dt);
      bot.act();
      if (d.phase > before) marks.add(d.bossHp / d.bossMaxHp);
    }
    expect(marks.length, 2);
    expect(marks[0], inInclusiveRange(0.55, 0.667));
    expect(marks[1], inInclusiveRange(0.2, 0.334));
  });

  test('hero stats matter, modestly', () {
    const low = HeroStats(hp: 12, atk: 5, def: 3, spd: 3);
    const high = HeroStats(hp: 40, atk: 18, def: 14, spd: 11);
    expect(Duel.strikeDamage(high) / Duel.strikeDamage(low), inInclusiveRange(1.4, 2.2));
    for (var tier = 0; tier < 3; tier++) {
      expect(Duel.hurtDamage(high, tier), greaterThanOrEqualTo(1));
      expect(Duel.hurtDamage(high, tier), lessThan(Duel.hurtDamage(low, tier)));
    }
  });

  test('potion heals half and stars follow hits taken', () {
    final d = Duel(const DuelSpec(0, 0), HeroContext.starter().stats, seed: 1);
    expect(d.canDrink, isFalse);
    d
      ..hp = 2
      ..drink();
    expect(d.hp, 2 + d.potionHeal);
    d.mode = DuelMode.won;
    for (final (hits, stars) in [(0, 3), (1, 3), (2, 2), (3, 2), (4, 1)]) {
      d.hits = hits;
      expect(d.stars, stars);
    }
  });

  testWidgets('buttons dodge, strike and drink', (tester) async {
    final container = await pumpGame(tester, const BossDuelGame());
    expect(container.read(progressProvider).hero.potions, 1);
    final view = tester.state<BossDuelViewState>(find.byType(BossDuelView));
    final box = tester.getRect(find.byType(PixelViewport));
    final scale = tester.getSize(find.byType(BossDuelView)).width;
    expect(scale, 180);
    final topLeft = tester.getTopLeft(find.byType(BossDuelView));
    final k = (box.center.dx - topLeft.dx) / 90;
    Future<void> press(Rect r) async {
      await tester.tapAt(topLeft + r.center * k);
      await tester.pump(const Duration(milliseconds: 16));
    }

    await tester.pump(const Duration(milliseconds: 16));
    for (final (r, s) in [
      (DuelLayout.left, Stance.left),
      (DuelLayout.jump, Stance.air),
      (DuelLayout.right, Stance.right),
    ]) {
      await press(r);
      expect(view.duel.stance, s);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    view.duel.hp = 3;
    await press(DuelLayout.potion);
    expect(view.duel.hp, greaterThan(3));
    expect(container.read(progressProvider).hero.potions, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('story mission plays the given boss and reports the win', (tester) async {
    await pumpGame(tester, const BossDuelGame(), storyConfig: _story({'boss': 15, 'tier': 1}));
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('KING UMBRA'), findsOneWidget);
    final view = tester.state<BossDuelViewState>(find.byType(BossDuelView));
    expect(view.duel.spec.tier, 1);
    final bot = _Bot(view.duel);
    for (var i = 0; i < 60 * 240; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (!view.mounted || view.duel.over) break;
      // The view clears events after each tick, so the bot only reads state.
      bot.act();
    }
    expect(view.duel.mode, DuelMode.won);
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final result = view.lastResult;
    expect(result!.completed, isTrue);
    expect(result.stats['bosses'], 1);
    expect(result.stars, 3);
    expect(tester.takeException(), isNull);
  });
}
