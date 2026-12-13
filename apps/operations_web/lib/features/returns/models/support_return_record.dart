import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support_orders/models/support_order.dart';
import '../constants/support_returns_strings.dart';

enum SupportReturnScope {
  disputes(SupportReturnsStrings.openDisputes),
  active(SupportReturnsStrings.active),
  returned(SupportReturnsStrings.returned),
  all(SupportReturnsStrings.all);

  const SupportReturnScope(this.label);
  final String label;

  bool includes(SupportReturnRecord record) => switch (this) {
    disputes => record.openDisputes.isNotEmpty,
    active => record.mission.isActive,
    returned => record.mission.status == OrderReturnStatus.returned,
    all => true,
  };
}

class SupportReturnRecord {
  const SupportReturnRecord({
    required this.mission,
    required this.order,
    this.driverName,
    this.disputes = const [],
    this.relatedTickets = const [],
  });

  final OrderReturn mission;
  final SupportOrder order;
  final String? driverName;
  final List<SupportTicket> disputes;
  final List<SupportTicket> relatedTickets;

  List<SupportTicket> get openDisputes =>
      disputes.where((ticket) => !ticket.status.isClosed).toList();

  bool matches(String query) => [
    order.trackingCode,
    driverName ?? '',
    mission.receiverName ?? '',
    mission.destinationAddress,
  ].join(' ').toLowerCase().contains(query.trim().toLowerCase());

  factory SupportReturnRecord.fromJson(Map<String, dynamic> row) {
    final order = Map<String, dynamic>.from(row['order'] as Map);
    final tickets =
        (order.remove('tickets') as List? ?? const [])
            .map(
              (item) => SupportTicket.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final mission = OrderReturn.fromJson(row);
    final parsedOrder = SupportOrder.fromJson(order);
    final directDriver = (row['driver'] as Map?)?['full_name']?.toString();
    final orderDriver = (order['driver'] as Map?)?['full_name']?.toString();
    final driverName =
        directDriver != null && directDriver.trim().isNotEmpty
            ? directDriver
            : (mission.driverId == parsedOrder.driverId &&
                    orderDriver != null &&
                    orderDriver.trim().isNotEmpty
                ? orderDriver
                : null);
    return SupportReturnRecord(
      mission: mission,
      order: parsedOrder,
      driverName: driverName,
      disputes: tickets
          .where(
            (ticket) => ticket.subject == SupportReturnsStrings.disputeSubject,
          )
          .toList(),
      relatedTickets: tickets
          .where(
            (ticket) => ticket.subject != SupportReturnsStrings.disputeSubject,
          )
          .toList(),
    );
  }
}
