import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';

/// Plays generated chiptune effects. Swappable for tests.
abstract class AudioService {
  bool sfxEnabled = true;
  bool musicEnabled = true;

  void play(Sfx sfx);
  void startAmbient();
  void stopAmbient();

  /// Silences the pad while the app is in the background.
  void suspend() {}
  void resume() {}
  Future<void> dispose();
}

class SilentAudioService extends AudioService {
  final List<Sfx> played = [];
  @override
  void play(Sfx sfx) => played.add(sfx);
  @override
  void startAmbient() {}
  @override
  void stopAmbient() {}
  @override
  Future<void> dispose() async {}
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
  }

  @override
  void resume() {
    if (_ambientWanted) startAmbient();
  }

  @override
  Future<void> dispose() async {
    for (final l in _players.values) {
      for (final p in l) {
        await (await p).dispose();
      }
    }
    await _ambient?.dispose();
  }
}

/// Overridden in `main.dart` with an initialised [ChiptuneAudioService].
final audioServiceProvider = Provider<AudioService>((ref) => SilentAudioService());
