import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// One player per offer host. Serial commands prevent a late asset load from
/// restarting the bell after an offer has expired or the driver has signed out.
class DriverOfferSound {
  DriverOfferSound({AudioPlayer Function()? playerFactory})
    : _playerFactory = playerFactory ?? AudioPlayer.new;

  static const assetPrefix = 'packages/giaohang_mobile/assets/audio/';
  static const assetName = 'driver_invitation.wav';
  final AudioPlayer Function() _playerFactory;
  AudioPlayer? _player;
  Future<void> _pending = Future<void>.value();
  bool _requested = false;
  bool _disposed = false;

  Future<void> start() {
    if (_disposed || _requested) return _pending;
    _requested = true;
    return _enqueue(() async {
      if (!_requested || _disposed) return;
      final player = _player ??= _playerFactory();
      player.audioCache = AudioCache(prefix: assetPrefix);
      await player.setReleaseMode(ReleaseMode.loop);
      if (!_requested || _disposed) return;
      await player.play(AssetSource(assetName));
    });
  }

  Future<void> stop() {
    _requested = false;
    return _enqueue(() async => _player?.stop());
  }

  Future<void> dispose() {
    if (_disposed) return _pending;
    _disposed = true;
    _requested = false;
    return _enqueue(() async {
      await _player?.dispose();
      _player = null;
    });
  }

  Future<void> _enqueue(Future<void> Function() action) {
    return _pending = _pending.then((_) => action()).catchError((Object error) {
      // Audio failures must never block accepting/transferring an offer.
      _requested = false;
      debugPrint('[DriverOfferSound] Playback unavailable: $error');
    });
  }
}
