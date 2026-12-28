import 'package:pocket_pixels/core/audio/synth.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/games/game_contract.dart';

class ToneLevel {
  const ToneLevel({
    required this.columns,
    required this.pitches,
    required this.cards,
    required this.gap,
    this.singles = 0,
    this.hold = 0.9,
  });

  final int columns;

  /// MIDI notes, one per pair and one per odd bell.
  final List<int> pitches;

  /// Index into [pitches] for every card.
  final List<int> cards;

  /// Smallest distance between two pitches, in semitones.
  final int gap;

  /// The last notes of [pitches] that only ring once: odd bells.
  final int singles;

  /// Seconds two different bells stay open.
  final double hold;

  int get pairs => pitches.length - singles;

  /// How high card [i] rings among the notes of this level, 0..1.
  double height(int i) => (pitches.where((p) => p < pitches[cards[i]]).length + 1) / pitches.length;
}

abstract final class TonePairsGenerator {
  static const pairsPerStep = [3, 4, 5, 6, 7, 8];

  /// Odd bells turn up by themselves from this tier on, every second level.
  static const oddFrom = 18;

  static ToneLevel generate(LevelConfig c) {
    final rng = SeededRng(c.seed);
    final pairs = pairsPerStep[(c.tier ~/ 5).clamp(0, 5)];
    // Within each step of five levels the pitches move closer together.
    final gap = switch (c.tier) {
      < 3 => 5,
      < 9 => 4,
      < 16 => 3,
      < 24 => 2,
      _ => 1,
    };
    // Two bells without a partner; only where four columns fit them.
    final singles = c.has(LevelModifier.decoys) || c.tier >= oddFrom && c.levelIndex.isOdd ? 2 : 0;
    final notes = pairs + singles;
    final pitches = <int>[];
    final span = gap * (notes - 1) + pairs ~/ 2;
    // Deep bells, middle ones or small ones.
    var note = 72 + c.vary<int>(const [-5, 0, 5]) - span ~/ 2 + rng.range(-2, 2);
    var spare = pairs ~/ 2;
    for (var i = 0; i < notes; i++) {
      pitches.add(note);
      note += gap;
      if (spare > 0 && rng.chance(0.4)) {
        spare--;
        note++;
      }
    }
    // The odd ones may be any of the notes.
    if (singles > 0) rng.shuffle(pitches);
    final cards = [
      for (var i = 0; i < pairs; i++) ...[i, i],
      for (var i = pairs; i < notes; i++) i,
    ];
    rng.shuffle(cards);
    return ToneLevel(
      columns: switch (notes) {
        3 || 4 => c.vary(const [2, 3], salt: 1),
        5 || 6 => c.vary(const [3, 4], salt: 1),
        _ => 4,
      },
      pitches: pitches,
      cards: cards,
      gap: gap,
      singles: singles,
      hold: 0.9 * c.pace,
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
    _hide = level.hold;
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
  int get stars => starsFor(1);

  /// [tight] lowers both limits in later Worlds.
  int starsFor(double tight) => starsLowerBetter(turns, level.pairs * 2 * tight, level.pairs * 3 * tight);
  int get score => (level.pairs * 100 - (turns - level.pairs) * 15).clamp(level.pairs * 20, 9999);
}
