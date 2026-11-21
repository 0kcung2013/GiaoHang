import 'dart:convert';
import 'dart:typed_data';

import 'package:giaohang_mobile/core/models/delivery_proof_model.dart';
import 'package:giaohang_mobile/core/services/delivery_proof_service.dart';
import 'package:giaohang_mobile/core/services/delivery_proof_watermark_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_storage/giaohang_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'pickup uploads separate images and retries saving the same references',
    () async {
      final requests = <String>[];
      final sets = <List<dynamic>>[];
      final client = await _client(requests, savedSets: sets);
      addTearDown(client.dispose);
      final service = DeliveryProofService(
        client: client,
        r2Client: _mediaClient(client, requests, separatePickupPhoto: true),
      );
      final uploadedPaths = <DeliveryProofCapture, String>{};
      final photos = List.generate(
        5,
        (index) => DeliveryProofCapture(
          image: XFile.fromData(
            Uint8List.fromList([index + 1]),
            name: 'proof.png',
            mimeType: 'image/png',
          ),
          capturedAt: DateTime.utc(2026, 11, 19, 1, 0, index),
          location: const DeliveryProofLocation(
            latitude: 11.02,
            longitude: 106.62,
          ),
          address: 'Điểm lấy',
        ),
      );

      Future<void> save(List<DeliveryProofCapture> selected) =>
          service.submitPickupProofs(
            orderId: 'order-1',
            driverId: 'driver-1',
            photos: selected,
            uploadedPaths: uploadedPaths,
          );
      await expectLater(save([]), throwsArgumentError);
      await expectLater(save([...photos, photos.first]), throwsArgumentError);
      await expectLater(save(photos), throwsA(isA<PostgrestException>()));
      await save(photos.skip(1).toList());

      expect(requests, [
        'upload',
        'upload',
        'upload',
        'upload',
        'upload',
        'set',
        'set',
      ]);
      expect(sets.first, hasLength(5));
      expect(sets.last, sets.first.skip(1).toList());
      expect(
        sets.first.map((row) => row['storage_path']).toSet(),
        hasLength(5),
      );
      expect(sets.last.first['captured_at'], '2026-11-19T01:00:01.000Z');
    },
  );

  test('uploading a pickup photo does not confirm custody', () async {
    final requests = <String>[];
    final client = await _client(requests);
    addTearDown(client.dispose);

    final proof = await _submit(client, DeliveryProofStage.pickup, requests);

    expect(proof.stage, DeliveryProofStage.pickup);
    expect(requests, ['upload', 'proof']);
  });

  test(
    'legacy confirmation cannot create custody without a customer code',
    () async {
      final requests = <String>[];
      final client = await _client(requests, rejectConfirmation: true);
      addTearDown(client.dispose);

      await _submit(client, DeliveryProofStage.pickup, requests);
      await expectLater(
        DeliveryProofService(client: client).confirmPickup(orderId: 'order-1'),
        throwsA(isA<PostgrestException>()),
      );
      expect(requests, ['upload', 'proof', 'confirmation']);
    },
  );

  test(
    'delivery proof does not invoke the pickup confirmation command',
    () async {
      final requests = <String>[];
      final client = await _client(requests);
      addTearDown(client.dispose);

      await _submit(client, DeliveryProofStage.delivery, requests);

      expect(requests, ['upload', 'proof']);
    },
  );
}

Future<DeliveryProofModel> _submit(
  SupabaseClient client,
  DeliveryProofStage stage,
  List<String> requests,
) {
  return DeliveryProofService(
    client: client,
    r2Client: _mediaClient(client, requests, stage: stage),
  ).submitProof(
    orderId: 'order-1',
    driverId: 'driver-1',
    stage: stage,
    image: XFile.fromData(
      Uint8List.fromList([1, 2, 3]),
      name: 'proof.png',
      mimeType: 'image/png',
    ),
    capturedLat: 11.02,
    capturedLng: 106.62,
  );
}

R2MediaClient _mediaClient(
  SupabaseClient client,
  List<String> requests, {
  DeliveryProofStage stage = DeliveryProofStage.pickup,
  bool separatePickupPhoto = false,
}) => R2MediaClient(
  accessTokenProvider: () => client.auth.currentSession?.accessToken,
  gatewayBaseUrl: 'https://r2.example.test',
  httpClient: MockClient((request) async {
    if (request.url.path == '/v1/media/upload-ticket') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['separatePickupPhoto'], separatePickupPhoto ? true : null);
      final name = separatePickupPhoto
          ? 'photos/${requests.length}.png'
          : 'proof';
      return http.Response(
        jsonEncode({
          'uploadUrl': 'https://r2.example.test/v1/ticket/upload?signed=1',
          'objectUri':
              'r2://media/orders/order-1/delivery-proofs/${stage.value}/$name',
        }),
        200,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }
    if (request.method == 'PUT' && request.url.path == '/v1/ticket/upload') {
      requests.add('upload');
      return http.Response('', 201, request: request);
    }
    throw StateError('Unexpected R2 request: ${request.method} ${request.url}');
  }),
);

Future<SupabaseClient> _client(
  List<String> requests, {
  bool rejectConfirmation = false,
  List<List<dynamic>>? savedSets,
}) async {
  final client = SupabaseClient(
    'http://localhost:54321',
    'test-anon-key',
    httpClient: MockClient((request) async {
      dynamic response;
      var status = 200;
      final path = request.url.path;
      if (path.endsWith('/auth/v1/token')) {
        response = {
          'access_token': 'test-access-token',
          'refresh_token': 'test-refresh-token',
          'token_type': 'bearer',
          'expires_in': 3600,
          'user': {
            'id': 'driver-1',
            'aud': 'authenticated',
            'role': 'authenticated',
            'email': 'driver@example.com',
            'app_metadata': <String, dynamic>{},
            'user_metadata': <String, dynamic>{},
            'created_at': '2026-09-15T00:00:00Z',
          },
        };
      } else if (path.endsWith('/rest/v1/order_delivery_proofs')) {
        requests.add('proof');
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        response = {'id': 'proof-1', ...payload};
      } else if (path.endsWith('/rpc/save_pickup_proofs')) {
        requests.add('set');
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        expect(payload['p_order_id'], 'order-1');
        savedSets!.add(payload['p_photos'] as List<dynamic>);
        if (savedSets.length == 1) {
          status = 503;
          response = {'message': 'Service temporarily unavailable'};
        }
      } else if (path.endsWith('/rpc/confirm_driver_pickup')) {
        requests.add('confirmation');
        expect(jsonDecode(request.body), {'p_order_id': 'order-1'});
        status = rejectConfirmation ? 400 : 200;
        response = rejectConfirmation
            ? {'code': 'P0001', 'message': 'PICKUP_CODE_REQUIRED'}
            : '2026-09-15T00:00:00Z';
      } else {
        throw StateError('Unexpected request: ${request.method} $path');
      }
      return http.Response(
        jsonEncode(response),
        status,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }),
  );
  await client.auth.signInWithPassword(
    email: 'driver@example.com',
    password: 'test-password',
  );
  return client;
}
