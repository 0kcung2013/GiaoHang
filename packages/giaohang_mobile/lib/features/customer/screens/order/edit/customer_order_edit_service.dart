import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show BusinessSettings;
import '../../../../../core/models/order_model.dart';
import '../../../../../core/services/customer_order_command_service.dart';
import '../../../../../core/services/osrm_service.dart';
import '../../../../../core/utils/geo_utils.dart';
import '../../../../../core/utils/delivery_pricing_policy.dart';
import 'order_edit_draft.dart';
import 'order_edit_strings.dart';

final customerOrderEditServiceProvider = Provider(
  (ref) => CustomerOrderEditService(),
);

class OrderEditQuote {
  const OrderEditQuote({
    required this.distanceMeters,
    required this.deliveryFee,
  });
  final double distanceMeters;
  final int deliveryFee;
}

class CustomerOrderEditService {
  CustomerOrderEditService({CustomerOrderRpcInvoker? invoke, OsrmService? osrm})
    : _invoke =
          invoke ??
          ((name, params) =>
              Supabase.instance.client.rpc(name, params: params)),
      _osrm = osrm ?? OsrmService();
  final CustomerOrderRpcInvoker _invoke;
  final OsrmService _osrm;

  Future<OrderEditQuote> quote(OrderModel order, OrderEditDraft draft) async {
    final direct = GeoUtils.distanceMeters(
      fromLat: draft.pickup.position.latitude,
      fromLng: draft.pickup.position.longitude,
      toLat: draft.delivery.position.latitude,
      toLng: draft.delivery.position.longitude,
    );
    if (direct < 50) throw const OrderEditException(OrderEditStrings.tooClose);
    final route = await _osrm.getRoute(
      startLat: draft.pickup.position.latitude,
      startLng: draft.pickup.position.longitude,
      endLat: draft.delivery.position.latitude,
      endLng: draft.delivery.position.longitude,
    );
    if (route == null ||
        !route.distanceMeters.isFinite ||
        route.distanceMeters <= 0) {
      throw const OrderEditException(OrderEditStrings.routeFailed);
    }
    final fee = DeliveryPricingPolicy.calculate(
      distanceMeters: route.distanceMeters,
      settings:
          order.businessPolicy ??
          BusinessSettings(values: BusinessSettings.legacyDefaults),
      cargo: order.cargoDetails,
      weightKg: order.itemWeightKg,
    );
    return OrderEditQuote(
      distanceMeters: route.distanceMeters,
      deliveryFee: fee.total.round(),
    );
  }

  Future<OrderModel> save(
    OrderModel order,
    OrderEditDraft draft,
    OrderEditQuote? quote,
  ) async {
    try {
      final response = await _invoke('update_customer_order', {
        'p_order_id': order.id,
        'p_expected_updated_at': order.updatedAt.toUtc().toIso8601String(),
        'p_changes': draft.toJson(
          distanceMeters: draft.routeChanged(order)
              ? quote?.distanceMeters
              : null,
          quotedFee: draft.routeChanged(order) ? quote?.deliveryFee : null,
        ),
      });
      final row = response is List ? response.single : response;
      return OrderModel.fromJson(Map<String, dynamic>.from(row as Map));
    } catch (error) {
      final text = error.toString();
      final message = text.contains('ORDER_EDIT_STALE')
          ? OrderEditStrings.stale
          : text.contains('ORDER_EDIT_LOCKED')
          ? OrderEditStrings.locked
          : text.contains('ORDER_EDIT_PAID_FEE')
          ? OrderEditStrings.paidFeeLocked
          : text.contains('ORDER_EDIT_FORBIDDEN')
          ? OrderEditStrings.forbidden
          : text.contains('ORDER_EDIT_QUOTE')
          ? OrderEditStrings.routeRequired
          : OrderEditStrings.failed;
      throw OrderEditException(message);
    }
  }
}

class OrderEditException implements Exception {
  const OrderEditException(this.message);
  final String message;
  @override
  String toString() => message;
}
