import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_artist.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sim.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_sprites.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/rally_story.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

class PixelRallyGame extends CampaignGame {
  const PixelRallyGame();

  @override
  String get id => 'pixel_rally';

  @override
  String get title => 'Pixel Rally';

  @override
  String get tagline => 'Six cups and a tin car';

  @override
  String get howToPlay =>
      'The car drives on its own. Slide the wheel to steer, or tilt the phone (see Settings).\n'
      'Hold A in bends to drift. That fills the bar, and B turns it into turbo.\n'
      'Boxes hold a slick, a shell or a fizzy drink. C uses it. Nobody gets hurt.\n'
      'Finish third or better. In a final, finish before the champion, and mind the blinking signs.';

  @override
  Sprite get iconSprite => RallySprites.icon;

  @override
  CampaignSpec get spec => rallySpec;

  @override
  List<String> get cast => const ['Grandpa Gus', 'Biscuit the car', 'Dot, Zip, Moss, Bruno and Pearl'];

  @override
  StageSim createSim(StageRun run) => RallySim(run);

  @override
  StageArtist createArtist(StageSim sim) => RallyArtist(sim as RallySim);

  @override
  PadLayout padFor(StageSpec stage) =>
      const PadLayout(PadKind.wheel, ['A', 'B', 'C'], words: ['DRIFT', 'TURBO', 'ITEM']);
}
