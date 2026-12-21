import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/adventure/hero/gear.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/adventure/story/story_models.dart';
import 'package:pocket_pixels/adventure/story/story_progress.dart';
import 'package:pocket_pixels/adventure/story/story_state.dart';
import 'package:pocket_pixels/games/boss_duel/boss_data.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/meta/achievements.dart';
import 'package:pocket_pixels/progress/apply_special.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

const _games = ['dungeon_dash', 'sky_ruins', 'tactics_camp', 'arrow_ranger', 'rune_gate'];
const _keys = {
  'dungeon_dash': {'key', 'foes'},
  'sky_ruins': {'gemsPct'},
  'boss_duel': {'boss', 'tier'},
  'tactics_camp': {'turns', 'safe'},
  'arrow_ranger': {'waves', 'gate'},
  'rune_gate': {'level', 'moves'},
};

void main() {
  final now = DateTime(2026, 5, 4, 12);
  final context = AchievementContext(categories: const {}, levelCounts: const {}, today: now);
  const win = LevelResult(completed: true, stars: 2, score: 0, time: Duration(minutes: 1), stats: {'bosses': 1});

  test('six chapters of eight nodes and a unique boss', () {
    expect(StoryData.chapters, hasLength(6));
    final bosses = <int>{};
    for (final (i, c) in StoryData.chapters.indexed) {
      expect(c.number, i + 1);
      expect(c.nodes, hasLength(9));
      expect(c.nodes.last.kind, NodeKind.boss);
      expect(c.nodes.last.params['boss'], c.bossIndex);
      bosses.add(c.bossIndex);
      final used = {for (final n in c.nodes) ?n.gameId};
      expect(used, containsAll(_games), reason: c.name);
      expect(c.nodes.where((n) => n.kind == NodeKind.scene), hasLength(2));
      expect(Gear.byId(c.gearId), isNotNull);
      expect(HeroSkins.byId(c.skinId).id, c.skinId);
    }
    expect(bosses, {10, 11, 12, 13, 14, 15});
    expect(BossData.all, hasLength(16));
    expect(BossData.all.map((b) => b.name).toSet(), hasLength(16));
  });

  test('missions only use keys their game understands, with fixed unique seeds', () {
    final seeds = <int>{};
    for (final p in StoryData.places) {
      final n = p.node;
      if (n.kind == NodeKind.scene) {
        expect(n.intro, isNotEmpty);
        continue;
      }
      expect(n.objective, isNotEmpty);
      expect(_keys[n.gameId], containsAll(n.params.keys), reason: p.id);
      expect(seeds.add(n.seed), isTrue, reason: p.id);
      expect(n.config.mission!.objective, n.objective);
    }
  });

  test('dialogue is short enough for its box', () {
    for (final p in StoryData.places) {
      for (final l in [...p.node.intro, ...p.node.outro]) {
        expect(l.text.length, lessThanOrEqualTo(125), reason: '${p.id}: ${l.text}');
        expect(l.text.runes.every((r) => r >= 32 && r < 127), isTrue, reason: l.text);
      }
    }
  });

  test('nodes unlock one by one through all chapters', () {
    final s = StoryState();
    for (final (i, p) in StoryData.places.indexed) {
      expect(StoryProgress.current(s)!.id, p.id);
      expect(StoryProgress.isUnlocked(s, p.id), isTrue);
      if (i + 1 < StoryData.places.length) {
        expect(StoryProgress.isUnlocked(s, StoryData.places[i + 1].id), isFalse);
      }
      expect(StoryProgress.chapterOpen(s, p.chapter), isTrue);
      s.nodes[p.id] = 1;
    }
    expect(StoryProgress.current(s), isNull);
    expect(StoryProgress.chaptersDone(s), 6);
    expect(StoryProgress.after('c6-boss'), isNull);
    expect(StoryProgress.after('c1-boss')!.id, 'c2-1');
  });

  test('a chapter boss gives gear and skin once, and XP for both tracks', () {
    final p = PlayerProfile();
    final boss = StoryData.node('c1-boss')!;
    final first = applyStoryResult(p, node: boss.reward, result: win, now: now, context: context);
    expect(first.unlocks, hasLength(2));
    expect(first.xp, greaterThan(0));
    expect(first.heroXp, greaterThan(0));
    expect(first.gold, greaterThan(0));
    expect(p.hero.gear, contains('blossom_staff'));
    expect(p.hero.skins, contains('mossy'));
    expect(p.counter('bossesDefeated'), 1);
    expect(p.achievements, contains('chapter_1'));
    expect(p.games['boss_duel']?.clearedCount ?? 0, 0, reason: 'the story is a separate track');
    final again = applyStoryResult(p, node: boss.reward, result: win, now: now, context: context);
    expect(again.unlocks, isEmpty);
    expect(again.firstClear, isFalse);
  });

  test('a lost mission gives nothing and keeps the node open', () {
    final p = PlayerProfile();
    const lost = LevelResult(completed: false, stars: 0, score: 0, time: Duration(seconds: 9));
    final r = applyStoryResult(p, node: StoryData.node('c1-2')!.reward, result: lost, now: now, context: context);
    expect((r.xp, r.gold, r.heroXp), (0, 0, 0));
    expect(p.story.isDone('c1-2'), isFalse);
  });

  test('scenes only record that they were seen', () {
    final p = PlayerProfile();
    const seen = LevelResult(completed: true, stars: 3, score: 0, time: Duration.zero);
    final r = applyStoryResult(p, node: StoryData.node('c1-1')!.reward, result: seen, now: now, context: context);
    expect((r.xp, r.coins, r.gold), (0, 0, 0));
    expect(p.story.isDone('c1-1'), isTrue);
    expect(p.streak.current, 0);
  });
}
