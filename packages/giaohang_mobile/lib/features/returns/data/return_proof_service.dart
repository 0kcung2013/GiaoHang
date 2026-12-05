import 'package:giaohang_storage/giaohang_storage.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/delivery_proof_watermark_service.dart';

/// Uploads are cached by capture for a retry; the RPC saves and completes atomically.
class ReturnProofService {
  ReturnProofService({SupabaseClient? client, R2MediaClient? media})
    : _client = client ?? Supabase.instance.client,
      _media = media ?? R2MediaClient.supabase(client: client);
  final SupabaseClient _client;
  final R2MediaClient _media;

  Future<OrderReturn> complete({
    required String orderId,
    required List<DeliveryProofCapture> photos,
    required XFile signature,
    required String receiverName,
    required Map<XFile, String> uploaded,
    String? note,
  }) async {
    if (photos.isEmpty || photos.length > 5 || receiverName.trim().length < 2) {
      throw ArgumentError('INVALID_RETURN_PROOFS');
    }
    final payload = <Map<String, dynamic>>[];
    for (final photo in photos) {
      final path = uploaded[photo.image] ??= await _upload(
        orderId,
        photo.image,
        false,
      );
      payload.add({
        'storage_path': path,
        'captured_at': photo.capturedAt.toUtc().toIso8601String(),
        'captured_lat': photo.location.latitude,
        'captured_lng': photo.location.longitude,
      });
    }
    final signaturePath = uploaded[signature] ??= await _upload(
      orderId,
      signature,
      true,
    );
    final row = await _client.rpc<Map<String, dynamic>>(
      'confirm_order_return_with_proofs',
      params: {
        'p_order_id': orderId,
        'p_receiver_name': receiverName.trim(),
        'p_photos': payload,
        'p_signature_path': signaturePath,
        'p_note': note?.trim(),
      },
    );
    return OrderReturn.fromJson(row);
  }

  Future<String> _upload(String orderId, XFile image, bool signature) async {
    final bytes = await image.readAsBytes();
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw ArgumentError('INVALID_RETURN_IMAGE_SIZE');
    }
    final png =
        image.mimeType == 'image/png' ||
        image.name.toLowerCase().endsWith('.png');
    return _media.uploadBytes(
      purpose: R2MediaPurpose.deliveryProof,
      contextId: orderId,
      stage: signature ? 'return_signature' : 'return',
      separateReturnPhoto: !signature,
      separateReturnSignature: signature,
      bytes: bytes,
      contentType: png ? 'image/png' : 'image/jpeg',
      extension: png ? 'png' : 'jpg',
    );
  }
}
