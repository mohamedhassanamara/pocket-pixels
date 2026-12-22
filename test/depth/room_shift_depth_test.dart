import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_game.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_logic.dart';

import 'depth_check.dart';

void main() {
  checkDepth<RoomShiftLevel>(
    const RoomShiftGame(),
    build: RoomShiftGenerator.generate,
    print: (l) => [
      l.lookSeconds,
      for (final r in l.rounds) [r.before, r.after],
    ],
    valid: (c, l) {
      expect(RoomShiftLogic.longest(l), lessThanOrEqualTo(4.2 * 60));
      for (final r in l.rounds) {
        final touched = {for (final ch in r.changes) ...ch.places};
        for (var p = 0; p < kPlaces; p++) {
          expect(r.before[p] != r.after[p], touched.contains(p));
        }
        expect(r.changes.length, RoomShiftGenerator.changesFor(c.tier));
        final things = r.before.where((o) => o >= 0);
        expect(things.toSet(), hasLength(things.length));
      }
    },
    rising: {'changes': (l) => l.totalChanges, 'things': (l) => l.rounds.first.before.where((o) => o >= 0).length},
    falling: {'time to look': (l) => l.lookSeconds},
  );
}
