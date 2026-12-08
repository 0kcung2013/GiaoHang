import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import '../dialogs/business_order_map_dialog.dart';
import '../dialogs/business_order_support_dialog.dart';
import '../widgets/business_form_controls.dart';
import '../widgets/business_order_followup.dart';
import '../widgets/business_frame.dart';
import '../widgets/business_order_header.dart';
import '../widgets/business_order_information.dart';
import 'business_orders_screen.dart';

class BusinessOrderDetailScreen extends StatefulWidget {
  const BusinessOrderDetailScreen({
    super.key,
    required this.repository,
    required this.orderId,
  });
  final BusinessRepository repository;
  final String orderId;

  @override
  State<BusinessOrderDetailScreen> createState() =>
      _BusinessOrderDetailScreenState();
}

class _BusinessOrderDetailScreenState extends State<BusinessOrderDetailScreen> {
  late Future<BusinessRow?> _record = widget.repository.order(widget.orderId);
  late final _people = widget.repository.workspace();
  Future<BusinessOrderRecords>? _records;
  final _timeline = GlobalKey();

  void _reloadRecords() => setState(() {
    _records = widget.repository.orderRecords(widget.orderId);
  });

  Future<void> _support() async {
    final sent = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BusinessOrderSupportDialog(
        send: (subject, message) => widget.repository.requestSupport(
          widget.orderId,
          subject: subject,
          message: message,
        ),
      ),
    );
    if (mounted && sent == true) {
      _reloadRecords();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã gửi yêu cầu hỗ trợ.')));
    }
  }

  void _tracking() {
    final target = _timeline.currentContext;
    if (target != null) Scrollable.ensureVisible(target);
  }

  void _reconcile(BusinessRow row) {
    final today = VietnamTime.dateOnly(VietnamTime.now());
    final createdAt = DateTime.tryParse('${row['created_at']}');
    final start = createdAt == null
        ? today
        : VietnamTime.dateOnly(VietnamTime.toWallClock(createdAt));
    final limit = DateTime(start.year, start.month, start.day + 365);
    final end = limit.isBefore(today) ? limit : today;
    String date(DateTime value) => value.toIso8601String().split('T').first;
    context.push(
      BusinessSection.finance.location({
        'order': widget.orderId,
        'code': businessOrderTitle(row),
        'start': date(start),
        'end': date(end),
      }),
    );
  }

  @override
  Widget build(BuildContext context) => BusinessPageBody(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessHeading(
          title: 'Chi tiết đơn',
          showBack: false,
          actions: [
            TextButton.icon(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(BusinessSection.orders.path);
                }
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('Quay lại'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder(
          future: _record,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return BusinessLoadNote(
                retry: () => setState(() {
                  _record = widget.repository.order(widget.orderId);
                }),
              );
            }
            final row = snapshot.data;
            if (row == null) {
              return const BusinessLoadNote(
                message: 'Không tìm thấy đơn doanh nghiệp.',
              );
            }
            return _order(row);
          },
        ),
      ],
    ),
  );

  Widget _order(BusinessRow row) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FutureBuilder(
        future: _people,
        builder: (context, snapshot) => BusinessOrderHeader(
          order: row,
          creator: businessCreators(snapshot.data)[row['created_by_user_id']],
          actions: [
            FilledButton.icon(
              onPressed: _tracking,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                visualDensity: VisualDensity.standard,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.timeline, size: 19),
              label: const Text('Theo dõi đơn'),
            ),
            OutlinedButton.icon(
              style: businessControlStyle(compact: true),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => BusinessOrderMapDialog(
                  code: businessOrderTitle(row),
                  load: () => widget.repository.orderMap(widget.orderId),
                ),
              ),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: const Text('Mở bản đồ'),
            ),
            if (!businessOrderIsPersonal(row))
              OutlinedButton.icon(
                style: businessControlStyle(compact: true),
                onPressed: () => _reconcile(row),
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: const Text('Đối soát đơn'),
              ),
            OutlinedButton.icon(
              style: businessControlStyle(compact: true),
              onPressed: _support,
              icon: const Icon(Icons.support_agent_outlined, size: 18),
              label: const Text('Gửi yêu cầu hỗ trợ'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      BusinessOrderInformation(order: row),
      const SizedBox(height: 14),
      BusinessOrderFollowup(
        key: _timeline,
        order: row,
        records: _records ??= widget.repository.orderRecords(widget.orderId),
        retry: _reloadRecords,
        proofUrl: widget.repository.proofUrl,
      ),
    ],
  );
}
