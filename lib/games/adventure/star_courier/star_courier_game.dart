import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_artist.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sim.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_sprites.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_story.dart';

class StarCourierGame extends CampaignGame {
  const StarCourierGame();

  @override
  String get id => 'star_courier';

  @override
  String get title => 'Star Courier';

  @override
  String get tagline => 'The mail always gets through';

  @override
  String get howToPlay =>
      'Drag anywhere to fly. The ship fires on its own, and only its red dot can be hit.\n'
      'Capsules change between spread, laser and homing. Take the one you have to make it stronger.\n'
      'B drops a bomb that clears the sky. Beat creatures without a pause for more points.\n'
      'Shoot the outer parts of a boss first, then its core while the brackets show.';

  @override
  Sprite get iconSprite => StarSprites.icon;

  @override
  CampaignSpec get spec => starSpec;

  @override
  List<String> get cast => const ['Memo the filing robot', 'Every letter in the universe'];

  @override
  StageSim createSim(StageRun run) => StarSim(run);

  @override
  StageArtist createArtist(StageSim sim) => StarArtist(sim as StarSim);

  @override
  PadLayout padFor(StageSpec stage) => const PadLayout(PadKind.none, ['B'], words: ['BOMB'], exact: true);
}
