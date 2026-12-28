import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_artist.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_sim.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_sprites.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/saga_story.dart';

class TinySagaGame extends CampaignGame {
  const TinySagaGame();

  @override
  String get id => 'tiny_saga';

  @override
  String get title => 'Tiny Saga';

  @override
  String get tagline => 'Three friends, six valleys, one soup';

  @override
  String get howToPlay =>
      'Walk with the pad. A talks, opens and rests. Touching foes starts a battle.\n'
      'Press A as the ring closes: your hits get stronger, and foes miss.\n'
      'The small sign beside a foe shows what it fears: fire, leaf, water or spark.\n'
      'Find the key, beat the guardian, leave through the gate. Beds and fires are safe spots.';

  @override
  Sprite get iconSprite => SagaSprites.icon;

  @override
  CampaignSpec get spec => sagaSpec;

  @override
  List<String> get cast => const ['Tam the tinker', 'Lark the kite rider', 'Olli the baker', 'One bucket'];

  @override
  StageSim createSim(StageRun run) => SagaSim(run);

  @override
  StageArtist createArtist(StageSim sim) => SagaArtist(sim as SagaSim);

  @override
  PadLayout padFor(StageSpec stage) => const PadLayout(PadKind.cross, ['A', 'B'], words: ['OK', 'BACK']);
}
