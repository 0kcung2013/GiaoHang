import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// One player per offer host. Preloads and keeps the looping source prepared so
/// incoming offers ring via `resume()` without re-reading assets or resetting
/// the native player, while serial commands prevent late loads from ringing
/// after expiry or sign-out.
class DriverOfferSound {
  DriverOfferSound({AudioPlayer Function()? playerFactory})
    : _playerFactory = playerFactory ?? AudioPlayer.new;

  static const assetPrefix = 'packages/giaohang_mobile/assets/audio/';
  static const assetName = 'driver_invitation.wav';
  static final _source = AssetSource(assetName);

  final AudioPlayer Function() _playerFactory;
  AudioPlayer? _player;
  AudioCache? _audioCache;
  Future<void> _pending = Future<void>.value();
  bool _prepared = false;
  bool _requested = false;
  bool _playing = false;
  bool _disposed = false;

  Future<void> warmUp() {
    if (_disposed || _prepared) return _pending;
    return _enqueue(() async {
      if (_disposed || _prepared) return;
      try {
        await _ensurePrepared();
      } catch (error) {
        _prepared = false;
        debugPrint('[DriverOfferSound] Preload unavailable: $error');
      }
    });
  }

  Future<void> start() {
    if (_disposed || _requested) return _pending;
    _requested = true;
    return _enqueue(() async {
      if (!_requested || _disposed || _playing) return;
      final player = await _ensurePrepared();
      if (!_requested || _disposed) return;
      try {
        await player.resume();
      } catch (_) {
        _prepared = false;
        if (!_requested || _disposed) return;
        await _ensurePrepared();
        if (!_requested || _disposed) return;
        await player.resume();
      }
      _playing = true;
    });
  }

  Future<void> stop() {
    final wasActive = _requested || _playing;
    _requested = false;
    if (!wasActive) return _pending;
    return _enqueue(() async {
      if (_requested || _disposed) return;
      _playing = false;
      await _player?.stop();
    });
  }

  Future<void> dispose() {
    if (_disposed) return _pending;
    _disposed = true;
    _requested = false;
    _playing = false;
    _prepared = false;
    return _enqueue(() async {
      await _player?.dispose();
      _player = null;
    });
  }

  Future<AudioPlayer> _ensurePrepared() async {
    final player = _player ??= _playerFactory();
    if (_prepared) return player;
    player.audioCache = _audioCache ??= AudioCache(prefix: assetPrefix);
    await player.setReleaseMode(ReleaseMode.loop);
    if (_disposed) return player;
    await player.setSource(_source);
    _prepared = !_disposed;
    return player;
  }

  Future<void> _enqueue(Future<void> Function() action) {
    return _pending = _pending.then((_) => action()).catchError((Object error) {
      // Audio failures must never block accepting/transferring an offer.
      _requested = false;
      _playing = false;
      debugPrint('[DriverOfferSound] Playback unavailable: $error');
    });
  }
}
