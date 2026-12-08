import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_mobile/features/driver/screens/home/services/driver_offer_sound.dart';
import 'support/fake_offer_audio_player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the package bundles a three-second PCM bell', () async {
    final wav = await rootBundle.load(
      '${DriverOfferSound.assetPrefix}${DriverOfferSound.assetName}',
    );
    expect(String.fromCharCodes(wav.buffer.asUint8List(0, 4)), 'RIFF');
    expect(wav.lengthInBytes, 44 + 44100 * 2 * 3);
  });
  test(
    'warmUp preloads once and loops via resume across offers without redundant stops',
    () async {
      final player = FakeOfferAudioPlayer();
      final sound = DriverOfferSound(playerFactory: () => player);
      await sound.warmUp();
      expect(player.prepares, 1);
      expect(player.plays, 0);
      expect(player.playing, isFalse);
      expect(player.releaseMode, ReleaseMode.loop);
      expect((player.source as AssetSource).path, DriverOfferSound.assetName);

      // Stopping while idle must not enqueue redundant native stop calls.
      await sound.stop();
      expect(player.stops, 0);

      await sound.start();
      await sound.start();
      expect(player.prepares, 1);
      expect(player.plays, 1);
      expect(player.playing, isTrue);

      await sound.stop();
      expect(player.stops, 1);
      expect(player.playing, isFalse);

      await sound.start();
      expect(player.prepares, 1);
      expect(player.plays, 2);
      expect(player.playing, isTrue);

      await sound.dispose();
      await sound.start();
      expect(player.disposed, isTrue);
      expect(player.playing, isFalse);
      expect(player.plays, 2);
    },
  );

  for (final dispose in [false, true]) {
    test(
      'late audio preparation cannot ring after ${dispose ? 'dispose' : 'expiry'}',
      () async {
        final player = FakeOfferAudioPlayer()..preparing = Completer<void>();
        final sound = DriverOfferSound(playerFactory: () => player);
        final started = sound.start();
        await Future<void>.delayed(Duration.zero);
        final stopped = dispose ? sound.dispose() : sound.stop();
        player.preparing!.complete();
        await Future.wait([started, stopped]);
        expect(player.plays, 0);
        expect(player.playing, isFalse);
        await sound.dispose();
      },
    );
  }

  test('audio errors do not escape and a later offer can retry', () async {
    final player = FakeOfferAudioPlayer()..failPlayback = true;
    final sound = DriverOfferSound(playerFactory: () => player);
    await sound.start();
    await sound.stop();
    player.failPlayback = false;
    await sound.start();
    expect(player.playing, isTrue);
    await sound.dispose();
  });
}
