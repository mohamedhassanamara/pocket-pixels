import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/meta/achievements.dart';
import 'package:pocket_pixels/meta/shop.dart';
import 'package:pocket_pixels/meta/your_mix.dart';
import 'package:pocket_pixels/progress/apply_result.dart';
import 'package:pocket_pixels/progress/gauntlet_result.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_repository.dart';

/// Overridden in `main.dart` with the real repository.
final progressRepositoryProvider = Provider<ProgressRepository>((ref) => InMemoryProgressRepository());

/// Overridden in `main.dart` with the profile loaded before `runApp`.
final initialProfileProvider = Provider<PlayerProfile>((ref) => PlayerProfile());

/// Injectable clock for tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final progressProvider = NotifierProvider<ProgressController, PlayerProfile>(ProgressController.new);

class ProgressController extends Notifier<PlayerProfile> {
  final _random = math.Random();

  @override
  PlayerProfile build() {
    final p = ref.read(initialProfileProvider).copy();
    final now = ref.read(clockProvider)();
    ensureMissionsForToday(p, now);
    // Covers a week that passed while the app was closed.
    if (BankrollRules.refill(p.bankroll, now)) unawaited(ref.read(progressRepositoryProvider).save(p));
    return p;
  }

  DateTime get _now => ref.read(clockProvider)();

  AchievementContext get _context => AchievementContext(
    categories: {for (final g in gameRegistry) g.id: g.category},
    levelCounts: {for (final g in gameRegistry) g.id: g.levelCount},
    today: _now,
  );

  /// Copies the profile, applies [change], publishes and persists it.
  T _mutate<T>(T Function(PlayerProfile p) change) {
    final next = state.copy();
    final out = change(next);
    state = next;
    unawaited(ref.read(progressRepositoryProvider).save(next));
    return out;
  }

  /// Changes the profile from outside this class. [change] edits a copy that
  /// is then published and saved.
  T update<T>(T Function(PlayerProfile p) change) => _mutate(change);

  /// Like [update], then unlocks any awards the change earned.
  void updateAndCheck(void Function(PlayerProfile p) change) => _mutate((p) {
    change(p);
    Achievements.check(p, _context);
  });

  Reward recordResult(MiniGame game, LevelConfig config, LevelResult result) => _mutate(
    (p) => applyResult(
      p,
      gameId: game.id,
      category: game.category,
      levelIndex: config.levelIndex,
      mode: config.mode,
      result: result,
      now: _now,
      context: _context,
    ),
  );

  /// Keeps the best Endless run of a game: the rounds cleared.
  void recordEndless(String gameId, int rounds) {
    final old = state.peekGame(gameId)?.record(LevelMode.endless, 0);
    if (rounds <= (old?.bestScore ?? 0)) return;
    updateAndCheck((p) {
      p.game(gameId).mode(LevelMode.endless)[0] = LevelRecord(
        stars: 1,
        bestScore: rounds,
        plays: (old?.plays ?? 0) + 1,
      );
      p.maxCounter('endlessRounds', rounds);
    });
  }

  /// Keeps a finished gauntlet. Returns whether it is the best of its week.
  bool recordGauntlet(int week, int points, int stars) {
    final best = points > (state.gauntlets[week]?.points ?? 0);
    updateAndCheck((p) {
      final g = p.gauntlets.putIfAbsent(week, GauntletResult.new)..runs += 1;
      if (best) {
        g
          ..points = points
          ..stars = stars;
      }
      p
        ..addCounter('gauntlets', 1)
        ..maxCounter('gauntletStars', stars);
    });
    return best;
  }

  /// Called when the date may have rolled over (e.g. app resumed).
  void refreshDay() {
    if (state.missionDateKey != dateKey(_now)) _mutate((p) => ensureMissionsForToday(p, _now));
    if (BankrollRules.refillWait(state.bankroll, _now) == Duration.zero) {
      _mutate((p) => BankrollRules.refill(p.bankroll, _now));
    }
  }

  void updateSettings(void Function(Settings s) change) => _mutate((p) => change(p.settings));

  void markTutorialSeen(String gameId) {
    if (state.peekGame(gameId)?.tutorialSeen ?? false) return;
    _mutate((p) => p.game(gameId).tutorialSeen = true);
  }

  /// Buys [id] if affordable. Returns true on success.
  bool buy(String id) {
    final item = Shop.byId(id);
    if (item == null || item.reward || state.owned.contains(id) || state.coins < item.price) return false;
    _mutate((p) {
      p
        ..coins -= item.price
        ..owned.add(id);
      Achievements.check(p, _context);
    });
    equip(id);
    return true;
  }

  void equip(String id) {
    final item = Shop.byId(id);
    if (item == null || (item.reward || item.price > 0) && !state.owned.contains(id)) return;
    _mutate((p) {
      switch (item.kind) {
        case CosmeticKind.theme:
          p.theme = id;
        case CosmeticKind.frame:
          p.hudFrame = id;
        case CosmeticKind.pet:
          p.pet = id;
        case CosmeticKind.cartridge:
          p.cartridge = id;
        case CosmeticKind.badge:
          p.badge = p.badge == id ? '' : id;
      }
    });
  }

  /// The eight heroes have met: gives the golden cartridges, once.
  void finishEpilogue() => _mutate((p) {
    if (p.owned.add(Shop.goldenCartridge)) p.cartridge = Shop.goldenCartridge;
    Achievements.check(p, _context);
  });

  void addMoodBefore(String gameId, int mood) =>
      _mutate((p) => p.moods.add(MoodEntry(dateKey: dateKey(_now), gameId: gameId, before: mood)));

  void addMoodAfter(int mood) => _mutate((p) {
    if (p.moods.isNotEmpty && p.moods.last.after == null) p.moods.last.after = mood;
    if (p.moods.length > 60) p.moods.removeRange(0, p.moods.length - 60);
  });

  /// Draws the next game of Your Mix and remembers it, so it does not come
  /// back soon.
  ({MiniGame game, int level}) drawMix() => _mutate((p) {
    final game = YourMix.draw(gameRegistry, p.mixRecent, _random);
    p.mixRecent.add(game.id);
    if (p.mixRecent.length > YourMix.memory) p.mixRecent.removeRange(0, p.mixRecent.length - YourMix.memory);
    return (game: game, level: YourMix.level(game, p, _random));
  });

  /// Counts a cleared game of Your Mix.
  void addMixClear() => updateAndCheck((p) => p.addCounter('mixGames', 1));

  Future<void> resetAll() async {
    final settings = state.settings;
    // Chips and their timer stay, or a reset would be a free refill.
    final bank = state.bankroll;
    await ref.read(progressRepositoryProvider).reset();
    final fresh = PlayerProfile(
      settings: settings,
      createdAt: _now.millisecondsSinceEpoch,
      bankroll: BankrollState(chips: bank.chips, bankruptAtMs: bank.bankruptAtMs),
    );
    ensureMissionsForToday(fresh, _now);
    state = fresh;
    unawaited(ref.read(progressRepositoryProvider).save(fresh));
  }
}
