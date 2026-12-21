import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/adventure/hero/hero_context.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_bot.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_game.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_generator.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_level.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_logic.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_painter.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

import '../helpers/game_harness.dart';

DashStats _starter(HeroClass c) => DashStats.from(HeroContext.starter(c).stats);

/// An open room for rule tests.
DungeonLevel _room({
  int size = 7,
  int start = 0,
  int stairs = 48,
  Set<int> doors = const {},
  Set<int> keys = const {},
  Set<int> traps = const {},
  Set<int> snacks = const {},
  Set<int> walls = const {},
  List<FoeSpec> foes = const [],
  int? goldKey,
  bool needAllFoes = false,
}) => DungeonLevel(
  size: size,
  walls: [for (var i = 0; i < size * size; i++) walls.contains(i)],
  start: start,
  stairs: stairs,
  doors: doors,
  keys: keys,
  traps: traps,
  snacks: snacks,
  foes: foes,
  goldKey: goldKey,
  needAllFoes: needAllFoes,
  par: 20,
);

const _stats = DashStats(maxHp: 12, atk: 5, block: 1, freeEvery: 7);

void _checkFair(DungeonLevel l, String reason) {
  expect(l.shortestRoute(), isNotNull, reason: '$reason: no route');
  final things = [l.start, l.stairs, ?l.goldKey, ...l.keys, ...l.traps, ...l.snacks, ...l.foes.map((f) => f.cell)];
  expect(things.toSet().length, things.length, reason: '$reason: things overlap');
  expect([...things, ...l.doors].any((c) => l.walls[c]), isFalse, reason: '$reason: thing in a wall');
  expect(l.keys.length, l.doors.length, reason: reason);
  for (final c in HeroClass.values) {
    final g = DashBot.play(l, _starter(c));
    expect(g.won, isTrue, reason: '$reason: ${c.name} bot lost');
    expect(g.stars, greaterThanOrEqualTo(1));
  }
}

void main() {
  test('all 30 floors have a route and every starter hero clears them', () {
    var lastSize = 0;
    for (var i = 0; i < 30; i++) {
      final l = DungeonDashGenerator.generate(LevelConfig.forLevel('dungeon_dash', i));
      _checkFair(l, 'floor ${i + 1}');
      expect(l.size, inInclusiveRange(7, 11));
      expect(l.size, greaterThanOrEqualTo(lastSize));
      lastSize = l.size;
    }
    final first = DungeonDashGenerator.generate(LevelConfig.forLevel('dungeon_dash', 0));
    final last = DungeonDashGenerator.generate(LevelConfig.forLevel('dungeon_dash', 29));
    expect((first.size, first.foes.length, first.doors.length), (7, 1, 0));
    expect((last.size, last.foes.length, last.doors.length), (11, 7, 3));
    expect(last.par, greaterThan(first.par));
  });

  test('60 story seeds with every mission mix are fair and keep their objective', () {
    for (var seed = 1; seed <= 60; seed++) {
      final key = seed % 2;
      final foes = seed % 3 == 0 ? 1 : 0;
      final l = DungeonDashGenerator.generate(
        LevelConfig(
          levelIndex: 0,
          seed: seed * 7919,
          difficulty: seed / 60,
          mission: StoryMission(objective: 'x', params: {'key': key, 'foes': foes}),
        ),
      );
      _checkFair(l, 'story seed $seed');
      expect(l.goldKey != null, key == 1);
      expect(l.needAllFoes, foes == 1);
      expect(l.foes, isNotEmpty);
    }
  });

  test('generation is deterministic per seed', () {
    final a = DungeonDashGenerator.generate(LevelConfig.forLevel('dungeon_dash', 20));
    final b = DungeonDashGenerator.generate(LevelConfig.forLevel('dungeon_dash', 20));
    expect(a.walls, b.walls);
    expect((a.start, a.stairs, a.par), (b.start, b.stairs, b.par));
    expect([...a.keys, ...a.doors, ...a.traps, ...a.snacks], [...b.keys, ...b.doors, ...b.traps, ...b.snacks]);
    expect(a.foes.map((f) => (f.kind, f.cell)), b.foes.map((f) => (f.kind, f.cell)));
  });

  test('route finder needs the key before the door', () {
    final wall = {for (var x = 0; x < 7; x++) 21 + x}..remove(24);
    expect(_room(walls: wall, doors: {24}, keys: {6}).shortestRoute(), greaterThan(12));
    expect(_room(walls: wall, doors: {24}, keys: {45}).shortestRoute(), isNull);
    expect(_room(walls: wall, goldKey: 6).shortestRoute(), greaterThan(12));
  });

  test('bonking, blocking and slow foes', () {
    final g = DungeonDashLogic(_room(foes: const [FoeSpec(FoeKind.blob, 1, 8, 3)]), _stats);
    expect(g.act(1), isTrue); // turn 1: the blob rests
    expect(g.foes.single.hp, 3);
    expect(g.hp, 12);
    expect(g.willAct(g.foes.single), isTrue);
    g.act(-1); // turn 2: it bonks for 3 - 1
    expect(g.hp, 10);
    g.act(1);
    expect(g.foes, isEmpty);
    expect(g.events.map((e) => e.type), contains(DashEventType.poof));
  });

  test('grumpcaps stay put and bunnies come running', () {
    final g = DungeonDashLogic(
      _room(foes: const [FoeSpec(FoeKind.grumpcap, 14, 9, 3), FoeSpec(FoeKind.bunny, 4, 9, 3)]),
      _stats,
    );
    g.act(-1);
    expect(g.foes[0].cell, 14);
    expect(g.foes[1].cell, 3);
  });

  test('foes skip the free turn', () {
    const quick = DashStats(maxHp: 12, atk: 1, block: 0, freeEvery: 3);
    final g = DungeonDashLogic(_room(foes: const [FoeSpec(FoeKind.grumpcap, 1, 9, 2)]), quick);
    g
      ..act(-1)
      ..act(-1);
    expect(g.hp, 8);
    expect(g.untilFree, 1);
    g.act(-1);
    expect(g.hp, 8);
    g.act(-1);
    expect(g.hp, 6);
  });

  test('spikes hurt only when they were showing', () {
    final up = DungeonDashLogic(_room(traps: {1}), _stats);
    expect(up.spikesUp(1), isTrue);
    up.act(1);
    expect(up.hp, 10);
    final down = DungeonDashLogic(_room(traps: {7}, start: 14), _stats)..act(-1);
    expect(down.spikesUp(7), isFalse);
    down.act(0);
    expect(down.hp, 12);
  });

  test('keys, doors, snacks, stairs and naps', () {
    final wall = {for (var x = 0; x < 7; x++) 7 + x}..remove(8);
    final g = DungeonDashLogic(_room(walls: wall, doors: {8}, keys: {2}, goldKey: 3, stairs: 15), _stats);
    g.act(1);
    expect(g.act(2), isFalse, reason: 'locked');
    g
      ..act(1)
      ..act(3);
    expect(g.ironKeys, 1);
    g
      ..act(2)
      ..act(2);
    expect(g.ironKeys, 0);
    expect(g.hero, 15);
    expect(g.won, isFalse, reason: 'gold key missing');

    final snack = DungeonDashLogic(_room(snacks: {1}), _stats)..act(1);
    expect(snack.snacks, isNotEmpty, reason: 'not hungry');
    snack
      ..act(3)
      ..hp = 5
      ..act(1);
    expect(snack.hp, 9);

    final nap = DungeonDashLogic(_room(foes: const [FoeSpec(FoeKind.grumpcap, 1, 99, 50)]), _stats)..act(-1);
    expect(nap.lost, isTrue);
    final r = nap.result(Duration.zero);
    expect((r.completed, r.stars, r.cleared, r.stats['floors']), (false, 0, false, 0));
  });

  test('stars and hero stats', () {
    expect(DungeonDashLogic.starsFor(hp: 6, maxHp: 12, turns: 20, par: 20), 3);
    expect(DungeonDashLogic.starsFor(hp: 5, maxHp: 12, turns: 20, par: 20), 2);
    expect(DungeonDashLogic.starsFor(hp: 6, maxHp: 12, turns: 21, par: 20), 2);
    expect(DungeonDashLogic.starsFor(hp: 1, maxHp: 12, turns: 99, par: 20), 1);
    final maxed = DashStats.from(const HeroStats(hp: 40, atk: 18, def: 14, spd: 11));
    expect((maxed.maxHp, maxed.atk, maxed.block, maxed.freeEvery), (27, 12, 4, 3));
    expect([for (final c in HeroClass.values) _starter(c).freeEvery], [6, 4, 5]);
  });

  /// Plays the bot's moves on the real pad.
  Future<void> playOnPad(WidgetTester tester, LevelConfig config) async {
    final g = DungeonDashLogic(DungeonDashGenerator.generate(config), _starter(HeroClass.knight));
    final moves = DashBot.moves(g.level, g.stats);
    final viewport = tester.getRect(find.byType(PixelViewport));
    final scale = viewport.width / kGameSize.width;
    final origin = viewport.center - Offset(kGameSize.width, kGameSize.height) * scale / 2;
    for (final m in moves) {
      await tester.tapAt(origin + DashLayout.buttons[m < 0 ? 4 : m].center * scale);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }
    for (var i = 0; i < 70; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  testWidgets('floor 1 is cleared on the pad', (tester) async {
    await pumpGame(tester, const DungeonDashGame());
    await playOnPad(tester, LevelConfig.forLevel('dungeon_dash', 0));
    expect(tester.takeException(), isNull);
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
  });

  testWidgets('story mission: gold key and all foes', (tester) async {
    const config = LevelConfig(
      levelIndex: 0,
      seed: 4242,
      difficulty: 0.3,
      mission: StoryMission(objective: 'Find the key.', params: {'key': 1, 'foes': 1}),
    );
    await pumpGame(tester, const DungeonDashGame(), storyConfig: config, reduceMotion: true);
    await skipNote(tester);
    await tester.pump(const Duration(milliseconds: 16));
    final state = tester.state<DungeonDashViewState>(find.byType(DungeonDashView));
    expect(state.logic.stairsOpen, isFalse);
    await playOnPad(tester, config);
    expect(tester.takeException(), isNull);
    expect(state.logic.won, isTrue);
    expect((state.logic.foes.length, state.logic.hasGold), (0, true));
  });

  testWidgets('swipes move, the potion heals and is spent once', (tester) async {
    await pumpGame(tester, const DungeonDashGame());
    await tester.pump(const Duration(milliseconds: 16));
    final state = tester.state<DungeonDashViewState>(find.byType(DungeonDashView));
    final viewport = tester.getRect(find.byType(PixelViewport));
    final scale = viewport.width / kGameSize.width;
    final origin = viewport.center - Offset(kGameSize.width, kGameSize.height) * scale / 2;
    final dir = [0, 1, 2, 3].firstWhere(state.logic.canAct);
    final board = origin + DashLayout.board.center * scale;
    await tester.dragFrom(board, const [Offset(0, -60), Offset(60, 0), Offset(0, 60), Offset(-60, 0)][dir]);
    await tester.pump(const Duration(milliseconds: 16));
    expect(state.logic.turn, greaterThan(0));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    state.logic.hp = 3;
    final potion = origin + DashLayout.buttons[DungeonDashViewState.potionButton].center * scale;
    await tester.tapAt(potion);
    expect(state.logic.hp, 10);
    expect(state.hero.potions, 0);
    await tester.tapAt(potion);
    expect(state.logic.hp, 10);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
  });
}
