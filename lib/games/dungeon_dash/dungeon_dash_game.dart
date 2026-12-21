import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_level.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_sprites.dart';
import 'package:pocket_pixels/games/dungeon_dash/dungeon_dash_view.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class DungeonDashGame extends MiniGame {
  const DungeonDashGame();

  @override
  String get id => 'dungeon_dash';
  @override
  String get title => 'Dungeon Dash';
  @override
  String get tagline => 'Tiny floors, grumpy mushrooms.';
  @override
  String get howToPlay =>
      'Swipe or tap the pad. Foes act after you.\n'
      'Walk into foes to bonk them. ! acts next.\n'
      'Keys open doors. Raised spikes hurt.';
  @override
  GameCategory get category => GameCategory.adventure;
  @override
  Sprite get iconSprite => const [
    '2222222222222222',
    '2333233323332332',
    '2222222222222222',
    '2323332222333232',
    '2222211111122222',
    '2332111111112332',
    '2221114444111222',
    '2321110000111232',
    '2221114444441222',
    '2321110000001232',
    '2221444444441222',
    '2321000000001232',
    '2221111771111222',
    '2321117117111232',
    '2221111771111222',
    '2222222222222222',
  ];
  @override
  List<Sprite> get sprites => DashSprites.all;

  @override
  String? preLevelNote(LevelConfig config) {
    final plan = DungeonPlan(config);
    if (plan.allFoes) return 'The stairs are shut.\nMake every foe go poof first.';
    if (plan.goldKey) return 'The stairs are locked.\nFind the gold key first.';
    if (config.mission == null && plan.tier == 1) return 'See the boot? When it says FREE, foes skip a turn.';
    if (config.mission == null && plan.tier == 3) {
      return 'New: spikes.\nThey swap every turn. Step on them while they are down.';
    }
    return switch (plan.featured) {
      FoeKind.grumpcap => 'New: Grumpcap.\nNever moves. Bonks anyone who stands next to it.',
      FoeKind.bunny => 'New: Dust Bunny.\nSmall, fluffy, and acts every single turn.',
      FoeKind.pebblin => 'New: Pebblin.\nVery sturdy. Needs a little rest after each move.',
      _ => null,
    };
  }

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      DungeonDashView(config: config, onFinish: onFinish);
}
