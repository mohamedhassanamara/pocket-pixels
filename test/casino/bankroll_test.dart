import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/casino/bankroll_service.dart';
import 'package:pocket_pixels/casino/table_session.dart';

void main() {
  final noon = DateTime(2026, 3, 1, 12);

  test('settling moves chips, net and rounds together', () {
    final b = BankrollState();
    expect(BankrollRules.settle(b, bet: 50, payout: 120, now: noon), isTrue);
    expect((b.chips, b.net, b.rounds), (1070, 70, 1));
    expect(BankrollRules.settle(b, bet: 2000, payout: 0, now: noon), isFalse);
    expect(BankrollRules.settle(b, bet: 5, payout: 0, now: noon), isFalse);
    expect((b.chips, b.net, b.rounds), (1070, 70, 1));
  });

  test('daily refill tops up to 1000 once per day and never lowers', () {
    final b = BankrollState(chips: 300);
    expect(BankrollRules.dailyRefill(b, noon), isTrue);
    expect(b.chips, 1000);
    b.chips = 200;
    expect(BankrollRules.dailyRefill(b, noon.add(const Duration(hours: 11))), isFalse);
    expect(BankrollRules.dailyRefill(b, noon.add(const Duration(hours: 13))), isTrue);
    final rich = BankrollState(chips: 1500);
    expect(BankrollRules.dailyRefill(rich, noon), isFalse);
    expect(rich.chips, 1500);
  });

  test('lucky refill gives 500 after three minutes at zero', () {
    final b = BankrollState(chips: 10);
    expect(BankrollRules.luckyWait(b, noon), isNull, reason: 'not broke');
    BankrollRules.settle(b, bet: 10, payout: 0, now: noon);
    expect(BankrollRules.luckyWait(b, noon), const Duration(minutes: 3));
    expect(BankrollRules.luckyRefill(b, noon.add(const Duration(seconds: 179))), isFalse);
    expect(b.chips, 0);
    expect(BankrollRules.luckyRefill(b, noon.add(const Duration(minutes: 3))), isTrue);
    expect(b.chips, 500);
    expect(BankrollRules.luckyRefill(b, noon.add(const Duration(minutes: 9))), isFalse);
  });

  test('a clock set back cannot lock the refill away', () {
    final b = BankrollState(chips: 10);
    BankrollRules.settle(b, bet: 10, payout: 0, now: noon);
    final yesterday = noon.subtract(const Duration(days: 1));
    expect(BankrollRules.luckyWait(b, yesterday), const Duration(minutes: 3));
  });

  test('refills do not count as winnings', () {
    final b = BankrollState(chips: 10);
    BankrollRules.settle(b, bet: 10, payout: 0, now: noon);
    BankrollRules.dailyRefill(b, noon);
    expect(b.net, -10);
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
