import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/game_registry.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/progress/progress_repository.dart';

void main() {
  final noon = DateTime(2026, 3, 1, 12);

  test('settling moves chips, net and rounds together', () {
    final b = BankrollState();
    expect(BankrollRules.settle(b, bet: 50, payout: 120, now: noon), isTrue);
    expect((b.chips, b.net, b.rounds), (1070, 70, 1));
    expect(BankrollRules.settle(b, bet: 2000, payout: 0, now: noon), isFalse);
    expect(BankrollRules.settle(b, bet: 0, payout: 0, now: noon), isFalse);
    expect((b.chips, b.net, b.rounds), (1070, 70, 1));
  });

  const week = Duration(days: 7);

  BankrollState emptied() {
    final b = BankrollState(chips: 10);
    BankrollRules.settle(b, bet: 10, payout: 0, now: noon);
    return b;
  }

  test('time never changes a balance above 0', () {
    for (final chips in [1, 9, 10, 999, 1000, 5000]) {
      final b = BankrollState(chips: chips);
      for (final days in [0, 1, 7, 8, 400]) {
        expect(BankrollRules.refill(b, noon.add(Duration(days: days))), isFalse);
        expect(BankrollRules.refillWait(b, noon.add(Duration(days: days))), isNull);
      }
      expect(b.chips, chips);
      expect(b.bankruptAtMs, 0);
    }
  });

  test('reaching 0 refills to exactly 1000 after 7 days and not before', () {
    final b = emptied();
    expect(b.bankruptAtMs, noon.millisecondsSinceEpoch);
    expect(BankrollRules.refillWait(b, noon), week);
    for (final d in [Duration.zero, const Duration(days: 1), week - const Duration(milliseconds: 1)]) {
      expect(BankrollRules.refill(b, noon.add(d)), isFalse, reason: '$d');
      expect(b.chips, 0);
    }
    expect(BankrollRules.refill(b, noon.add(week)), isTrue);
    expect((b.chips, b.bankruptAtMs, b.net), (1000, 0, -10));
    expect(BankrollRules.refill(b, noon.add(week * 3)), isFalse, reason: 'one refill per time at 0');
  });

  test('a clock set back keeps waiting for 7 full days after the balance hit 0', () {
    final b = emptied();
    final before = noon.subtract(const Duration(days: 30));
    expect(BankrollRules.refill(b, before), isFalse);
    expect(BankrollRules.refillWait(b, before), week);
    expect(BankrollRules.refill(b, before.add(week)), isFalse);
    expect(BankrollRules.refill(b, noon.add(week)), isTrue);
  });

  test('every balance above 0 can be played at a low-stakes game', () {
    for (var chips = 1; chips < 10; chips++) {
      final low = BankrollRules.betsFor(chips, lowStakes: true);
      expect(BankrollRules.canBet(BankrollState(chips: chips), low.first), isTrue);
      expect(BankrollRules.betsFor(chips, lowStakes: false), BankrollRules.bets);
    }
    expect(BankrollRules.betsFor(10, lowStakes: true), BankrollRules.bets);
    expect(gamesIn(GameCategory.casino).cast<CasinoGame>().any((g) => g.lowStakes), isTrue);
  });

  test('the wait is written in days, hours or minutes', () {
    expect(formatRefillWait(const Duration(days: 6, hours: 14, minutes: 9)), '6d 14h');
    expect(formatRefillWait(const Duration(hours: 14, minutes: 20)), '14h 20m');
    expect(formatRefillWait(const Duration(minutes: 3, seconds: 5)), '3m 05s');
  });

  group('in the app', () {
    (ProviderContainer, InMemoryProgressRepository) open(PlayerProfile p, DateTime Function() clock) {
      final repo = InMemoryProgressRepository();
      final c = ProviderContainer(
        overrides: [
          progressRepositoryProvider.overrideWithValue(repo),
          initialProfileProvider.overrideWithValue(p),
          clockProvider.overrideWithValue(clock),
        ],
      );
      addTearDown(c.dispose);
      return (c, repo);
    }

    test('the refill survives an app restart and is saved', () async {
      var now = noon;
      final (first, repo) = open(PlayerProfile(bankroll: BankrollState(chips: 10)), () => now);
      expect(first.read(bankrollServiceProvider).settle(bet: 10, payout: 0), isTrue);
      expect((await repo.load()).bankroll.bankruptAtMs, noon.millisecondsSinceEpoch);

      now = noon.add(const Duration(days: 6, hours: 23));
      final (second, _) = open(await repo.load(), () => now);
      expect(second.read(progressProvider).bankroll.chips, 0);

      now = noon.add(week);
      final (third, repo3) = open(await repo.load(), () => now);
      expect(third.read(progressProvider).bankroll.chips, 1000);
      expect((await repo3.load()).bankroll.chips, 1000);
    });

    test('resuming the app after the wait refills', () {
      var now = noon;
      final (c, _) = open(PlayerProfile(bankroll: BankrollState(chips: 10)), () => now);
      c.read(bankrollServiceProvider).settle(bet: 10, payout: 0);
      c.read(progressProvider.notifier).refreshDay();
      expect(c.read(progressProvider).bankroll.chips, 0);
      now = noon.add(week);
      c.read(progressProvider.notifier).refreshDay();
      expect(c.read(progressProvider).bankroll.chips, 1000);
    });

    test('resetting progress is not a refill', () async {
      final (c, _) = open(PlayerProfile(xp: 50, bankroll: emptied()), () => noon);
      await c.read(progressProvider.notifier).resetAll();
      final p = c.read(progressProvider);
      expect((p.xp, p.bankroll.chips, p.bankroll.bankruptAtMs), (0, 0, noon.millisecondsSinceEpoch));
    });
  });

  test('the old refill code is gone', () {
    final old = RegExp('luckyRefill|dailyRefill|luckyReady|Lucky Refill|daily refill', caseSensitive: false);
    for (final f in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      expect(old.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('the reminder speaks up every 15 minutes of play', () {
    final clock = CasinoSessionClock();
    final said = <int>[];
    for (var s = 0; s < 31 * 60; s++) {
      final m = clock.add(const Duration(seconds: 1));
      if (m != null) said.add(m);
    }
    expect(said, [15, 30]);
  });

  group('table goals', () {
    RoundOutcome win([Set<String> tags = const {}]) => RoundOutcome(bet: 10, payout: 30, tags: tags);
    const loss = RoundOutcome(bet: 10, payout: 0);

    test('play', () {
      final m = TableMission.play('x', rounds: 2);
      final s = TableStats()..add(loss);
      expect(m.finished(s), isFalse);
      s.add(loss);
      expect(m.finished(s), isTrue);
      expect(m.stars(s), 3);
    });

    test('count ends early with more stars for fewer rounds', () {
      final m = TableMission.count('x', 't', need: 2, rounds: 10);
      final s = TableStats()
        ..add(win({'t'}))
        ..add(loss)
        ..add(win({'t'}));
      expect(m.finished(s), isTrue);
      expect(m.stars(s), 3);
    });

    test('streak resets on a loss, a returned bet is not a win', () {
      final m = TableMission.streak('x', need: 2, rounds: 4);
      final s = TableStats()
        ..add(win())
        ..add(const RoundOutcome(bet: 10, payout: 10))
        ..add(win())
        ..add(loss);
      expect(m.finished(s), isTrue);
      expect(m.stars(s), 0);
    });

    test('net plays all rounds', () {
      final m = TableMission.net('x', need: 0, rounds: 3);
      final s = TableStats()..add(win());
      expect(m.met(s), isTrue);
      expect(m.finished(s), isFalse);
      s
        ..add(loss)
        ..add(loss);
      expect(m.stars(s), 1);
    });
  });
}
