import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/screens/adventure_hub_screen.dart';
import 'package:pocket_pixels/adventure/screens/camp_shop_screen.dart';
import 'package:pocket_pixels/adventure/screens/hero_screen.dart';
import 'package:pocket_pixels/adventure/story/credits_screen.dart';
import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/adventure/story/story_map_screen.dart';
import 'package:pocket_pixels/adventure/story/story_node_screen.dart';
import 'package:pocket_pixels/app/pixel_transition.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/casino_hub_screen.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/games/shared/game_shell.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/achievements_screen.dart';
import 'package:pocket_pixels/screens/category_screen.dart';
import 'package:pocket_pixels/screens/home_screen.dart';
import 'package:pocket_pixels/screens/level_select_screen.dart';
import 'package:pocket_pixels/screens/settings_screen.dart';
import 'package:pocket_pixels/screens/shop_screen.dart';
import 'package:pocket_pixels/screens/splash_screen.dart';
import 'package:pocket_pixels/screens/sprite_gallery_screen.dart';
import 'package:pocket_pixels/screens/stats_screen.dart';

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
        GameCategory.adventure => const AdventureHubScreen(),
        GameCategory.casino => const CasinoHubScreen(),
        final cat => CategoryScreen(category: cat),
      }),
    ),
    GoRoute(
      path: '/game/:id',
      redirect: _casinoGuard,
      pageBuilder: (c, s) => _page(c, s, LevelSelectScreen(game: gameById(s.pathParameters['id']!)!)),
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
          dailyMix: s.uri.queryParameters['mix'] == '1',
        ),
      ),
    ),
    GoRoute(path: '/hero', pageBuilder: (c, s) => _page(c, s, const HeroScreen())),
    GoRoute(path: '/camp', pageBuilder: (c, s) => _page(c, s, const CampShopScreen())),
    GoRoute(path: '/story', pageBuilder: (c, s) => _page(c, s, const StoryMapScreen())),
    GoRoute(path: '/credits', pageBuilder: (c, s) => _page(c, s, const CreditsScreen())),
    GoRoute(
      path: '/story/:node',
      pageBuilder: (c, s) =>
          _page(c, s, StoryNodeScreen(key: s.pageKey, node: StoryData.node(s.pathParameters['node']!)!)),
    ),
    GoRoute(path: '/stats', pageBuilder: (c, s) => _page(c, s, const StatsScreen())),
    GoRoute(path: '/shop', pageBuilder: (c, s) => _page(c, s, const ShopScreen())),
    GoRoute(path: '/achievements', pageBuilder: (c, s) => _page(c, s, const AchievementsScreen())),
    GoRoute(path: '/settings', pageBuilder: (c, s) => _page(c, s, const SettingsScreen())),
    GoRoute(path: '/gallery', pageBuilder: (c, s) => _page(c, s, const SpriteGalleryScreen())),
  ],
);

final routerProvider = Provider<GoRouter>((ref) => buildRouter());
