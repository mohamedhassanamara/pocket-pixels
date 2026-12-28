import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_artist.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sim.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_sprites.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_story.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

class PixelQuestGame extends CampaignGame {
  const PixelQuestGame();

  @override
  String get id => 'pixel_quest';

  @override
  String get title => 'Pixel Quest';

  @override
  String get tagline => 'Run, jump and ring the bells';

  @override
  String get howToPlay =>
      'Run right and ring the bell. A jumps: hold it for a high jump.\n'
      'Hop on creatures, but not on spiky ones. Hit blocks from below.\n'
      'An apple makes you big. A bloom gives sparks: throw them with B.\n'
      'Bosses blink before they attack. Jump on them while they are dizzy.';

  @override
  Sprite get iconSprite => QuestSprites.icon;

  @override
  CampaignSpec get spec => questSpec;

  @override
  List<String> get cast => const ['Mayor Moth', 'The snails of Clover Fields'];

  @override
  StageSim createSim(StageRun run) => QuestSim(run);

  @override
  StageArtist createArtist(StageSim sim) => QuestArtist(sim as QuestSim);

  @override
  PadLayout padFor(StageSpec stage) => const PadLayout(PadKind.sides, ['A', 'B'], words: ['JUMP', 'SPARK'], wide: true);
}
