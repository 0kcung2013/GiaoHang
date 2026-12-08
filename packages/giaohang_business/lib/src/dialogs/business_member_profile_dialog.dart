import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_analytics.dart';
import '../data/business_repository.dart';
import '../widgets/business_charts.dart';
import '../widgets/business_frame.dart';
import '../widgets/business_record_list.dart';
import 'business_finance_record_dialog.dart';

class BusinessMemberProfileDialog extends StatefulWidget {
  const BusinessMemberProfileDialog({
    super.key,
    required this.member,
    required this.repository,
    required this.period,
    required this.samples,
    this.openOrders,
  });

  final BusinessMembership member;
  final BusinessRepository repository;
  final BusinessPeriod period;
  final Future<List<BusinessOrderSample>> Function() samples;
  final VoidCallback? openOrders;

  @override
  State<BusinessMemberProfileDialog> createState() =>
      _BusinessMemberProfileDialogState();
}

class _BusinessMemberProfileDialogState
    extends State<BusinessMemberProfileDialog> {
  late Future<BusinessRow?> _profile = widget.repository.memberProfile(
    widget.member.id,
  );
  late Future<(int, int)> _metrics = _readMetrics(widget.member.memberId!);

  Future<(int, int)> _readMetrics(String memberId) async {
    final (samples, finance) = await (
      widget.samples(),
      widget.repository.financeSnapshot(widget.period.range()),
    ).wait;
    final attributes = await widget.repository.reportAttributes(
      finance.orders.map((row) => row.id).toSet(),
    );
    final charges = finance.orders.where(
      (row) => attributes[row.id]?.creatorId == memberId,
    );
    return (
      samples.where((row) => row.creatorId == memberId).length,
      charges.fold<int>(0, (sum, row) => sum + row.senderCharge),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.member.memberName ?? widget.member.email),
    content: SizedBox(
      width: 475,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            BusinessFields(
              fields: {
                'Email': widget.member.email,
                'Trạng thái': switch (widget.member.status) {
                  'active' => 'Đang hoạt động',
                  'pending' => BusinessText.pendingInvites,
                  'declined' => 'Đã từ chối',
                  'revoked' => 'Đã thu hồi',
                  _ => businessValue(widget.member.status),
                },
              },
            ),
            if (widget.member.memberId case final memberId?)
              FutureBuilder(
                future: _metrics,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const LinearProgressIndicator();
                  }
                  if (snapshot.hasError) {
                    return BusinessLoadNote(
                      retry: () => setState(() {
                        _metrics = _readMetrics(memberId);
                      }),
                    );
                  }
                  final (orders, cost) = snapshot.requireData;
                  return BusinessSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        BusinessChartTitle(widget.period.label),
                        const SizedBox(height: 8),
                        BusinessFields(
                          fields: {
                            'Đơn đã tạo': '$orders',
                            'Chi phí giao hàng đã hoàn tất': businessCurrency(
                              cost,
                            ),
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 12),
            const BusinessChartTitle('Lịch sử lời mời và quyền'),
            const SizedBox(height: 6),
            FutureBuilder(
              future: _profile,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snapshot.hasError) {
                  return BusinessLoadNote(
                    retry: () => setState(() {
                      _profile = widget.repository.memberProfile(
                        widget.member.id,
                      );
                    }),
                  );
                }
                final events =
                    (snapshot.data?['events'] as List?)?.cast<BusinessRow>() ??
                    [];
                if (events.isEmpty) {
                  return const BusinessLoadNote(
                    message: 'Chưa có lịch sử cho lời mời này.',
                  );
                }
                return Column(
                  children: [
                    for (final row in events)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(businessFinanceEvent(row)),
                        subtitle: Text(
                          '${businessWhen(row['created_at'])} · ${businessValue(row['actor_name'])}',
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      if (widget.openOrders case final open?)
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            open();
          },
          child: const Text('Xem đơn'),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(BusinessText.close),
      ),
    ],
  );
}
