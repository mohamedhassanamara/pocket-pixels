import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_artist.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_sim.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_sprites.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_story.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

class ShadowStepGame extends CampaignGame {
  const ShadowStepGame();

  @override
  String get id => 'shadow_step';

  @override
  String get title => 'Shadow Step';

  @override
  String get tagline => 'Steal the toys back, on tiptoe';

  @override
  String get howToPlay =>
      'Stay out of the light that guards look into. Bushes hide you, deep shadow nearly does.\n'
      'Hold B to run, but running is loud. A throws a pebble: guards go and look.\n'
      'At a lock press A, then again each time the mark is in the green. Turn away to stop.\n'
      'Take the treasure, then the green door. Seen? Run, get out of sight, or hide.';

  @override
  Sprite get iconSprite => ShadowSprites.icon;

  @override
  CampaignSpec get spec => shadowSpec;

  @override
  List<String> get cast => const ['Pim the gosling', 'Nine thousand toys'];

  @override
  StageSim createSim(StageRun run) => ShadowSim(run);

  @override
  StageArtist createArtist(StageSim sim) => ShadowArtist(sim as ShadowSim);

  @override
  PadLayout padFor(StageSpec stage) => const PadLayout(PadKind.cross, ['A', 'B'], words: ['TOSS', 'RUN']);
}
