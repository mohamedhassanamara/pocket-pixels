import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_artist.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sim.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_sprites.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_story.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/runner_wardrobe.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_shop.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

class MineRunnerGame extends CampaignGame {
  const MineRunnerGame();

  @override
  String get id => 'mine_runner';

  @override
  String get title => 'Mine Runner';

  @override
  String get tagline => 'Run down, all the way down';

  @override
  String get howToPlay =>
      'Tilly runs on her own. A or a tap jumps, longer for a higher jump. B or a swipe down slides.\n'
      'Hold the jump under a golden ring to swing. In a minecart, A and B change rails.\n'
      'Four hits send you back to the flag. Do not let the big one behind you catch up.\n'
      'Dodge what a boss throws, then run into the glowing ore to throw it back.';

  @override
  Sprite get iconSprite => RunnerSprites.icon;

  @override
  CampaignSpec get spec => runnerSpec;

  @override
  List<String> get cast => const ['Pip the canary', 'The people of Underhill'];

  @override
  CampaignShop get shop => kOutfitter;

  @override
  StageSim createSim(StageRun run) => RunnerSim(run);

  @override
  StageArtist createArtist(StageSim sim) => RunnerArtist(sim as RunnerSim);

  @override
  PadLayout padFor(StageSpec stage) => const PadLayout(PadKind.none, ['A', 'B'], words: ['JUMP', 'SLIDE']);
}
