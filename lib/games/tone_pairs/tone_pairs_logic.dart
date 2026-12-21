import 'package:pocket_pixels/core/audio/synth.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class ToneLevel {
  const ToneLevel({required this.columns, required this.pitches, required this.cards, required this.gap});

  final int columns;

  /// MIDI notes from low to high, one per pair.
  final List<int> pitches;

  /// Index into [pitches] for every card.
  final List<int> cards;

  /// Smallest distance between two pitches, in semitones.
  final int gap;

  int get pairs => pitches.length;
}

abstract final class TonePairsGenerator {
  static const pairsPerStep = [3, 4, 5, 6, 7, 8];

  static ToneLevel generate(LevelConfig c) {
    final rng = SeededRng(c.seed);
    final pairs = pairsPerStep[(c.levelIndex ~/ 5).clamp(0, 5)];
    // Within each step of five levels the pitches move closer together.
    final gap = switch (c.levelIndex) {
      < 3 => 5,
      < 9 => 4,
      < 16 => 3,
      < 24 => 2,
      _ => 1,
    };
    final pitches = <int>[];
    final span = gap * (pairs - 1) + pairs ~/ 2;
    var note = 72 - span ~/ 2 + rng.range(-2, 2);
    var spare = pairs ~/ 2;
    for (var i = 0; i < pairs; i++) {
      pitches.add(note);
      note += gap;
      if (spare > 0 && rng.chance(0.4)) {
        spare--;
        note++;
      }
    }
    final cards = [
      for (var i = 0; i < pairs; i++) ...[i, i],
    ];
    rng.shuffle(cards);
    return ToneLevel(
      columns: switch (pairs) {
        3 || 4 => 2,
        5 || 6 => 3,
        _ => 4,
      },
      pitches: pitches,
      cards: cards,
      gap: gap,
    );
  }
}

/// A soft bell for one MIDI note, long enough to compare.
List<Note> toneNotes(int note) => [
  Note(freq: midi(note), ms: 620, wave: Wave.triangle, volume: 0.42, attackMs: 8),
  Note(freq: midi(note + 12), ms: 260, wave: Wave.sine, volume: 0.12),
];

enum ToneEvent { ignored, first, match, mismatch, complete }

class TonePairs {
  TonePairs(this.level) : matched = List.filled(level.cards.length, false);

  final ToneLevel level;
  final List<bool> matched;
  int? first;
  int? second;
  double _hide = 0;
  int turns = 0;

  int get found => matched.where((m) => m).length ~/ 2;
  bool get complete => found == level.pairs;

  /// Whether card [i] is ringing right now.
  bool isOpen(int i) => i == first || i == second;

  ToneEvent open(int i) {
    if (matched[i] || i == first && second == null || complete) return ToneEvent.ignored;
    // The next tap may cut the pause after a miss short.
    if (second != null) _close();
    if (first == null) {
      first = i;
      return ToneEvent.first;
    }
    second = i;
    turns++;
    _hide = 0.9;
    if (level.cards[first!] != level.cards[i]) return ToneEvent.mismatch;
    matched[first!] = matched[i] = true;
    return complete ? ToneEvent.complete : ToneEvent.match;
  }

  /// True when the open cards have just closed.
  bool update(double dt) {
    if (second == null) return false;
    _hide -= dt;
    if (_hide > 0) return false;
    _close();
    return true;
  }

  void _close() {
    first = null;
    second = null;
  }

  /// Ears are harder than eyes: 3 stars up to 2 turns per pair, 2 up to 3.
  int get stars => starsLowerBetter(turns, level.pairs * 2, level.pairs * 3);
  int get score => (level.pairs * 100 - (turns - level.pairs) * 15).clamp(level.pairs * 20, 9999);
}
