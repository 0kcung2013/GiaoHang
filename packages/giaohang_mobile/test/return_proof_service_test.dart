import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/services/delivery_proof_watermark_service.dart';
import 'package:giaohang_mobile/features/returns/data/return_proof_service.dart';
import 'package:giaohang_storage/giaohang_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'retry reuses all six uploads and completes through the atomic RPC',
    () async {
      final media = _Media();
      var calls = 0;
      final client = SupabaseClient(
        'https://test.supabase.co',
        'anon',
        httpClient: MockClient((request) async {
          expect(
            request.url.path,
            '/rest/v1/rpc/confirm_order_return_with_proofs',
          );
          final payload = jsonDecode(request.body) as Map;
          expect(payload['p_photos'], hasLength(5));
          expect(
            payload['p_signature_path'],
            contains('/return_signature/photos/'),
          );
          expect(payload['p_receiver_name'], 'Receiver');
          calls++;
          return http.Response(
            calls == 1
                ? '{"message":"offline","code":"500","details":"offline","hint":"retry"}'
                : '{"status":"returned","receiver_name":"Receiver"}',
            calls == 1 ? 500 : 200,
            headers: {'content-type': 'application/json'},
            reasonPhrase: calls == 1 ? 'Internal Server Error' : 'OK',
            request: request,
          );
        }),
      );
      addTearDown(client.dispose);
      final service = ReturnProofService(client: client, media: media);
      final photos = List.generate(
        5,
        (_) => DeliveryProofCapture(
          image: XFile.fromData(
            Uint8List.fromList([1]),
            name: 'proof.jpg',
            mimeType: 'image/jpeg',
          ),
          capturedAt: DateTime.utc(2026, 12, 5),
          location: const DeliveryProofLocation(
            latitude: 10.77,
            longitude: 106.7,
          ),
          address: 'Return destination',
        ),
      );
      final signature = XFile.fromData(
        Uint8List.fromList([2]),
        name: 'signature.png',
        mimeType: 'image/png',
      );
      final uploaded = <XFile, String>{};
      Future<void> submit() async {
        await service.complete(
          orderId: 'order-1',
          photos: photos,
          signature: signature,
          receiverName: 'Receiver',
          uploaded: uploaded,
        );
      }

      await expectLater(submit(), throwsA(isA<PostgrestException>()));
      await submit();
      expect(calls, 2);
      expect(media.calls, 6);
      expect(uploaded, hasLength(6));
      await expectLater(
        service.complete(
          orderId: 'order-1',
          photos: [...photos, photos.first],
          signature: signature,
          receiverName: 'Receiver',
          uploaded: uploaded,
        ),
        throwsArgumentError,
      );
      expect(media.calls, 6);
      expect(calls, 2);
    },
  );
}

class _Media implements R2MediaClient {
  int calls = 0;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #uploadBytes) {
      return super.noSuchMethod(invocation);
    }
    calls++;
    final args = invocation.namedArguments;
    final signature = args[#separateReturnSignature] == true;
    expect(args[#separateReturnPhoto], !signature);
    expect(args[#stage], signature ? 'return_signature' : 'return');
    return Future<String>.value(
      'r2://media/orders/order-1/delivery-proofs/${args[#stage]}/photos/$calls.png',
    );
  }
}
