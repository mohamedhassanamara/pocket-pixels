import 'dart:typed_data';

import 'package:pocket_pixels/core/audio/synth.dart';

enum Sfx {
  tap,
  select,
  success,
  fail,
  pop,
  levelUp,
  star,
  tick,
  whoosh,
  chime1,
  chime2,
  chime3,
  chime4,
  chime5,
  bump,
  ambient,
}

/// Note recipes for every named sound effect.
Map<Sfx, List<Note>> sfxRecipes() {
  List<Note> chime(int m) => [
    Note(freq: midi(m), ms: 900, wave: Wave.triangle, volume: 0.35, attackMs: 8),
    Note(freq: midi(m + 12), ms: 600, wave: Wave.sine, volume: 0.12, attackMs: 8),
  ];
  return {
    Sfx.tap: [const Note(freq: 880, ms: 40, volume: 0.25, duty: 0.25)],
    Sfx.select: [
      Note(freq: midi(76), ms: 50, volume: 0.25, duty: 0.25),
      Note(freq: midi(83), ms: 70, at: 45, volume: 0.25, duty: 0.25),
    ],
    Sfx.success: [
      Note(freq: midi(72), ms: 80, volume: 0.3),
      Note(freq: midi(76), ms: 80, at: 80, volume: 0.3),
      Note(freq: midi(79), ms: 80, at: 160, volume: 0.3),
      Note(freq: midi(84), ms: 220, at: 240, volume: 0.3),
    ],
    Sfx.fail: [
      Note(freq: midi(60), toFreq: midi(48), ms: 300, volume: 0.3, duty: 0.3),
      Note(freq: midi(55), toFreq: midi(43), ms: 300, at: 60, volume: 0.15, wave: Wave.triangle),
    ],
    Sfx.pop: [
      const Note(freq: 300, toFreq: 900, ms: 60, wave: Wave.triangle, volume: 0.45),
      const Note(freq: 2000, ms: 25, wave: Wave.noise, volume: 0.08),
    ],
    Sfx.levelUp: [
      for (var i = 0; i < 6; i++) Note(freq: midi(64 + i * 3), ms: 70, at: i * 60, volume: 0.25, duty: 0.25),
      Note(freq: midi(84), ms: 300, at: 360, volume: 0.25, vibrato: 6),
    ],
    Sfx.star: [
      Note(freq: midi(88), ms: 60, volume: 0.22, duty: 0.125),
      Note(freq: midi(95), ms: 160, at: 50, volume: 0.22, duty: 0.125),
    ],
    Sfx.tick: [const Note(freq: 1500, ms: 18, volume: 0.15, duty: 0.125)],
    Sfx.whoosh: [const Note(freq: 400, toFreq: 4000, ms: 220, wave: Wave.noise, volume: 0.18, attackMs: 60)],
    Sfx.chime1: chime(72),
    Sfx.chime2: chime(74),
    Sfx.chime3: chime(76),
    Sfx.chime4: chime(79),
    Sfx.chime5: chime(81),
    Sfx.bump: [const Note(freq: 160, toFreq: 90, ms: 70, wave: Wave.triangle, volume: 0.4)],
    Sfx.ambient: [
      // A slow, soft pad: overlapping triangle chords with gentle vibrato.
      for (final (i, m) in [48, 55, 60, 64, 52, 57, 60, 67].indexed)
        Note(
          freq: midi(m),
          ms: 4000,
          at: (i ~/ 4) * 4000,
          wave: Wave.triangle,
          volume: 0.07,
          attackMs: 1500,
          releaseMs: 1500,
          vibrato: 0.8,
        ),
    ],
  };
}

const List<Sfx> chimes = [Sfx.chime1, Sfx.chime2, Sfx.chime3, Sfx.chime4, Sfx.chime5];

Map<Sfx, Uint8List> buildSfxBank([Synth synth = const Synth()]) =>
    sfxRecipes().map((k, v) => MapEntry(k, synth.wav(v)));
