import 'package:giaohang_domain/giaohang_domain.dart';

enum DeliveryProofStage {
  pickup('pickup'),
  delivery('delivery'),
  returnHandoff('return');

  const DeliveryProofStage(this.value);

  final String value;
}

class DeliveryProofModel {
  const DeliveryProofModel({
    required this.id,
    required this.orderId,
    required this.driverId,
    required this.stage,
    required this.storagePath,
    required this.capturedAt,
    this.pickupPhotoNumber,
    this.deliveryPhotoNumber,
    this.capturedLat,
    this.capturedLng,
  });

  final String id;
  final String orderId;
  final String driverId;
  final DeliveryProofStage stage;
  final String storagePath;
  final DateTime capturedAt;
  final int? pickupPhotoNumber;
  final int? deliveryPhotoNumber;
  final double? capturedLat;
  final double? capturedLng;

  factory DeliveryProofModel.fromJson(Map<String, dynamic> json) {
    final rawStage = json['stage']?.toString();
    final deliveryPhoto = deliveryProofPhotoNumber(rawStage);
    return DeliveryProofModel(
      id: json['id']?.toString() ?? '',
      orderId: json['order_id']?.toString() ?? '',
      driverId: json['driver_id']?.toString() ?? '',
      stage: switch (rawStage) {
        _
            when returnProofPhotoNumber(rawStage) != null ||
                rawStage == returnSignatureStage =>
          DeliveryProofStage.returnHandoff,
        _ when deliveryPhoto != null => DeliveryProofStage.delivery,
        _ => DeliveryProofStage.pickup,
      },
      storagePath: json['storage_path']?.toString() ?? '',
      pickupPhotoNumber: pickupProofPhotoNumber(rawStage),
      deliveryPhotoNumber: deliveryPhoto,
      capturedAt:
          DateTime.tryParse(json['captured_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      capturedLat: (json['captured_lat'] as num?)?.toDouble(),
      capturedLng: (json['captured_lng'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    final photoNumber = switch (stage) {
      DeliveryProofStage.pickup => pickupPhotoNumber,
      DeliveryProofStage.delivery => deliveryPhotoNumber,
      DeliveryProofStage.returnHandoff => null,
    };
    return {
      'id': id,
      'order_id': orderId,
      'driver_id': driverId,
      'stage': (photoNumber ?? 1) > 1
          ? '${stage.value}_$photoNumber'
          : stage.value,
      'storage_path': storagePath,
      'captured_at': capturedAt.toIso8601String(),
      'captured_lat': capturedLat,
      'captured_lng': capturedLng,
    };
  }
}

class DeliveryProofImageModel {
  const DeliveryProofImageModel({required this.proof, required this.imageUrl});

  final DeliveryProofModel proof;
  final String imageUrl;
}
