import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_battle.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_bot.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_game.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_generator.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_painter.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_units.dart';
import 'package:pocket_pixels/games/tactics_camp/tactics_camp_view.dart';

import '../helpers/game_harness.dart';

const _knight = UnitStats(hp: 14, atk: 5, block: 2, move: 3, range: 1);

TacticsBattle _battle({
  List<int> team = const [30, 31, 32],
  List<(UnitKind, int)> foes = const [(UnitKind.sock, 0)],
  Map<int, Terrain> terrain = const {},
  int maxTurns = 10,
  bool safe = false,
}) => TacticsBattle(
  TacticsLevel(
    terrain: [for (var i = 0; i < 36; i++) terrain[i] ?? Terrain.grass],
    team: team,
    foes: foes,
    difficulty: 0,
    maxTurns: maxTurns,
    par: 4,
    safe: safe,
  ),
  _knight,
);

void _checkLevel(TacticsLevel l, String reason) {
  final spots = [...l.team, ...l.foes.map((f) => f.$2)];
  expect(spots.toSet().length, spots.length, reason: reason);
  expect(spots.any((c) => l.terrain[c] == Terrain.rock), isFalse, reason: reason);
  for (final (i, s) in TacticsGenerator.starters.indexed) {
    final b = TacticsBot.play(l, s);
    expect(b.won, isTrue, reason: '$reason: ${HeroClass.values[i].name} bot lost');
    expect(b.turn, lessThanOrEqualTo(l.maxTurns), reason: reason);
  }
}

void main() {
  test('a simple bot wins all 30 levels with every starter class', () {
    var lastSquad = 0;
    for (var i = 0; i < 30; i++) {
      final l = TacticsGenerator.generate(LevelConfig.forLevel('tactics_camp', i));
      _checkLevel(l, 'level ${i + 1}');
      expect(l.foes.length, greaterThanOrEqualTo(lastSquad), reason: 'level ${i + 1}');
      lastSquad = l.foes.length;
      expect(l.foes.any((f) => f.$1 == UnitKind.kettle), i % 10 == 9);
      final best = [for (final s in TacticsGenerator.starters) TacticsBot.play(l, s).stars];
      expect(best, contains(3), reason: 'level ${i + 1}: three stars are within reach of the bot');
    }
    expect(TacticsGenerator.generate(LevelConfig.forLevel('tactics_camp', 0)).foes.length, 2);
    expect(lastSquad, 5);
  });

  test('story rules stay winnable for any seed', () {
    for (var seed = 1; seed <= 24; seed++) {
      final turns = 4 + seed % 5;
      final safe = seed % 2;
      final l = TacticsGenerator.generate(
        LevelConfig(
          levelIndex: 0,
          seed: seed * 104729,
          difficulty: seed / 24,
          mission: StoryMission(objective: 'x', params: {'turns': turns, 'safe': safe}),
        ),
      );
      expect((l.maxTurns, l.safe), (turns, safe == 1));
      _checkLevel(l, 'story seed $seed');
    }
  });

  test('generation is deterministic per seed', () {
    final a = TacticsGenerator.generate(LevelConfig.forLevel('tactics_camp', 17));
    final b = TacticsGenerator.generate(LevelConfig.forLevel('tactics_camp', 17));
    expect(a.terrain, b.terrain);
    expect(a.team, b.team);
    expect(a.foes, b.foes);
    expect(a.par, b.par);
  });

  test('terrain changes walking', () {
    final b = _battle(team: [0, 31, 32], foes: [(UnitKind.sock, 35)], terrain: {1: Terrain.rock, 6: Terrain.mud});
    final reach = b.reachable(b.hero);
    expect(reach.containsKey(1), isFalse);
    expect(reach[6], 2);
    expect(reach[12], 3);
    expect(reach.containsKey(18), isFalse);
    // Zuzu flies over the rock but does not land on it.
    final z = _battle(team: [30, 31, 0], foes: [(UnitKind.sock, 35)], terrain: {1: Terrain.rock, 6: Terrain.mud});
    final fly = z.reachable(z.units[2]);
    expect(fly.containsKey(1), isFalse);
    expect((fly[2], fly[6]), (2, 1));
  });

  test('damage, cover and turn order', () {
    final b = _battle(team: [6, 31, 32], terrain: {0: Terrain.bush});
    final sock = b.units.last;
    expect(b.damage(b.hero, sock), 4);
    expect(b.damage(sock, b.hero), 1);
    expect(b.attack(b.hero, sock), 4);
    expect(b.targets(b.hero), isEmpty, reason: 'one hit per turn');
    expect(b.canMove(b.hero, 7), isFalse);
    b.endTurn();
    expect(b.foePhase, isTrue);
    expect(b.nextFoe()!.foe, sock);
    expect(b.nextFoe(), isNull);
    expect((b.turn, b.foePhase, b.hero.acted), (2, false, false));
  });

  test('foes go for the weakest friend in reach, else come closer', () {
    final b = _battle(team: [8, 13, 35], foes: [(UnitKind.sock, 7)]);
    final sock = b.units.last;
    b.hero.hp = 9;
    expect(b.planFoe(sock).target, b.hero);
    b.units[1].hp = 2;
    expect(b.planFoe(sock).target, b.units[1]);
    final far = _battle(team: [33, 34, 35]);
    final plan = far.planFoe(far.units.last);
    expect(plan.target, isNull);
    expect(TacticsLevel.distance(plan.to, 33), lessThan(TacticsLevel.distance(0, 33)));
  });

  test('ways to win and lose', () {
    final win = _battle()..units.last.hp = 0;
    expect((win.won, win.stars), (true, 3));
    win.units[1].hp = 0;
    expect(win.stars, 2);
    expect(_battle(safe: true)..units[1].hp = 0, isA<TacticsBattle>().having((b) => b.lost, 'lost', isTrue));
    final late = _battle(maxTurns: 1)..endTurn();
    while (late.nextFoe() != null) {}
    expect(late.lost, isTrue);
    final r = late.result(Duration.zero);
    expect((r.completed, r.stars, r.cleared), (false, 0, false));
    expect(TacticsBattle.starsFor(naps: 1, turns: 9, par: 4), 1);
  });

  test('hero stats are softened', () {
    final s = UnitStats.forHero(const HeroStats(hp: 40, atk: 18, def: 14, spd: 11), HeroClass.mage);
    expect((s.hp, s.atk, s.block, s.move, s.range), (27, 12, 4, 4, 2));
  });

  Future<void> tapAt(WidgetTester tester, Offset p) async {
    final viewport = tester.getRect(find.byType(PixelViewport));
    final scale = viewport.width / kGameSize.width;
    final origin = viewport.center - Offset(kGameSize.width, kGameSize.height) * scale / 2;
    await tester.tapAt(origin + p * scale);
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Offset cell(int c) => CampLayout.cell(c) + const Offset(14, 14);

  /// Taps out the bot's orders until the battle ends.
  Future<TacticsBattle> playOnScreen(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 16));
    final b = tester.state<TacticsCampViewState>(find.byType(TacticsCampView)).battle;
    for (var guard = 0; guard < 60 && !b.over; guard++) {
      // Wait while the foes act or the finished turn ends by itself.
      final order = b.foePhase ? null : TacticsBot.next(b);
      if (order == null) {
        for (var i = 0; i < 40 && !b.over && (b.foePhase || b.teamDone); i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        continue;
      }
      if (order.target == null && order.unit.moved) {
        await tapAt(tester, CampLayout.buttons[CampLayout.end].center);
        continue;
      }
      await tapAt(tester, cell(order.unit.cell));
      if (order.to != order.unit.cell) await tapAt(tester, cell(order.to));
      if (order.target != null) {
        await tapAt(tester, cell(order.target!.cell));
      } else {
        order.unit.acted = true;
      }
    }
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    return b;
  }

  testWidgets('level 1 is won by tapping', (tester) async {
    await pumpGame(tester, const TacticsCampGame());
    final b = await playOnScreen(tester);
    expect(tester.takeException(), isNull);
    expect(b.won, isTrue);
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
  });

  LevelConfig story(Map<String, int> params) => LevelConfig(
    levelIndex: 0,
    seed: 99,
    difficulty: 0.2,
    mission: StoryMission(objective: 'Guard the camp.', params: params),
  );

  testWidgets('story mission with turns and safe is won', (tester) async {
    await pumpGame(tester, const TacticsCampGame(), storyConfig: story({'turns': 6, 'safe': 1}), reduceMotion: true);
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('TURN 1/6'), findsOneWidget);
    expect(find.text('NO NAPS'), findsOneWidget);
    final b = await playOnScreen(tester);
    expect(tester.takeException(), isNull);
    expect((b.won, b.naps), (true, 0));
  });

  testWidgets('running out of story turns ends the battle', (tester) async {
    await pumpGame(tester, const TacticsCampGame(), storyConfig: story({'turns': 4}));
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final b = tester.state<TacticsCampViewState>(find.byType(TacticsCampView)).battle;
    for (var i = 0; i < 200 && !b.over; i++) {
      if (!b.foePhase) await tapAt(tester, CampLayout.buttons[CampLayout.end].center);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(b.lost, isTrue);
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('LEVEL CLEAR!'), findsNothing);
  });

  testWidgets('back undoes a move and the potion heals the hero', (tester) async {
    await pumpGame(tester, const TacticsCampGame());
    await tester.pump(const Duration(milliseconds: 16));
    final state = tester.state<TacticsCampViewState>(find.byType(TacticsCampView));
    final b = state.battle;
    final home = b.hero.cell;
    final to = b.reachable(b.hero).keys.firstWhere((c) => c != home);
    await tapAt(tester, cell(to));
    expect(b.hero.cell, to);
    await tapAt(tester, CampLayout.buttons[CampLayout.back].center);
    expect((b.hero.cell, b.hero.moved), (home, false));
    b.hero.hp = 3;
    await tapAt(tester, CampLayout.buttons[CampLayout.potion].center);
    expect((b.hero.hp, state.hero.potions), (10, 0));
    await tapAt(tester, cell(b.units.last.cell));
    expect(state.inspected, b.units.last);
    expect(tester.takeException(), isNull);
  });
}
