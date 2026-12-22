import 'package:flutter/widgets.dart' show SizedBox, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/synth.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_game.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_logic.dart';
import 'package:pocket_pixels/games/tone_pairs/tone_pairs_view.dart';

import '../helpers/game_harness.dart';

ToneLevel levelOf(int i) => TonePairsGenerator.generate(LevelConfig.forLevel('tone_pairs', i));

/// Plays with perfect memory of every bell heard so far.
TonePairs perfect(ToneLevel level, SeededRng rng) {
  final g = TonePairs(level);
  final seen = <int, int>{};
  final order = [for (var i = 0; i < level.cards.length; i++) i];
  rng.shuffle(order);
  void hear(int i) => seen[i] = level.cards[i];
  while (!g.complete) {
    int? a;
    int? b;
    for (final e in seen.entries.where((e) => !g.matched[e.key])) {
      for (final f in seen.entries.where((f) => f.key != e.key && !g.matched[f.key])) {
        if (e.value == f.value) (a, b) = (e.key, f.key);
      }
    }
    if (a == null) {
      a = order.firstWhere((i) => !seen.containsKey(i));
      hear(a);
      b = seen.entries.where((e) => e.key != a && !g.matched[e.key] && e.value == level.cards[a!]).firstOrNull?.key;
      b ??= order.firstWhere((i) => !seen.containsKey(i) && i != a);
      hear(b);
    }
    g
      ..open(a)
      ..open(b!)
      ..update(2);
  }
  return g;
}

void main() {
  test('every note comes twice and pitches move closer', () {
    var gap = 99;
    for (var i = 0; i < 30; i++) {
      final l = levelOf(i);
      for (var p = 0; p < l.pairs; p++) {
        expect(l.cards.where((c) => c == p), hasLength(2));
        expect(l.pitches[p], inInclusiveRange(55, 90));
      }
      final sorted = [...l.pitches]..sort();
      for (var p = 1; p < sorted.length; p++) {
        expect(sorted[p] - sorted[p - 1], greaterThanOrEqualTo(l.gap));
      }
      expect(l.gap, lessThanOrEqualTo(gap));
      gap = l.gap;
    }
    expect((levelOf(0).pairs, levelOf(0).gap), (3, 5));
    expect((levelOf(29).pairs, levelOf(29).gap), (8, 1));
  });

  test('a perfect memory always earns three stars', () {
    for (var i = 0; i < 30; i++) {
      for (var s = 0; s < 20; s++) {
        expect(perfect(levelOf(i), SeededRng(s)).stars, 3, reason: 'level ${i + 1}');
      }
    }
  });

  test('neighbouring notes really sound different', () {
    const synth = Synth();
    final a = synth.wav(toneNotes(72));
    final b = synth.wav(toneNotes(73));
    expect(a, isNot(b));
    expect(midi(73) / midi(72), closeTo(1.0595, 0.001));
  });

  test('the same bell twice is not a pair and a tap skips the pause', () {
    final l = levelOf(0);
    final g = TonePairs(l);
    expect(g.open(0), ToneEvent.first);
    expect(g.open(0), ToneEvent.ignored);
    final other = [for (var i = 1; i < 6; i++) i].firstWhere((i) => l.cards[i] != l.cards[0]);
    expect(g.open(other), ToneEvent.mismatch);
    expect(g.open(0), ToneEvent.first);
    expect(g.turns, 1);
  });

  testWidgets('level 1 can be finished by tapping bells', (tester) async {
    final container = await pumpGame(tester, const TonePairsGame());
    await tester.pump(const Duration(milliseconds: 33));
    final l = tester.state<TonePairsViewState>(find.byType(TonePairsView)).game.level;
    for (var p = 0; p < l.pairs; p++) {
      for (final i in [l.cards.indexOf(p), l.cards.lastIndexOf(p)]) {
        await tester.tap(find.byKey(ValueKey('tone_$i')));
        await tester.pump(const Duration(milliseconds: 33));
      }
    }
    final audio = container.read(audioServiceProvider) as SilentAudioService;
    expect(audio.tones, hasLength(6));
    expect(audio.tones.toSet(), hasLength(3));
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(find.text('LEVEL CLEAR!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every bell is on screen at every size', (tester) async {
    for (final level in [0, 30, 60, 90, 119, 125, 159, 199]) {
      await tester.pumpWidget(const SizedBox());
      await pumpGame(tester, const TonePairsGame(), level: level);
      await skipNote(tester);
      await tester.pump(const Duration(milliseconds: 33));
      final box = tester.getRect(find.byType(TonePairsView));
      final n = TonePairsGenerator.generate(LevelConfig.world(const TonePairsGame(), level)).cards.length;
      for (var i = 0; i < n; i++) {
        final r = tester.getRect(find.byKey(ValueKey('tone_$i')));
        expect(box.contains(r.topLeft) && box.contains(r.bottomRight), isTrue, reason: 'level ${level + 1} bell $i');
      }
      expect(find.byKey(ValueKey('tone_$n')), findsNothing);
    }
  });

  testWidgets('hints follow shape mode and their button', (tester) async {
    await pumpGame(tester, const TonePairsGame(), level: 29, shapeMode: true);
    await tester.pump(const Duration(milliseconds: 33));
    final view = tester.state<TonePairsViewState>(find.byType(TonePairsView));
    expect(view.hints, isTrue);
    await tester.tap(find.byKey(const ValueKey('tone_hints')));
    await tester.pump(const Duration(milliseconds: 33));
    expect(view.hints, isFalse);
    expect(tester.takeException(), isNull);
  });
}
