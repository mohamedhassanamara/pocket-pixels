import 'dart:math' as math;

import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/synth.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';

enum Mood { bright, calm, sneaky, brave, dark, icy }

/// Writes a chiptune loop from a few settings: eight bars of melody, bass and
/// drums in the form A A' B A'. The same settings always give the same tune.
Track tune(String id, {required int seed, required Mood mood, int bpm = 120, int root = 57}) =>
    Track(id, () => Composer(seed: seed, mood: mood, bpm: bpm, root: root).write());

class Composer {
  Composer({required this.seed, required this.mood, required this.bpm, required this.root});

  final int seed;
  final Mood mood;
  final int bpm;

  /// MIDI note of the key.
  final int root;

  static const Map<Mood, List<int>> _scales = {
    Mood.bright: [0, 2, 4, 5, 7, 9, 11],
    Mood.calm: [0, 2, 4, 7, 9, 12, 14],
    Mood.sneaky: [0, 2, 3, 5, 7, 8, 11],
    Mood.brave: [0, 2, 3, 5, 7, 9, 10],
    Mood.dark: [0, 1, 3, 5, 7, 8, 10],
    Mood.icy: [0, 2, 4, 6, 7, 9, 11],
  };

  /// Scale steps of the chords, two bars per chord pair.
  static const Map<Mood, List<int>> _chords = {
    Mood.bright: [0, 3, 4, 0],
    Mood.calm: [0, 2, 3, 0],
    Mood.sneaky: [0, 5, 3, 4],
    Mood.brave: [0, 5, 6, 0],
    Mood.dark: [0, 1, 5, 0],
    Mood.icy: [0, 4, 1, 3],
  };

  /// Eighth-note rhythms of one bar: 1 starts a note, 0 holds it, 2 rests.
  static const _rhythms = [
    [1, 0, 1, 1, 1, 0, 1, 0],
    [1, 1, 1, 0, 1, 1, 1, 0],
    [1, 0, 0, 1, 1, 0, 1, 1],
    [1, 2, 1, 1, 2, 1, 1, 0],
    [1, 0, 1, 0, 1, 1, 1, 1],
    [1, 1, 2, 1, 1, 0, 0, 2],
  ];

  int _pitch(int step) {
    final s = _scales[mood]!;
    final octave = (step / s.length).floor();
    return root + octave * 12 + s[step - octave * s.length];
  }

  List<Note> write() {
    final rng = SeededRng(seed);
    final eighth = 30000 / bpm;
    final notes = <Note>[];
    final slow = mood == Mood.calm || mood == Mood.sneaky;
    final chords = _chords[mood]!;
    final duty = rng.pick(const [0.5, 0.25, 0.125]);

    // Two one-bar ideas each for A and B, as scale steps above the chord.
    List<(int, int, int)> idea() {
      final r = rng.pick(_rhythms);
      var step = rng.pick(const [0, 2, 4]);
      final out = <(int, int, int)>[];
      for (var i = 0; i < 8; i++) {
        if (r[i] != 1) continue;
        var len = 1;
        while (i + len < 8 && r[i + len] == 0) {
          len++;
        }
        out.add((i, len, step));
        step = math.max(-2, math.min(8, step + rng.pick(const [-2, -1, -1, 1, 1, 2, 3])));
      }
      return out;
    }

    final a1 = idea();
    final a2 = idea();
    final b1 = idea();
    final b2 = idea();
    final bars = [a1, a2, a1, a2, b1, b2, a1, a2];
    for (final (bar, phrase) in bars.indexed) {
      final chord = bar == 7 ? 0 : chords[bar ~/ 2 % 4];
      final start = bar * 8;
      final lift = bar == 4 || bar == 5 ? 7 : 0;
      for (final (i, len, step) in phrase) {
        // The last bar comes home.
        final last = bar == 7 && i == phrase.last.$1;
        notes.add(
          Note(
            freq: midi(_pitch((last ? 0 : step) + chord + 7 + lift ~/ 2)),
            ms: (len * eighth * 0.92).round(),
            at: ((start + i) * eighth).round(),
            volume: 0.11,
            attackMs: slow ? 18 : 5,
            duty: duty,
            vibrato: len > 2 ? 3 : 0,
          ),
        );
      }
      for (var i = 0; i < 8; i++) {
        final at = ((start + i) * eighth).round();
        // Bass: root and fifth, steady or bouncing.
        if (!slow || i.isEven) {
          final tone = switch (i % 4) {
            0 => 0,
            2 => 4,
            _ => mood == Mood.brave || mood == Mood.dark ? 0 : 2,
          };
          notes.add(
            Note(
              freq: midi(_pitch(chord + tone) - 12),
              ms: (eighth * (slow ? 1.7 : 0.8)).round(),
              at: at,
              wave: Wave.triangle,
              volume: 0.17,
            ),
          );
        }
        // Soft broken chords fill the middle.
        if (i.isOdd || mood == Mood.icy) {
          notes.add(
            Note(
              freq: midi(_pitch(chord + const [0, 2, 4, 2][i % 4])),
              ms: (eighth * 0.6).round(),
              at: at,
              volume: 0.035,
              duty: 0.25,
            ),
          );
        }
        // Drums: kick, hat and snare.
        if (i % 4 == 0) {
          notes.add(Note(freq: 130, toFreq: 45, ms: 90, at: at, wave: Wave.triangle, volume: 0.22));
        } else if (i % 4 == 2 && !slow) {
          notes.add(Note(freq: 5200, ms: 90, at: at, wave: Wave.noise, volume: 0.07));
        }
        if (mood != Mood.calm) {
          notes.add(Note(freq: 10000, ms: 24, at: at, wave: Wave.noise, volume: 0.028));
        }
      }
    }
    // Keeps the loop exactly eight bars long.
    final end = (64 * eighth).round();
    return [
      for (final n in notes)
        if (n.at + n.ms <= end) n,
      Note(freq: 40, ms: 10, at: end - 10, volume: 0),
    ];
  }
}

/// A short fanfare for a beaten boss.
List<Note> victoryJingle() => [
  for (final (i, n) in const [60, 64, 67, 72, 67, 72, 76].indexed)
    Note(freq: midi(n + 12), ms: i == 6 ? 620 : 130, at: i * 125, volume: 0.22, duty: 0.25),
  for (final (i, n) in const [48, 55, 60].indexed)
    Note(freq: midi(n), ms: 380, at: i * 290, wave: Wave.triangle, volume: 0.28),
];
