import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/app/pixel_transition.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/casino_hub_screen.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_map.dart';
import 'package:pocket_pixels/games/depth/play_modes.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/games/shared/game_shell.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/achievements_screen.dart';
import 'package:pocket_pixels/screens/adventure_screen.dart';
import 'package:pocket_pixels/screens/category_screen.dart';
import 'package:pocket_pixels/screens/challenge_rooms_screen.dart';
import 'package:pocket_pixels/screens/gauntlet_screen.dart';
import 'package:pocket_pixels/screens/home_screen.dart';
import 'package:pocket_pixels/screens/level_select_screen.dart';
import 'package:pocket_pixels/screens/run_screen.dart';
import 'package:pocket_pixels/screens/settings_screen.dart';
import 'package:pocket_pixels/screens/shop_screen.dart';
import 'package:pocket_pixels/screens/splash_screen.dart';
import 'package:pocket_pixels/screens/sprite_gallery_screen.dart';
import 'package:pocket_pixels/screens/stats_screen.dart';
import 'package:pocket_pixels/screens/trophy_hall_screen.dart';
import 'package:pocket_pixels/screens/world_map_screen.dart';

Page<void> _page(BuildContext context, GoRouterState state, Widget child) {
  final reduce = ProviderScope.containerOf(context).read(progressProvider).settings.reduceMotion;
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: reduce ? Duration.zero : const Duration(milliseconds: 260),
    reverseTransitionDuration: Duration.zero,
    transitionsBuilder: (context, animation, secondary, child) =>
        reduce ? child : PixelWipe(animation: animation, child: child),
  );
}

/// Casino pages do not exist while the category is hidden, and its games are
/// locked while the balance is 0.
String? _casinoGuard(BuildContext context, GoRouterState state) {
  final params = state.pathParameters;
  final isCasino =
      params['cat'] == GameCategory.casino.name || gameById(params['id'] ?? '')?.category == GameCategory.casino;
  if (!isCasino) return null;
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(bankrollServiceProvider).checkRefill();
  final p = container.read(progressProvider);
  if (p.settings.hideCasino) return '/';
  return params['id'] != null && p.bankroll.empty ? '/category/${GameCategory.casino.name}' : null;
}

/// Debug aid: `flutter run --dart-define=START=/play/pixel_pairs/0`.
const _start = String.fromEnvironment('START', defaultValue: '/splash');

GoRouter buildRouter({String initialLocation = _start}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: '/splash', pageBuilder: (c, s) => _page(c, s, const SplashScreen())),
    GoRoute(path: '/', pageBuilder: (c, s) => _page(c, s, const HomeScreen())),
    GoRoute(
      path: '/category/:cat',
      redirect: _casinoGuard,
      pageBuilder: (c, s) => _page(c, s, switch (GameCategory.values.byName(s.pathParameters['cat']!)) {
        GameCategory.casino => const CasinoHubScreen(),
        GameCategory.adventure => const AdventureScreen(),
        final cat => CategoryScreen(category: cat),
      }),
    ),
    GoRoute(
      path: '/game/:id',
      redirect: _casinoGuard,
      pageBuilder: (c, s) => _page(c, s, switch (gameById(s.pathParameters['id']!)!) {
        final CampaignGame g => CampaignMapScreen(game: g),
        final g when g.hasWorlds => WorldMapScreen(game: g),
        final g => LevelSelectScreen(game: g),
      }),
    ),
    GoRoute(
      path: '/play/:id/:level',
      redirect: _casinoGuard,
      pageBuilder: (c, s) => _page(
        c,
        s,
        GameShell(
          key: ValueKey('${s.pathParameters['id']}/${s.pathParameters['level']}/${s.uri.query}'),
          game: gameById(s.pathParameters['id']!)!,
          levelIndex: int.parse(s.pathParameters['level']!),
          mode: modeFromCode(s.uri.queryParameters['mode']),
          dailyMix: s.uri.queryParameters['mix'] == '1',
        ),
      ),
    ),
    GoRoute(path: '/daily', pageBuilder: (c, s) => _page(c, s, const HomeScreen(daily: true))),
    GoRoute(path: '/gauntlet', pageBuilder: (c, s) => _page(c, s, const GauntletScreen())),
    GoRoute(
      path: '/run/gauntlet/:week',
      pageBuilder: (c, s) => _page(c, s, GauntletRunScreen(week: int.parse(s.pathParameters['week']!))),
    ),
    GoRoute(
      path: '/run/endless/:id',
      redirect: (c, s) => gameById(s.pathParameters['id']!)?.hasWorlds ?? false ? null : '/',
      pageBuilder: (c, s) => _page(c, s, EndlessRunScreen(game: gameById(s.pathParameters['id']!)!)),
    ),
    GoRoute(
      path: '/rooms/:id',
      redirect: (c, s) => gameById(s.pathParameters['id']!) is CampaignGame ? null : '/',
      pageBuilder: (c, s) =>
          _page(c, s, ChallengeRoomsScreen(game: gameById(s.pathParameters['id']!)! as CampaignGame)),
    ),
    GoRoute(path: '/trophies', pageBuilder: (c, s) => _page(c, s, const TrophyHallScreen())),
    GoRoute(path: '/stats', pageBuilder: (c, s) => _page(c, s, const StatsScreen())),
    GoRoute(path: '/shop', pageBuilder: (c, s) => _page(c, s, const ShopScreen())),
    GoRoute(path: '/achievements', pageBuilder: (c, s) => _page(c, s, const AchievementsScreen())),
    GoRoute(path: '/settings', pageBuilder: (c, s) => _page(c, s, const SettingsScreen())),
    GoRoute(path: '/gallery', pageBuilder: (c, s) => _page(c, s, const SpriteGalleryScreen())),
  ],
);

final routerProvider = Provider<GoRouter>((ref) => buildRouter());
