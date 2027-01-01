import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_artist.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_sim.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_sprites.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/brawl_story.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

class KnightBrawlGame extends CampaignGame {
  const KnightBrawlGame();

  @override
  String get id => 'knight_brawl';

  @override
  String get title => 'Knight Brawl';

  @override
  String get tagline => 'One small knight, one big street';

  @override
  String get howToPlay =>
      'Left and right to walk, up and down to change lanes. A three times is a combo, B hits hard.\n'
      'C jumps; A in the air is a flying kick. D clears the street but costs a heart.\n'
      'Walk into a dazed rascal to grab it: A for a knee, B to throw it into the others.\n'
      'Break crates for snacks, weapons and recipe pages. Bosses are weak while they see stars.';

  @override
  Sprite get iconSprite => BrawlSprites.icon;

  @override
  CampaignSpec get spec => brawlSpec;

  @override
  List<String> get cast => const ['Petra the smith', 'Four hundred crates'];

  @override
  StageSim createSim(StageRun run) => BrawlSim(run);

  @override
  StageArtist createArtist(StageSim sim) => BrawlArtist(sim as BrawlSim);

  @override
  PadLayout padFor(StageSpec stage) => const PadLayout(
    PadKind.cross,
    ['A', 'B', 'C', 'D'],
    words: ['PUNCH', 'HEAVY', 'JUMP', 'CLEAR'],
    lanes: true,
    repeat: true,
  );
}
