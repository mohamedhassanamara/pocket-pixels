import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/audio/synth.dart';

/// Plays generated chiptune effects. Swappable for tests.
abstract class AudioService {
  bool sfxEnabled = true;
  bool musicEnabled = true;

  void play(Sfx sfx);

  /// Plays [notes], rendered once and kept under [key].
  void playNotes(String key, List<Note> notes) {}

  /// Loops [track] until [stopTrack] or another track. Follows the music
  /// setting and app suspension like the ambient pad.
  void startTrack(Track track) {}
  void stopTrack() {}
  void startAmbient();
  void stopAmbient();

  /// Silences the pad while the app is in the background.
  void suspend() {}
  void resume() {}
  Future<void> dispose();
}

class SilentAudioService extends AudioService {
  final List<Sfx> played = [];
  final List<String> tones = [];
  String? track;
  @override
  void play(Sfx sfx) => played.add(sfx);
  @override
  void playNotes(String key, List<Note> notes) => tones.add(key);
  @override
  void startTrack(Track track) => this.track = track.id;
  @override
  void stopTrack() => track = null;
  @override
  void startAmbient() {}
  @override
  void stopAmbient() {}
  @override
  Future<void> dispose() async {}
}

/// A looping piece of music or background sound, rendered at runtime.
class Track {
  const Track(this.id, this.notes);

  final String id;
  final List<Note> Function() notes;
}

/// Audio is best-effort: failures never reach the player, only debug logs.
void _report(Object e) {
  if (kDebugMode) debugPrint('[audio] $e');
}

class ChiptuneAudioService extends AudioService {
  ChiptuneAudioService();

  static const _voices = 2;
  Map<Sfx, Uint8List>? _bank;
  final Map<Sfx, List<Future<AudioPlayer>>> _players = {};
  final Map<Sfx, int> _next = {};
  AudioPlayer? _ambient;
  final Map<String, Future<AudioPlayer>> _tones = {};
  AudioPlayer? _track;
  Track? _trackWanted;
  String? _trackLoaded;
  bool _ambientWanted = false;

  Future<void> init() async {
    _bank = buildSfxBank();
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } on Object catch (e) {
      _report(e);
    }
  }

  Future<AudioPlayer> _makePlayer(Sfx sfx, {bool loop = false}) async {
    final p = AudioPlayer();
    await p.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
    await p.setPlayerMode(loop ? PlayerMode.mediaPlayer : PlayerMode.lowLatency);
    await p.setSource(BytesSource(_bank![sfx]!, mimeType: 'audio/wav'));
    return p;
  }

  @override
  void play(Sfx sfx) {
    if (!sfxEnabled || _bank == null) return;
    unawaited(_play(sfx));
  }

  Future<void> _play(Sfx sfx) async {
    try {
      final list = _players[sfx] ??= [];
      final i = _next[sfx] ?? 0;
      _next[sfx] = (i + 1) % _voices;
      // Store the future so rapid calls never race on creation.
      if (list.length <= i) list.add(_makePlayer(sfx));
      final p = await list[i];
      await p.stop();
      await p.resume();
    } on Object catch (e) {
      _report(e);
    }
  }

  /// Rendering a loop takes a while, so it happens on another isolate.
  static Uint8List _render(List<Note> notes) => const Synth().wav(notes);

  @override
  void playNotes(String key, List<Note> notes) {
    if (!sfxEnabled) return;
    unawaited(() async {
      try {
        final p = await (_tones[key] ??= () async {
          final p = AudioPlayer();
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setPlayerMode(PlayerMode.lowLatency);
          await p.setSource(BytesSource(_render(notes), mimeType: 'audio/wav'));
          return p;
        }());
        await p.stop();
        await p.resume();
      } on Object catch (e) {
        _report(e);
      }
    }());
  }

  @override
  void startTrack(Track track) {
    _trackWanted = track;
    if (!musicEnabled) return;
    unawaited(() async {
      try {
        final p = _track ??= AudioPlayer();
        if (_trackLoaded != track.id) {
          await p.stop();
          final bytes = await compute(_render, track.notes());
          if (_trackWanted?.id != track.id) return;
          await p.setReleaseMode(ReleaseMode.loop);
          await p.setSource(BytesSource(bytes, mimeType: 'audio/wav'));
          _trackLoaded = track.id;
        }
        if (_trackWanted?.id == track.id) await p.resume();
      } on Object catch (e) {
        _report(e);
      }
    }());
  }

  @override
  void stopTrack() {
    _trackWanted = null;
    unawaited(_pauseTrack());
  }

  Future<void> _pauseTrack() async {
    try {
      await _track?.pause();
    } on Object catch (e) {
      _report(e);
    }
  }

  @override
  void startAmbient() {
    _ambientWanted = true;
    if (!musicEnabled || _bank == null) return;
    unawaited(() async {
      try {
        _ambient ??= await _makePlayer(Sfx.ambient, loop: true);
        if (_ambientWanted) await _ambient!.resume();
      } on Object catch (e) {
        _report(e);
      }
    }());
  }

  @override
  void stopAmbient() {
    _ambientWanted = false;
    unawaited(() async {
      try {
        await _ambient?.pause();
      } on Object catch (e) {
        _report(e);
      }
    }());
  }

  @override
  void suspend() {
    if (_ambientWanted) unawaited(_ambient?.pause());
    if (_trackWanted != null) unawaited(_pauseTrack());
  }

  @override
  void resume() {
    if (_ambientWanted) startAmbient();
    final track = _trackWanted;
    if (track != null) startTrack(track);
  }

  @override
  Future<void> dispose() async {
    for (final l in _players.values) {
      for (final p in l) {
        await (await p).dispose();
      }
    }
    for (final p in _tones.values) {
      await (await p).dispose();
    }
    await _track?.dispose();
    await _ambient?.dispose();
  }
}

/// Overridden in `main.dart` with an initialised [ChiptuneAudioService].
final audioServiceProvider = Provider<AudioService>((ref) => SilentAudioService());
