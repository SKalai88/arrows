import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Short sound effects. Sound must never be able to stop the game, so every
/// failure here is swallowed.
class Sfx {
  Sfx._(this._players);

  /// Makes no sound; used by the tests.
  Sfx.silent() : _players = const [];

  static Future<Sfx> load() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) {
        // Leave the player's own music running, and respect the silent switch.
        await AudioPlayer.global.setAudioContext(AudioContext(
          android: AudioContextAndroid(audioFocus: AndroidAudioFocus.none),
          iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
        ));
      }
      final players = List.generate(4, (_) => AudioPlayer());
      for (final p in players) {
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setPlayerMode(PlayerMode.lowLatency);
      }
      return Sfx._(players);
    } catch (_) {
      return Sfx.silent();
    }
  }

  final List<AudioPlayer> _players;
  int _next = 0;
  bool on = true;

  void go(int streak) => _play('go${math.min(streak, 10)}');
  void bump() => _play('bump');
  void win() => _play('win');
  void lose() => _play('lose');

  void _play(String name) {
    if (!on || _players.isEmpty) return;
    final player = _players[_next++ % _players.length];
    unawaited(_start(player, name));
  }

  Future<void> _start(AudioPlayer player, String name) async {
    try {
      await player.stop();
      await player.play(AssetSource('sfx/$name.wav'));
    } catch (_) {}
  }
}
