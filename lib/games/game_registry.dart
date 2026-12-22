import 'package:pocket_pixels/games/adventure/hollow_blade/hollow_blade_game.dart';
import 'package:pocket_pixels/games/adventure/knight_brawl/knight_brawl_game.dart';
import 'package:pocket_pixels/games/adventure/mine_runner/mine_runner_game.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/pixel_quest_game.dart';
import 'package:pocket_pixels/games/adventure/pixel_rally/pixel_rally_game.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_step_game.dart';
import 'package:pocket_pixels/games/adventure/star_courier/star_courier_game.dart';
import 'package:pocket_pixels/games/adventure/tiny_saga/tiny_saga_game.dart';
import 'package:pocket_pixels/games/arrow_flanker/arrow_flanker_game.dart';
import 'package:pocket_pixels/games/block_drop/block_drop_game.dart';
import 'package:pocket_pixels/games/breath_orb/breath_orb_game.dart';
import 'package:pocket_pixels/games/brick_bounce/brick_bounce_game.dart';
import 'package:pocket_pixels/games/bubble_pop/bubble_pop_game.dart';
import 'package:pocket_pixels/games/color_clash/color_clash_game.dart';
import 'package:pocket_pixels/games/crate_push/crate_push_game.dart';
import 'package:pocket_pixels/games/dice_duel/dice_duel_game.dart';
import 'package:pocket_pixels/games/echo_tones/echo_tones_game.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/gem_swap/gem_swap_game.dart';
import 'package:pocket_pixels/games/go_no_go/go_no_go_game.dart';
import 'package:pocket_pixels/games/grid_recall/grid_recall_game.dart';
import 'package:pocket_pixels/games/koi_pond/koi_pond_game.dart';
import 'package:pocket_pixels/games/lantern_drift/lantern_drift_game.dart';
import 'package:pocket_pixels/games/laser_mirrors/laser_mirrors_game.dart';
import 'package:pocket_pixels/games/light_flip/light_flip_game.dart';
import 'package:pocket_pixels/games/lucky_wheel/lucky_wheel_game.dart';
import 'package:pocket_pixels/games/market_list/market_list_game.dart';
import 'package:pocket_pixels/games/matchday/matchday_game.dart';
import 'package:pocket_pixels/games/mega_reels/mega_reels_game.dart';
import 'package:pocket_pixels/games/n_back_blocks/n_back_blocks_game.dart';
import 'package:pocket_pixels/games/number_hunt/number_hunt_game.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_game.dart';
import 'package:pocket_pixels/games/pipe_flow/pipe_flow_game.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_game.dart';
import 'package:pocket_pixels/games/pixel_paint/pixel_paint_game.dart';
import 'package:pocket_pixels/games/pixel_pairs/pixel_pairs_game.dart';
import 'package:pocket_pixels/games/pixel_slots/pixel_slots_game.dart';
import 'package:pocket_pixels/games/plinko_drop/plinko_drop_game.dart';
import 'package:pocket_pixels/games/quick_count/quick_count_game.dart';
import 'package:pocket_pixels/games/rain_window/rain_window_game.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_game.dart';
import 'package:pocket_pixels/games/sand_garden/sand_garden_game.dart';
import 'package:pocket_pixels/games/scratch_win/scratch_win_game.dart';
import 'package:pocket_pixels/games/signal_watch/signal_watch_game.dart';
import 'package:pocket_pixels/games/slide_15/slide_15_game.dart';
import 'package:pocket_pixels/games/steady_path/steady_path_game.dart';
import 'package:pocket_pixels/games/tidy_up/tidy_up_game.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_game.dart';
import 'package:pocket_pixels/games/trail_recall/trail_recall_game.dart';

/// Every game in the app. Add a game by adding its folder and one line here.
const List<MiniGame> gameRegistry = [
  BubblePopGame(),
  BreathOrbGame(),
  SandGardenGame(),
  TidyUpGame(),
  PixelPaintGame(),
  KoiPondGame(),
  LanternDriftGame(),
  RainWindowGame(),
  ColorClashGame(),
  NumberHuntGame(),
  GoNoGoGame(),
  ArrowFlankerGame(),
  SteadyPathGame(),
  OddOneOutGame(),
  SignalWatchGame(),
  QuickCountGame(),
  PixelPairsGame(),
  EchoTonesGame(),
  GridRecallGame(),
  NBackBlocksGame(),
  MarketListGame(),
  RoomShiftGame(),
  TrailRecallGame(),
  TonePairsGame(),
  Slide15Game(),
  LightFlipGame(),
  CratePushGame(),
  BrickBounceGame(),
  BlockDropGame(),
  PipeFlowGame(),
  GemSwapGame(),
  LaserMirrorsGame(),
  PixelQuestGame(),
  HollowBladeGame(),
  StarCourierGame(),
  KnightBrawlGame(),
  MineRunnerGame(),
  PixelRallyGame(),
  ShadowStepGame(),
  TinySagaGame(),
  PixelSlotsGame(),
  MegaReelsGame(),
  PixelDerbyGame(),
  LuckyWheelGame(),
  PlinkoDropGame(),
  ScratchWinGame(),
  DiceDuelGame(),
  MatchdayGame(),
];

MiniGame? gameById(String id) {
  for (final g in gameRegistry) {
    if (g.id == id) return g;
  }
  return null;
}

/// `48 games`, `1 game`: the only place game counts are put into words.
String gameCountLabel([GameCategory? category]) {
  final n = category == null ? gameRegistry.length : gamesIn(category).length;
  return n == 1 ? '1 game' : '$n games';
}

List<MiniGame> gamesIn(GameCategory category) => [
  for (final g in gameRegistry)
    if (g.category == category) g,
];
