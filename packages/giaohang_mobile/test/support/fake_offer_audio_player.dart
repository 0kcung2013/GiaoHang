import 'dart:async';
import 'package:audioplayers/audioplayers.dart';

class FakeOfferAudioPlayer implements AudioPlayer {
  int plays = 0;
  bool playing = false;
  bool disposed = false;
  @override
  ReleaseMode releaseMode = ReleaseMode.release;
  @override
  Source? source;
  Completer<void>? preparing;
  bool failPlayback = false;

  @override
  set audioCache(AudioCache value) {}

  @override
  Future<void> setReleaseMode(ReleaseMode mode) async {
    releaseMode = mode;
    await preparing?.future;
  }

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    if (failPlayback) throw StateError('Audio unavailable');
    this.source = source;
    plays++;
    playing = true;
  }

  @override
  Future<void> stop() async => playing = false;

  @override
  Future<void> dispose() async {
    playing = false;
    disposed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
