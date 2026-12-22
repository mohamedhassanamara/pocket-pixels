import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_guard.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_map.dart';
import 'package:pocket_pixels/games/adventure/shadow_step/shadow_rooms.dart';

import '../../helpers/shadow_route.dart';

void main() {
  test('rooms are well formed and rounds close without walls', () {
    ShadowRooms.all.forEach((name, room) {
      for (final r in room.rows) {
        expect(r.length, kRoomWide, reason: '$name: $r');
        expect(r, matches(RegExp(r'^[#.bcs=DTSGHNKJEFxB]+$')), reason: name);
      }
      room.patrols.forEach((glyph, round) {
        final y = room.rows.indexWhere((r) => r.contains(glyph));
        final g = Guard(GuardKind.of(glyph), room.rows[y].indexOf(glyph), y, round);
        expect(g.closes, isTrue, reason: '$name $glyph');
        for (final (x, ty) in g.tiles) {
          expect(
            '#cDKJ='.contains(room.rows[ty][x]) && g.kind != GuardKind.lamp,
            isFalse,
            reason: '$name $glyph $x,$ty',
          );
        }
      });
    });
  });

  for (var w = 0; w < 7; w++) {
    test(w < 6 ? 'world ${w + 1}: an unseen way through every stage' : 'an unseen way through every master map', () {
      final wrongs = <String>[];
      for (var s = 0; s < (w < 6 ? 5 : 6); s++) {
        final wrong = checkRoute(w * 5 + s);
        if (wrong != null) wrongs.add('${w + 1}-${s + 1} $wrong');
      }
      expect(wrongs, isEmpty);
    });
  }
}
