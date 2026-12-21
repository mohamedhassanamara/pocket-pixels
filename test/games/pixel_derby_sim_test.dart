import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_logic.dart';

const _horses = [0, 1, 2, 3, 4, 5];

void main() {
  test('simulated races match the shown chances and RTP', () {
    const fields = 5;
    const rounds = 200000;
    for (var i = 0; i < fields; i++) {
      final rng = SeededRng(500 + i);
      final f = DerbyField.generate(rng);
      final hits = [for (final _ in DerbyBet.values) List.filled(6, 0)];
      for (var r = 0; r < rounds; r++) {
        final order = f.drawOrder(rng);
        for (final b in DerbyBet.values) {
          for (var p = 0; p < b.places; p++) {
            hits[b.index][order[p]]++;
          }
        }
      }
      for (final b in DerbyBet.values) {
        for (final h in _horses) {
          final p = f.chance(b, h);
          expect(hits[b.index][h] / rounds, closeTo(p, 4.5 * math.sqrt(p * (1 - p) / rounds)));
        }
      }
    }
  });
}
