import 'package:image_picker/image_picker.dart';
import 'package:giaohang_domain/giaohang_domain.dart'
    show BusinessSettings, CargoDetails;

import '../../../../../core/utils/delivery_eta_calculator.dart';
import '../../../../../core/utils/delivery_pricing_policy.dart';
import '../../../../../core/models/order_finance.dart';

class OrderFormData {
  final String? businessOwnerId;
  final String pickupAddress;
  final String pickupFormattedAddress;
  final String pickupAddressDetail;
  final String pickupDeliveryNote;
  final double pickupLat;
  final double pickupLng;
  final String deliveryAddress;
  final String deliveryFormattedAddress;
  final String deliveryAddressDetail;
  final String deliveryDeliveryNote;
  final double deliveryLat;
  final double deliveryLng;
  final String senderName;
  final String senderPhone;
  final String recipientName;
  final String recipientPhone;
  final String note;
  final String itemName;
  final String itemCategory;
  final String itemDescription;
  final double? itemWeightKg;
  final CargoDetails? cargoDetails;
  final XFile? cargoImage;
  final String? existingItemImageUrl;
  final String? sourceTrackingCode;
  final double? previousDeliveryFee;
  final String paymentMethod;
  final DeliveryFeePayer deliveryFeePayer;
  final int goodsValue;
  final int codCollectionAmount;
  final double deliveryFee;
  final double totalPrice;
  final double distanceMeters;
  final double? durationSeconds;
  final String distanceSource;
  final DeliveryFeeBreakdown feeBreakdown;
  final DeliveryEtaEstimate deliveryEta;
  final String? trafficDemoKey;
  final int? settingsRevision;
  final int customerPlatformFeeRateBps;
  final int driverPlatformFeeRateBps;
  int get customerPlatformFeeAmount => BusinessSettings.calculatePlatformFee(
    deliveryFee.round(),
    customerPlatformFeeRateBps,
  );
  int get driverPlatformFeeAmount => BusinessSettings.calculatePlatformFee(
    deliveryFee.round(),
    driverPlatformFeeRateBps,
  );

  const OrderFormData({
    required this.pickupAddress,
    this.businessOwnerId,
    this.pickupFormattedAddress = '',
    this.pickupAddressDetail = '',
    this.pickupDeliveryNote = '',
    required this.pickupLat,
    required this.pickupLng,
    required this.deliveryAddress,
    this.deliveryFormattedAddress = '',
    this.deliveryAddressDetail = '',
    this.deliveryDeliveryNote = '',
    required this.deliveryLat,
    required this.deliveryLng,
    required this.senderName,
    required this.senderPhone,
    required this.recipientName,
    required this.recipientPhone,
    required this.note,
    required this.itemName,
    required this.itemCategory,
    required this.itemDescription,
    this.itemWeightKg,
    this.cargoDetails,
    required this.cargoImage,
    this.existingItemImageUrl,
    this.sourceTrackingCode,
    this.previousDeliveryFee,
    required this.paymentMethod,
    required this.deliveryFeePayer,
    required this.goodsValue,
    required this.codCollectionAmount,
    required this.deliveryFee,
    required this.totalPrice,
    required this.distanceMeters,
    this.durationSeconds,
    this.distanceSource = 'haversine',
    required this.feeBreakdown,
    required this.deliveryEta,
    this.trafficDemoKey,
    this.settingsRevision,
    this.customerPlatformFeeRateBps = 0,
    this.driverPlatformFeeRateBps = 0,
  });

  double get distanceKm => distanceMeters / 1000;

  bool get hasCargoPhoto =>
      cargoImage != null ||
      (existingItemImageUrl != null && existingItemImageUrl!.trim().isNotEmpty);

  bool get isRecreate =>
      sourceTrackingCode != null && sourceTrackingCode!.trim().isNotEmpty;

  OrderFinance get finance => OrderFinance.calculate(
    deliveryFeePayer: deliveryFeePayer,
    goodsValue: goodsValue,
    codCollectionAmount: codCollectionAmount,
    deliveryFee: deliveryFee.round(),
    customerPlatformFeeAmount: customerPlatformFeeAmount,
    driverPlatformFeeAmount: driverPlatformFeeAmount,
  );

  OrderPaymentMode get paymentMode => finance.paymentMode;

  String get combinedDriverNote {
    final parts = <String>[
      if (pickupDeliveryNote.trim().isNotEmpty)
        'Lấy hàng: ${pickupDeliveryNote.trim()}',
      if (deliveryDeliveryNote.trim().isNotEmpty)
        'Giao hàng: ${deliveryDeliveryNote.trim()}',
      if (note.trim().isNotEmpty) note.trim(),
    ];
    return parts.join('\n');
  }
}
