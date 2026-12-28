import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';

const int kWorlds = 6;
const int kStagesPerWorld = 5;
const int kCampaignStages = kWorlds * kStagesPerWorld;

/// Star bits of a stage.
abstract final class Goal {
  static const clear = 1;
  static const secrets = 2;
  static const swift = 4;
  static const all = 7;

  static int count(int mask) => (mask & 1) + (mask >> 1 & 1) + (mask >> 2 & 1);
}

/// The look of one world on the campaign map.
class MapLook {
  const MapLook({required this.ground, required this.patch, required this.path, required this.decor});

  /// Palette indices.
  final int ground;
  final int patch;
  final int path;

  /// Little pictures scattered over the map.
  final List<Sprite> decor;
}

class BossSpec {
  const BossSpec({required this.name, required this.sprite, required this.lines});

  final String name;
  final Sprite sprite;

  /// Two to four lines spoken before the fight.
  final List<Line> lines;
}

class WorldSpec {
  const WorldSpec({
    required this.name,
    required this.stages,
    required this.boss,
    required this.look,
    required this.music,
    required this.scene,
  });

  final String name;

  /// Five names, the last one for the boss stage.
  final List<String> stages;
  final BossSpec boss;
  final MapLook look;
  final Track music;

  /// Backdrop of the talk before the boss, without the speakers.
  final SceneArt scene;
}

/// One stage, or one part of the post-game.
class StageSpec {
  const StageSpec({
    required this.index,
    required this.name,
    required this.secrets,
    required this.targetSeconds,
    this.mode,
    this.variant = 0,
  });

  /// 0-29 for the campaign, 30 and up for the post-game.
  final int index;
  final String name;

  /// How many secrets are hidden here.
  final int secrets;
  final int targetSeconds;

  /// Set in the post-game.
  final PostMode? mode;
  final int variant;

  int get world => mode == null ? index ~/ kStagesPerWorld : 0;
  int get slot => mode == null ? index % kStagesPerWorld : 0;
  bool get isBoss => mode == null && slot == kStagesPerWorld - 1;
  bool get isPost => mode != null;
  int get allSecrets => (1 << secrets) - 1;
  String get label => isPost ? mode!.short : '${world + 1}-${slot + 1}';
}

enum RecordKind { score, time, stars }

/// A game mode that opens after the ending.
class PostMode {
  const PostMode({
    required this.id,
    required this.name,
    required this.short,
    required this.text,
    required this.record,
    this.variants = const [''],
  });

  final String id;
  final String name;

  /// A few letters for the HUD.
  final String short;
  final String text;
  final RecordKind record;

  /// Names of the separate runs in this mode, for example the four stages of a
  /// secret world.
  final List<String> variants;

  String recordKey(int variant) => variants.length == 1 ? id : '$id$variant';
}

class CampaignSpec {
  CampaignSpec({
    required this.worlds,
    required this.cover,
    required this.intro,
    required this.ending,
    required this.hero,
    required this.heroName,
    required this.secretName,
    required this.stageSecrets,
    required this.targets,
    required this.modes,
    required this.bossMusic,
    this.trialGold = const [],
    this.trialSpread = TrialTimes.usual,
    this.trialNote = '',
    this.rooms = const [],
    this.masterEnding = const [],
  }) : assert(worlds.length == kWorlds, 'six worlds'),
       assert(targets.length == kCampaignStages, 'a target time per stage');

  final List<WorldSpec> worlds;

  /// Label of the cartridge, 72x48.
  final SceneArt cover;
  final List<Scene> intro;
  final List<Scene> ending;

  /// 16x16 or smaller; stands on the map and in the epilogue.
  final Sprite hero;
  final String heroName;

  /// Plural, e.g. `star coins`.
  final String secretName;

  /// `3 star coins`, `1 star coin`. Every name is a plain plural.
  String countSecrets(int n) => '$n ${n == 1 ? secretName.substring(0, secretName.length - 1) : secretName}';

  /// Secrets per stage: normal stages, then boss stages.
  final (int, int) stageSecrets;

  /// Seconds per stage for the third star.
  final List<int> targets;
  final List<PostMode> modes;
  final Track bossMusic;

  /// Seconds for gold in the time trial of every stage.
  final List<double> trialGold;

  /// Silver and bronze as multiples of gold; closer where the pace is fixed.
  final (double, double) trialSpread;

  /// What is different in time trials, for the card before the start.
  final String trialNote;

  /// The challenge rooms, in the order they are listed.
  final List<ChallengeRoom> rooms;

  /// Shown once the last boss falls in the Master Quest.
  final List<Scene> masterEnding;

  TrialTimes trial(int stage) =>
      TrialTimes(stage < trialGold.length ? trialGold[stage] : targets[stage].toDouble(), spread: trialSpread);

  late final List<StageSpec> stages = [
    for (var i = 0; i < kCampaignStages; i++)
      StageSpec(
        index: i,
        name: worlds[i ~/ kStagesPerWorld].stages[i % kStagesPerWorld],
        secrets: i % kStagesPerWorld == kStagesPerWorld - 1 ? stageSecrets.$2 : stageSecrets.$1,
        targetSeconds: targets[i],
      ),
  ];

  late final List<StageSpec> postStages = [
    for (final (mode, variant) in [
      for (final m in modes)
        for (var v = 0; v < m.variants.length; v++) (m, v),
    ])
      StageSpec(
        index:
            kCampaignStages + modes.take(modes.indexOf(mode)).fold<int>(0, (a, m) => a + m.variants.length) + variant,
        name: mode.variants[variant].isEmpty ? mode.name : mode.variants[variant],
        secrets: 0,
        targetSeconds: 0,
        mode: mode,
        variant: variant,
      ),
  ];

  /// Any stage by its index; out of range falls back to the first one.
  StageSpec stageAt(int index) {
    if (index >= 0 && index < kCampaignStages) return stages[index];
    final post = index - kCampaignStages;
    return post >= 0 && post < postStages.length ? postStages[post] : stages.first;
  }
}
