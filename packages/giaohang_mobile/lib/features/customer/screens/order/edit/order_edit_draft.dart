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

  bool routeChanged(OrderModel order) => _coordinateChanges(order).isNotEmpty;

  Map<String, double> _coordinateChanges(OrderModel order) => {
    if (pickup.position.latitude != order.pickupLat)
      'pickup_lat': pickup.position.latitude,
    if (pickup.position.longitude != order.pickupLng)
      'pickup_lng': pickup.position.longitude,
    if (delivery.position.latitude != order.deliveryLat)
      'delivery_lat': delivery.position.latitude,
    if (delivery.position.longitude != order.deliveryLng)
      'delivery_lng': delivery.position.longitude,
  };

  Map<String, dynamic> toJson(
    OrderModel order, {
    double? distanceMeters,
    int? quotedFee,
  }) {
    // Keep the stored precision of any coordinate read from JSON and left as-is.
    final coordinates = _coordinateChanges(order);
    return {
      ...coordinates,
      if (pickup.address != order.pickupAddress.trim())
        'pickup_address': pickup.address,
      if (delivery.address != order.deliveryAddress.trim())
        'delivery_address': delivery.address,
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
      if (coordinates.isNotEmpty) ...{
        'quoted_distance_m': ?distanceMeters,
        'quoted_delivery_fee': ?quotedFee,
      },
    };
  }
}
