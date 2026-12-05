import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:giaohang_domain/giaohang_domain.dart'
    show BusinessSettings, CargoDetails, CargoPricingPolicy;

import '../../../../../core/models/order_finance.dart';
import '../../../../../core/utils/delivery_fee_calculator.dart';
import '../utils/order_form_data.dart';
import '../utils/order_form_validators.dart';
import '../utils/sender_contact_loader.dart';

class CreateOrderPreparationException implements Exception {
  const CreateOrderPreparationException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef OrderSenderContactLoader =
    Future<SenderContactData> Function(WidgetRef ref);

class CreateOrderConfirmationController {
  const CreateOrderConfirmationController(
    this.ref, {
    OrderSenderContactLoader? senderLoader,
  }) : _senderLoader = senderLoader ?? loadSenderContact;

  final WidgetRef ref;
  final OrderSenderContactLoader _senderLoader;

  Future<OrderFormData> prepare({
    required String pickupAddress,
    required String pickupFormattedAddress,
    required String pickupAddressDetail,
    required String pickupDeliveryNote,
    required double pickupLat,
    required double pickupLng,
    required String deliveryAddress,
    required String deliveryFormattedAddress,
    required String deliveryAddressDetail,
    required String deliveryDeliveryNote,
    required double deliveryLat,
    required double deliveryLng,
    required String recipientName,
    required String recipientPhone,
    required String note,
    required String itemName,
    required String itemCategory,
    required String itemDescription,
    required double itemWeightKg,
    CargoDetails? cargoDetails,
    required XFile? cargoImage,
    String? existingItemImageUrl,
    String? sourceTrackingCode,
    double? previousDeliveryFee,
    String? preferredPaymentMethod,
    required int codCollectionAmount,
    required int goodsValue,
    required DeliveryFeePayer deliveryFeePayer,
    required DeliveryFeeEstimate quote,
    String? trafficDemoKey,
  }) async {
    final normalizedExistingImage = existingItemImageUrl?.trim();
    final hasExistingImage =
        normalizedExistingImage != null && normalizedExistingImage.isNotEmpty;
    final error = validateOrderDetails(
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      itemName: itemName,
      itemCategory: itemCategory,
      hasPhoto: cargoImage != null || hasExistingImage,
      itemWeight: itemWeightKg.toString(),
    );
    if (error != null) throw CreateOrderPreparationException(error);
    if (quote.settings != null && CargoPricingPolicy.enabled(quote.settings!)) {
      if (cargoDetails == null) {
        throw const CreateOrderPreparationException(
          'Vui lòng khai báo kích thước và số kiện hàng.',
        );
      }
      quote = quote.withCargo(itemWeightKg, cargoDetails);
    }
    late final SenderContactData sender;
    try {
      sender = await _senderLoader(ref);
    } on SenderContactException catch (error) {
      throw CreateOrderPreparationException(error.message);
    }

    final customerRate =
        quote.settings?.customerPlatformFeeBps(sender.customerType) ?? 0;
    final customerFee = BusinessSettings.calculatePlatformFee(
      quote.deliveryFee.round(),
      customerRate,
    );
    return OrderFormData(
      businessOwnerId: sender.businessOwnerId,
      pickupAddress: pickupAddress,
      pickupFormattedAddress: pickupFormattedAddress,
      pickupAddressDetail: pickupAddressDetail,
      pickupDeliveryNote: pickupDeliveryNote,
      pickupLat: pickupLat,
      pickupLng: pickupLng,
      deliveryAddress: deliveryAddress,
      deliveryFormattedAddress: deliveryFormattedAddress,
      deliveryAddressDetail: deliveryAddressDetail,
      deliveryDeliveryNote: deliveryDeliveryNote,
      deliveryLat: deliveryLat,
      deliveryLng: deliveryLng,
      senderName: sender.name,
      senderPhone: sender.phone,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      note: note,
      itemName: itemName,
      itemCategory: itemCategory,
      itemDescription: itemDescription,
      itemWeightKg: itemWeightKg,
      cargoDetails: quote.feeBreakdown.cargoDetails,
      cargoImage: cargoImage,
      existingItemImageUrl: hasExistingImage ? normalizedExistingImage : null,
      sourceTrackingCode: sourceTrackingCode,
      previousDeliveryFee: previousDeliveryFee,
      paymentMethod: deliveryFeePayer == DeliveryFeePayer.sender
          ? (preferredPaymentMethod == 'vnpay' ? 'vnpay' : 'wallet')
          : 'cash',
      deliveryFeePayer: deliveryFeePayer,
      goodsValue: goodsValue,
      codCollectionAmount: codCollectionAmount,
      deliveryFee: quote.deliveryFee,
      totalPrice: codCollectionAmount + quote.deliveryFee + customerFee,
      distanceMeters: quote.distanceMeters,
      durationSeconds: quote.durationSeconds,
      distanceSource: quote.source,
      feeBreakdown: quote.feeBreakdown,
      deliveryEta: quote.eta,
      trafficDemoKey: trafficDemoKey,
      settingsRevision: quote.settings?.revision,
      customerPlatformFeeRateBps: customerRate,
      driverPlatformFeeRateBps: quote.settings?.driverPlatformFeeBps ?? 0,
    );
  }
}
