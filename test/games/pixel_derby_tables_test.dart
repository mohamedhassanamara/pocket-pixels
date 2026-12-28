import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_game.dart';
import 'package:pocket_pixels/games/pixel_derby/pixel_derby_logic.dart';

const _horses = [0, 1, 2, 3, 4, 5];

/// The likeliest horse for [type] among those passing [where].
int best(DerbyField f, DerbyBet type, {bool Function(int h)? where}) =>
    _horses.where(where ?? (_) => true).reduce((a, b) => f.chance(type, b) > f.chance(type, a) ? b : a);

double passRate(TableMission mission, (DerbyBet, int) Function(TableStats s, DerbyField f) pick) {
  const attempts = 8000;
  final rng = SeededRng(77);
  var met = 0;
  for (var i = 0; i < attempts; i++) {
    final s = TableStats();
    while (!mission.finished(s)) {
      final f = DerbyField.generate(rng);
      final (type, horse) = pick(s, f);
      s.add(f.outcome(type, horse, 10, f.drawOrder(rng)));
    }
    if (mission.met(s)) met++;
  }
  return met / attempts;
}

void main() {
  test('fifteen tables, each reachable but not certain', () {
    final tables = const PixelDerbyGame().tables;
    expect(tables, hasLength(15));
    (DerbyBet, int) fav(DerbyBet b, DerbyField f) => (b, best(f, b));
    final picks = <(DerbyBet, int) Function(TableStats, DerbyField)>[
      (s, f) => fav(DerbyBet.win, f),
      (s, f) => fav(DerbyBet.win, f),
      (s, f) => fav(DerbyBet.place, f),
      (s, f) => fav(DerbyBet.show, f),
      (s, f) => fav(DerbyBet.values.firstWhere((b) => s.tag('won_${b.name}') == 0), f),
      (s, f) => (DerbyBet.win, best(f, DerbyBet.win, where: f.isOutsider)),
      (s, f) => fav(DerbyBet.win, f),
      (s, f) => fav(DerbyBet.win, f),
      (s, f) => fav(DerbyBet.show, f),
      (s, f) => fav(DerbyBet.place, f),
      (s, f) => fav(DerbyBet.show, f),
      (s, f) => fav(DerbyBet.win, f),
      (s, f) => fav(DerbyBet.values.firstWhere((b) => s.tag('won_${b.name}') == 0), f),
      (s, f) => fav(DerbyBet.show, f),
      (s, f) => (DerbyBet.win, best(f, DerbyBet.win, where: f.isOutsider)),
    ];
    for (var i = 0; i < 15; i++) {
      final rate = passRate(tables[i], picks[i]);
      // ignore: avoid_print, records the observed value in the test log
      print('pixel_derby table ${i + 1}: $rate');
      expect(rate, i == 0 || i == 6 ? 1.0 : inInclusiveRange(0.2, 0.95), reason: 'table ${i + 1}');
    }
  });
}
