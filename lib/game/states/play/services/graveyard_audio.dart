import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../../../gen/assets.gen.dart';
import '../model/player_state.dart';

class GraveyardAudio {
  final _cache = AudioCache(prefix: '');
  AudioPlayer? _fall;
  AudioPlayer? _impact;
  Future<void> _pending = Future<void>.value();
  Future<void>? _loading;
  bool _ready = false;
  bool _disposed = false;

  Future<void> preload() => _loading ??= _enqueue(() async {
    final fall = _fall = AudioPlayer()..audioCache = _cache;
    final impact = _impact = AudioPlayer()..audioCache = _cache;
    await Future.wait([
      _prepare(fall, Assets.audio.zombieFalling),
      _prepare(impact, Assets.audio.bodyHitsground),
    ]);
    _ready = true;
  });

  Future<void> _prepare(AudioPlayer player, String path) async {
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(AssetSource(path));
  }

  void onCue(PlayerMotionCue cue) {
    if (!_ready || _disposed) return;
    _enqueue(() async {
      final fall = _fall!;
      switch (cue) {
        case PlayerMotionCue.fallStarted:
          await fall.resume();
        case PlayerMotionCue.landed:
          await fall.stop();
        case PlayerMotionCue.hardLanding:
          await fall.stop();
          await _impact!.stop();
          await _impact!.resume();
      }
    });
  }

  void stopFall() => onCue(PlayerMotionCue.landed);

  Future<void> _enqueue(Future<void> Function() operation) {
    return _pending = _pending.then((_) => operation()).catchError((
      Object error,
    ) {
      debugPrint('Graveyard audio: $error');
    });
  }

  void dispose() {
    _disposed = true;
    _enqueue(() async {
      await _fall?.dispose();
      await _impact?.dispose();
      await _cache.clearAll();
    });
  }
}
