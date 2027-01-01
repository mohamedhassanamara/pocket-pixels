import 'dart:ui' show Rect;

import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_artist.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sim.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_sprites.dart';
import 'package:pocket_pixels/games/adventure/hollow_blade/blade_story.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/pad.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

class HollowBladeGame extends CampaignGame {
  const HollowBladeGame();

  @override
  String get id => 'hollow_blade';

  @override
  String get title => 'Hollow Blade';

  @override
  String get tagline => 'Sword, tools and six old keeps';

  @override
  String get howToPlay =>
      'Find the stairs, room by room. A swings the sword, hold B for the shield, C dashes.\n'
      'D uses your tool. Tap the tool box to change it.\n'
      'Barred doors open when a room is solved: beat its creatures or finish its puzzle.\n'
      'Strike bosses while they are dizzy. The right tool stops an attack early.';

  @override
  Sprite get iconSprite => BladeSprites.icon;

  @override
  CampaignSpec get spec => bladeSpec;

  @override
  List<String> get cast => const ['Bram the lamplighter', 'The echo in the blade'];

  @override
  StageSim createSim(StageRun run) => BladeSim(run);

  @override
  StageArtist createArtist(StageSim sim) => BladeArtist(sim as BladeSim);

  @override
  PadLayout padFor(StageSpec stage) => const PadLayout(
    PadKind.cross,
    ['A', 'B', 'C', 'D'],
    words: ['SWORD', 'BLOCK', 'DASH', 'TOOL'],
    repeat: true,
    // The tool box.
    keep: Rect.fromLTRB(74, 230, 106, 262),
  );
}
