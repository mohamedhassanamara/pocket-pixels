import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/bankroll.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_logic.dart';

import '../helpers/parts.dart';

const _horses = [0, 1, 2, 3, 4, 5];

void derbyRtpCases(Part part) {
  final test = part.test;
  test('every bet in 10,000 random fields has 90-97% RTP at every stake', () {
    final rng = SeededRng(11);
    final low = [1.0, 1.0, 1.0];
    final high = [0.0, 0.0, 0.0];
    for (var i = 0; i < 10000; i++) {
      final f = DerbyField.generate(rng);
      expect(f.names.toSet(), hasLength(6));
      expect(_horses.any(f.isOutsider), isTrue);
      for (final b in DerbyBet.values) {
        expect(_horses.fold<double>(0, (a, h) => a + f.chance(b, h)), closeTo(b.places, 1e-9));
        for (final h in _horses) {
          expect(f.fifths(b, h), greaterThan(5), reason: 'a hit always makes a profit');
          for (final bet in BankrollRules.bets) {
            expect(bet * f.fifths(b, h) % 5, 0, reason: 'whole chips');
            final rtp = f.rtp(b, h, bet);
            if (rtp < 0.90 - 1e-9 || rtp > 0.97 + 1e-9) fail('${b.name} at $bet has RTP $rtp');
            low[b.index] = math.min(low[b.index], rtp);
            high[b.index] = math.max(high[b.index], rtp);
          }
        }
      }
    }
    // ignore: avoid_print, records the observed range in the test log
    print('pixel_derby exact RTP range win/place/show: $low .. $high');
  });

  for (final b in DerbyBet.values) {
    test('200,000 ${b.name} bets over changing fields agree with the exact RTP', () {
      const rounds = 200000;
      final rng = SeededRng(900 + b.index);
      var paid = 0;
      var exact = 0.0;
      var variance = 0.0;
      for (var i = 0; i < rounds; i++) {
        final f = DerbyField.generate(rng);
        final horse = i % 6;
        paid += f.outcome(b, horse, 10, f.drawOrder(rng)).payout;
        exact += f.rtp(b, horse, 10);
        final p = f.chance(b, horse);
        variance += p * (1 - p) * math.pow(f.fifths(b, horse) / 5, 2);
      }
      final got = paid / (rounds * 10);
      // ignore: avoid_print, records the observed value in the test log
      print('pixel_derby ${b.name}: exact ${exact / rounds}, simulated $got');
      expect(got, closeTo(exact / rounds, 4 * math.sqrt(variance) / rounds));
    });
  }
}
