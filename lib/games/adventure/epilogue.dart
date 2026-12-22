import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// All campaigns, in shelf order.
List<CampaignGame> get campaigns => [
  for (final g in gameRegistry)
    if (g is CampaignGame) g,
];

/// Whether every campaign was played to its end.
bool epilogueOpen(PlayerProfile p) => campaigns.every((g) => p.peekCampaign(g.id)?.endingSeen ?? false);

/// The secret story after all eight: the heroes meet on the empty shelf.
List<Scene> epilogue() {
  final heroes = {for (final g in campaigns) g.id: g.spec.hero};
  ArtPiece at(String id, double x, double y, {double bob = 0, double scale = 2}) =>
      ArtPiece(heroes[id]!, x, y, scale: scale, bob: bob);
  const shelf = SceneArt(sky: 1, ground: 15, horizon: 0.72, glow: 2);
  const table = SceneArt(sky: 0, ground: 15, horizon: 0.66, glow: 6, stars: true);
  return [
    Scene(shelf.plus([at('pixel_quest', 60, 160, scale: 3), at('hollow_blade', 124, 160, scale: 3)]), const [
      Line('', 'At night, when the screen is dark, somebody knocks on a cartridge.'),
      Line('Dot', 'Hello? I followed the blank page and it ended HERE.'),
      Line('Wren', 'I live next door, I think. I always heard bells through the wall.'),
    ]),
    Scene(
      shelf.plus([
        at('star_courier', 34, 160),
        at('knight_brawl', 74, 164),
        at('mine_runner', 112, 160),
        at('pixel_rally', 148, 164),
      ]),
      const [
        Line('Juno', 'Parcel for "the whole shelf". Eight signatures, please.'),
        Line('Pom', 'It smells of pie. Is it pie? I can sign with pie.'),
        Line('Tilly', 'Sorry I am late, I came by minecart. Kiki took the turns.'),
        Line('Kiki', 'We were not late. We were two corners early.'),
      ],
    ),
    Scene(shelf.plus([at('tiny_saga', 62, 160, scale: 3), at('shadow_step', 128, 162, scale: 3)]), const [
      Line('Olli', 'I brought soup for eight. Wait, there are only seven of us.'),
      Line('Miso', 'I have been here the entire time.'),
      Line('Olli', '...Soup for eight, then.'),
    ]),
    Scene(
      table.plus([
        for (final (i, g) in campaigns.indexed) at(g.id, 26.0 + (i % 4) * 43, i < 4 ? 132 : 172, bob: 1.0 + i % 3),
      ]),
      const [
        Line('Juno', 'The parcel says: "To everybody who kept going. Open together."'),
        Line('', 'Inside was gold paint. Exactly enough for eight cartridges.'),
        Line('Dot', 'So whoever is holding the machine did ALL of that?'),
        Line('', 'Eight small faces turned, and looked straight at you. THANK YOU.'),
      ],
    ),
  ];
}
