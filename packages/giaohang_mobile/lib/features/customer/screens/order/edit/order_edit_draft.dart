import '../../../../../core/models/order_model.dart';
import '../../create_order/models/address_picker_result.dart';
import 'package:latlong2/latlong.dart';
import 'order_edit_strings.dart';

bool canEditCustomerOrder(OrderModel order) =>
    const {'pending', 'confirmed'}.contains(order.status) &&
    order.driverId == null &&
    order.actualPickedUpAt == null;

MapPickerResult orderEditLocation(OrderModel order, {required bool pickup}) =>
    MapPickerResult(
      position: LatLng(
        pickup ? order.pickupLat : order.deliveryLat,
        pickup ? order.pickupLng : order.deliveryLng,
      ),
      formattedAddress: pickup ? order.pickupAddress : order.deliveryAddress,
      addressDetail: '',
      deliveryNote: '',
    );

class OrderEditDraft {
  const OrderEditDraft({
    required this.pickup,
    required this.delivery,
    required this.recipientName,
    required this.recipientPhone,
    required this.itemName,
    required this.itemDescription,
    required this.note,
  });
  final MapPickerResult pickup, delivery;
  final String recipientName, recipientPhone, itemName, itemDescription, note;

  bool routeChanged(OrderModel order) =>
      pickup.position.latitude != order.pickupLat ||
      pickup.position.longitude != order.pickupLng ||
      delivery.position.latitude != order.deliveryLat ||
      delivery.position.longitude != order.deliveryLng;

  Map<String, dynamic> toJson({double? distanceMeters, int? quotedFee}) => {
    'pickup_address': pickup.address,
    'pickup_lat': pickup.position.latitude,
    'pickup_lng': pickup.position.longitude,
    'delivery_address': delivery.address,
    'delivery_lat': delivery.position.latitude,
    'delivery_lng': delivery.position.longitude,
    'recipient_name': recipientName.trim(),
    'recipient_phone': recipientPhone.trim(),
    'item_name': itemName.trim(),
    'item_description': itemDescription.trim(),
    'note': [
      if (pickup.deliveryNote.trim().isNotEmpty)
        '${OrderEditStrings.pickup}: ${pickup.deliveryNote.trim()}',
      if (delivery.deliveryNote.trim().isNotEmpty)
        '${OrderEditStrings.delivery}: ${delivery.deliveryNote.trim()}',
      if (note.trim().isNotEmpty) note.trim(),
    ].join('\n'),
    'quoted_distance_m': ?distanceMeters,
    'quoted_delivery_fee': ?quotedFee,
  };
}
