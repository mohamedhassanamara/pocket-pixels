import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_chunks.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_map.dart';
import 'package:pocket_pixels/games/adventure/pixel_quest/quest_stages.dart';

import 'pixel_quest_bot.dart';

/// The chunk where the way ends.
String _where(List<String> chunks, Set<(int, int)> reach) {
  final far = reach.fold(0, (a, t) => t.$1 > a ? t.$1 : a);
  var x = 0;
  for (final c in chunks) {
    x += QuestChunks.all[c]!.last.length;
    if (x > far) return 'in $c at column $far of $x';
  }
  return 'nowhere';
}

void main() {
  test('chunks are well formed', () {
    final glyphs = RegExp(r'^[#XiB?Px=cbd^~quSo*CGHV/\-1234.]*$');
    QuestChunks.all.forEach((name, rows) {
      expect(rows.length, lessThan(QuestMap.height), reason: name);
      expect(rows.last, startsWith('##'), reason: name);
      expect(rows.last, endsWith('##'), reason: name);
      final w = rows.last.length;
      for (final r in rows) {
        expect(glyphs.hasMatch(r), isTrue, reason: '$name: $r');
        expect(r.length, lessThanOrEqualTo(w), reason: '$name is wider than its ground');
      }
    });
  });

  test('every normal stage has three star coins, a boss stage has one', () {
    for (final (i, chunks) in QuestStages.all.indexed) {
      final n = QuestMap.join(chunks).find('*').length;
      expect(n, i % 5 == 4 ? 1 : 3, reason: 'stage ${i ~/ 5 + 1}-${i % 5 + 1}');
      if (i % 5 < 4) expect(chunks.where((c) => c == 'point').length, 2, reason: 'stage $i');
      expect(chunks.toSet().length, greaterThanOrEqualTo(chunks.length - 4), reason: 'stage $i repeats too much');
    }
  });

  final problems = <String>[];
  final used = {...QuestStages.all.expand((c) => c), ...QuestStages.blankPage.expand((c) => c)};
  test('each chunk can be crossed and its coins reached', () {
    for (final name in QuestChunks.all.keys) {
      expect(used.contains(name) || const ['start', 'bell'].contains(name), isTrue, reason: '$name is never used');
      final map = QuestMap.join(['start', name, 'start']);
      final reach = explore(map);
      if (!reach.any((t) => t.$1 >= map.width - 3)) problems.add('$name: the far side');
      for (final s in map.find('*')) {
        if (!reach.contains(s)) problems.add('$name: star coin $s');
      }
      for (final s in map.find('o')) {
        if (!reach.contains(s)) problems.add('$name: coin $s');
      }
    }
    expect(problems, isEmpty);
  });

  for (var w = 0; w < 7; w++) {
    test('world ${w + 1}: from start to bell with every star coin', () {
      for (final (i, chunks) in (w < 6 ? QuestStages.all.skip(w * 5).take(5) : QuestStages.blankPage).indexed) {
        final map = QuestMap.join(['start', ...chunks, 'bell']);
        final reach = explore(map);
        final bell = map.find('G').single;
        expect(
          reach.any((t) => t.$1 > bell.$1),
          isTrue,
          reason: 'stage ${i + 1}: stuck ${_where(["start", ...chunks, "bell"], reach)}',
        );
        for (final s in [...map.find('*'), ...map.find('C')]) {
          expect(reach.contains(s), isTrue, reason: 'stage ${i + 1}: $s');
        }
        expect(map.width, greaterThan(i == 4 ? 100 : 270), reason: 'stage ${i + 1} is short');
      }
    });
  }
}
