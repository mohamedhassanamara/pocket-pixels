import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/apply_special.dart';

/// Who is talking in a dialogue scene.
enum Speaker { hero, fern, turnip, boss, narrator }

class Line {
  const Line(this.speaker, this.text);

  final Speaker speaker;

  /// `{hero}` is replaced by the hero's name.
  final String text;
}

enum NodeKind { scene, mission, boss }

class StoryNode {
  /// A scene that only has dialogue.
  const StoryNode.scene(this.title, this.intro)
    : kind = NodeKind.scene,
      gameId = null,
      objective = '',
      seed = 0,
      difficulty = 0,
      levelIndex = 0,
      params = const {},
      outro = const [];

  /// A mission played on one of the Adventure games.
  const StoryNode.mission(
    this.title, {
    required String this.gameId,
    required this.objective,
    required this.seed,
    required this.difficulty,
    required this.params,
    this.levelIndex = 0,
    this.intro = const [],
    this.outro = const [],
    this.kind = NodeKind.mission,
  });

  final String title;
  final NodeKind kind;
  final String? gameId;
  final String objective;
  final int seed;
  final double difficulty;

  /// Only meaningful for games with hand-made levels.
  final int levelIndex;
  final Map<String, int> params;
  final List<Line> intro;
  final List<Line> outro;

  LevelConfig get config => LevelConfig(
    levelIndex: levelIndex,
    seed: seed,
    difficulty: difficulty,
    mission: StoryMission(objective: objective, params: params),
  );
}

class StoryChapter {
  const StoryChapter({
    required this.number,
    required this.name,
    required this.ground,
    required this.detail,
    required this.path,
    required this.gearId,
    required this.skinId,
    required this.nodes,
  });

  final int number;
  final String name;

  /// Palette indexes used to paint the map.
  final int ground;
  final int detail;
  final int path;

  /// Rewards for the first win against the chapter boss.
  final String gearId;
  final String skinId;

  /// Eight nodes followed by the boss.
  final List<StoryNode> nodes;

  /// Index of the chapter boss in `BossData.all`.
  int get bossIndex => 9 + number;

  String nodeId(int index) => nodes[index].kind == NodeKind.boss ? 'c$number-boss' : 'c$number-${index + 1}';
}

/// A node together with its place in the story.
class StoryPlace {
  const StoryPlace(this.chapter, this.index);

  final StoryChapter chapter;
  final int index;

  StoryNode get node => chapter.nodes[index];
  String get id => chapter.nodeId(index);

  StoryReward get reward => StoryReward(
    nodeId: id,
    gameId: node.gameId,
    gearId: node.kind == NodeKind.boss ? chapter.gearId : null,
    skinId: node.kind == NodeKind.boss ? chapter.skinId : null,
  );
}
