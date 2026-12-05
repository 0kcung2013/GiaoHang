import 'package:giaohang_domain/giaohang_domain.dart'
    show
        BusinessSettings,
        CargoPricingPolicy,
        CargoSizeGroup,
        parseCargoWeightKg;
import 'package:latlong2/latlong.dart';

import '../../../../../core/models/order_finance.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/order_cargo_utils.dart';
import '../utils/order_form_validators.dart';
import 'address_picker_result.dart';

bool canRecreateCustomerOrder(OrderModel order, {String? currentCustomerId}) {
  if (order.status != 'cancelled') return false;
  final uid = currentCustomerId?.trim();
  if (uid != null && uid.isNotEmpty && order.customerId != uid) {
    return false;
  }
  return true;
}

class OrderRecreateDraft {
  const OrderRecreateDraft({
    required this.sourceOrderId,
    required this.sourceTrackingCode,
    required this.previousDeliveryFee,
    required this.pickup,
    required this.delivery,
    required this.recipientName,
    required this.recipientPhone,
    required this.note,
    required this.itemName,
    required this.itemCategory,
    required this.itemDescription,
    required this.itemWeightText,
    required this.cargoSizeValue,
    required this.packageCountText,
    required this.existingItemImageUrl,
    required this.collectCod,
    required this.codCollectionAmount,
    required this.goodsValue,
    required this.preferredPaymentMethod,
  });

  final String sourceOrderId;
  final String sourceTrackingCode;
  final double previousDeliveryFee;
  final MapPickerResult pickup;
  final MapPickerResult delivery;
  final String recipientName;
  final String recipientPhone;
  final String note;
  final String itemName;
  final String itemCategory;
  final String itemDescription;
  final String itemWeightText;
  final String cargoSizeValue;
  final String packageCountText;
  final String? existingItemImageUrl;
  final bool collectCod;
  final int codCollectionAmount;
  final int goodsValue;
  final String preferredPaymentMethod;

  String get displaySourceCode {
    final code = sourceTrackingCode.trim();
    if (code.isNotEmpty) return code;
    final shortLen = sourceOrderId.length.clamp(0, 8);
    return '#${sourceOrderId.substring(0, shortLen)}';
  }

  factory OrderRecreateDraft.fromCancelledOrder(OrderModel order) {
    final collectCod = order.deliveryFeePayer == DeliveryFeePayer.recipient;
    final rawImage = order.itemImageUrl?.trim();
    final rawCategory = order.itemCategory?.trim() ?? '';
    final normalizedCategory = cargoCategories.contains(rawCategory)
        ? rawCategory
        : '';
    final preferredPaymentMethod = collectCod
        ? 'cash'
        : (order.paymentMethod == 'vnpay' ? 'vnpay' : 'wallet');
    return OrderRecreateDraft(
      sourceOrderId: order.id,
      sourceTrackingCode: order.trackingCode.trim(),
      previousDeliveryFee: order.deliveryFee,
      pickup: MapPickerResult(
        position: LatLng(order.pickupLat, order.pickupLng),
        formattedAddress: order.pickupAddress.trim(),
        addressDetail: '',
        deliveryNote: '',
      ),
      delivery: MapPickerResult(
        position: LatLng(order.deliveryLat, order.deliveryLng),
        formattedAddress: order.deliveryAddress.trim(),
        addressDetail: '',
        deliveryNote: '',
      ),
      recipientName: order.recipientName?.trim() ?? '',
      recipientPhone: order.recipientPhone?.trim() ?? '',
      note: order.note?.trim() ?? '',
      itemName: order.itemName?.trim() ?? '',
      itemCategory: normalizedCategory,
      itemDescription: order.itemDescription?.trim() ?? '',
      itemWeightText: formatCargoWeightInput(order.itemWeightKg),
      cargoSizeValue: order.cargoDetails?.sizeGroup.databaseValue ?? '',
      packageCountText: (order.cargoDetails?.packageCount ?? 1).toString(),
      existingItemImageUrl: rawImage == null || rawImage.isEmpty
          ? null
          : rawImage,
      collectCod: collectCod,
      codCollectionAmount: collectCod ? order.codCollectionAmount : 0,
      goodsValue: collectCod ? 0 : order.goodsValue,
      preferredPaymentMethod: preferredPaymentMethod,
    );
  }

  bool get hasValidLocation =>
      pickup.position.latitude != 0 &&
      pickup.position.longitude != 0 &&
      delivery.position.latitude != 0 &&
      delivery.position.longitude != 0 &&
      pickup.address.trim().isNotEmpty &&
      delivery.address.trim().isNotEmpty;

  /// Returns the first `CreateOrderScreen` step (0, 2, or 3) that requires
  /// user input before jumping straight to review/confirmation.
  int? firstIncompleteStep(BusinessSettings? settings) {
    if (!hasValidLocation) return 0;

    final detailsError = validateOrderDetails(
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      itemName: itemName,
      itemCategory: itemCategory,
      hasPhoto: existingItemImageUrl != null,
      itemWeight: itemWeightText,
    );
    if (detailsError != null) return 2;

    if (settings != null && CargoPricingPolicy.enabled(settings)) {
      final size = CargoSizeGroup.parse(cargoSizeValue);
      final count = int.tryParse(packageCountText.trim());
      final weight = parseCargoWeightKg(itemWeightText);
      if (size == null || count == null || count < 1 || count > 100) {
        return 2;
      }
      if (weight == null ||
          weight * 1000 > settings.number('cargo_extra_large_weight_g')) {
        return 2;
      }
    }

    final policy = settings ?? BusinessSettings();
    if (collectCod) {
      if (codCollectionAmount <= 0 || codCollectionAmount > policy.maxCod) {
        return 3;
      }
    } else {
      if (goodsValue <= 0 || goodsValue > policy.maxPaidGoodsValue) {
        return 3;
      }
    }
    return null;
  }

  String? incompleteNotice(BusinessSettings? settings) {
    final step = firstIncompleteStep(settings);
    return switch (step) {
      0 =>
        'Đơn cũ thiếu vị trí hợp lệ. Vui lòng chọn lại điểm lấy và điểm giao.',
      2 =>
        'Đơn cũ thiếu một số thông tin kiện hàng theo quy định hiện tại. Vui lòng bổ sung trước khi xác nhận.',
      3 =>
        'Thông tin thanh toán hoặc giá trị hàng của đơn cũ cần cập nhật theo hạn mức hiện hành.',
      _ => null,
    };
  }
}

String formatCargoWeightInput(double? weightKg) {
  if (weightKg == null || !weightKg.isFinite || weightKg <= 0) return '';
  return weightKg
      .toStringAsFixed(3)
      .replaceFirst(RegExp(r'\.?0+$'), '')
      .replaceAll('.', ',');
}
