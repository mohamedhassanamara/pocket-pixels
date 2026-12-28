import 'dart:math' as math;
import 'dart:typed_data';

enum Wave { square, triangle, noise, sine }

/// One synthesised voice: a wave with a pitch slide and a simple envelope.
class Note {
  const Note({
    required this.freq,
    required this.ms,
    this.wave = Wave.square,
    this.toFreq,
    this.at = 0,
    this.volume = 0.5,
    this.attackMs = 4,
    this.releaseMs,
    this.duty = 0.5,
    this.vibrato = 0,
  });

  /// The same note, longer by [by] and at [level] of its volume.
  Note stretched(double by, double level) => Note(
    freq: freq,
    toFreq: toFreq,
    ms: (ms * by).round(),
    at: (at * by).round(),
    wave: wave,
    volume: volume * level,
    attackMs: attackMs,
    releaseMs: releaseMs == null ? null : (releaseMs! * by).round(),
    duty: duty,
    vibrato: vibrato,
  );

  final double freq;
  final double? toFreq;
  final int ms;
  final int at; // start offset in ms
  final Wave wave;
  final double volume;
  final int attackMs;
  final int? releaseMs; // defaults to the remainder (linear decay)
  final double duty;
  final double vibrato; // Hz of vibrato depth (6 Hz rate)
}

/// Generates 16-bit mono PCM WAV bytes in memory.
class Synth {
  const Synth({this.sampleRate = 22050});

  final int sampleRate;

  Float64List render(List<Note> notes) {
    var totalMs = 0;
    for (final n in notes) {
      totalMs = math.max(totalMs, n.at + n.ms);
    }
    final total = (totalMs * sampleRate / 1000).ceil() + 1;
    final buf = Float64List(total);
    var noise = 0x1234;
    for (final n in notes) {
      final start = (n.at * sampleRate / 1000).floor();
      final len = (n.ms * sampleRate / 1000).floor();
      final attack = math.max(1, (n.attackMs * sampleRate / 1000).floor());
      final release = n.releaseMs == null
          ? len - attack
          : math.min(len - attack, (n.releaseMs! * sampleRate / 1000).floor());
      final sustainEnd = len - release;
      var phase = 0.0;
      var held = 0.0;
      var noiseCounter = 0.0;
      for (var i = 0; i < len && start + i < total; i++) {
        final t = i / math.max(1, len - 1);
        final to = n.toFreq ?? n.freq;
        var f = n.freq + (to - n.freq) * t;
        if (n.vibrato > 0) {
          f += n.vibrato * math.sin(2 * math.pi * 6 * i / sampleRate);
        }
        phase += f / sampleRate;
        phase -= phase.floorToDouble();
        double s;
        switch (n.wave) {
          case Wave.square:
            s = phase < n.duty ? 1 : -1;
          case Wave.triangle:
            s = 4 * (phase < 0.5 ? phase : 1 - phase) - 1;
          case Wave.sine:
            s = math.sin(2 * math.pi * phase);
          case Wave.noise:
            noiseCounter += f / sampleRate;
            if (noiseCounter >= 1) {
              noiseCounter -= noiseCounter.floorToDouble();
              // 15-bit LFSR, like old sound chips.
              final bit = (noise ^ (noise >> 1)) & 1;
              noise = (noise >> 1) | (bit << 14);
              held = (noise & 1) == 1 ? 1.0 : -1.0;
            }
            s = held;
        }
        double env;
        if (i < attack) {
          env = i / attack;
        } else if (i < sustainEnd) {
          env = 1;
        } else {
          env = 1 - (i - sustainEnd) / math.max(1, release);
          env = env * env;
        }
        buf[start + i] += s * env * n.volume;
      }
    }
    return buf;
  }

  Uint8List wav(List<Note> notes) => encodeWav(render(notes));

  Uint8List encodeWav(Float64List samples) {
    final dataLen = samples.length * 2;
    final bytes = ByteData(44 + dataLen)
      ..setUint32(0, 0x52494646) // RIFF
      ..setUint32(4, 36 + dataLen, Endian.little)
      ..setUint32(8, 0x57415645) // WAVE
      ..setUint32(12, 0x666d7420) // fmt
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little) // PCM
      ..setUint16(22, 1, Endian.little) // mono
      ..setUint32(24, sampleRate, Endian.little)
      ..setUint32(28, sampleRate * 2, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little)
      ..setUint32(36, 0x64617461) // data
      ..setUint32(40, dataLen, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      final v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
      bytes.setInt16(44 + i * 2, v, Endian.little);
    }
    return bytes.buffer.asUint8List();
  }
}

/// Equal-tempered frequency for a MIDI note number.
double midi(int note) => 440.0 * math.pow(2, (note - 69) / 12);
