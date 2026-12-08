import 'package:flutter/material.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import 'business_charts.dart';
import 'business_frame.dart';
import 'business_section_charts.dart';

class BusinessOrderFollowup extends StatelessWidget {
  const BusinessOrderFollowup({
    super.key,
    required this.records,
    required this.order,
    required this.retry,
    required this.proofUrl,
  });

  final Future<BusinessOrderRecords> records;
  final BusinessRow order;
  final VoidCallback retry;
  final Future<String> Function(String) proofUrl;

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: records,
    builder: (context, snapshot) {
      final data = snapshot.data;
      return BusinessChartPair(
        main: BusinessChartCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const BusinessChartTitle('Dòng thời gian'),
              _TimingSummary(order: order),
              const SizedBox(height: 12),
              if (snapshot.connectionState != ConnectionState.done)
                const LinearProgressIndicator()
              else if (snapshot.hasError)
                BusinessLoadNote(retry: retry)
              else if (data != null && data.timeline.isNotEmpty)
                for (final (index, row) in data.timeline.indexed)
                  _TimelineEvent(
                    title:
                        row['title']?.toString() ??
                        businessOrderStatus(row['status']),
                    when: businessWhen(row['created_at']),
                    latest: index == 0,
                    connectsToNext: index < data.timeline.length - 1,
                  )
              else
                const BusinessLoadNote(message: 'Chưa có cập nhật trạng thái.'),
            ],
          ),
        ),
        aside: data == null
            ? const SizedBox.shrink()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _section(
                    'Bằng chứng giao nhận',
                    data.proofs,
                    'Chưa có bằng chứng giao nhận.',
                    (row) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.photo_outlined,
                        color: BusinessVisual.accent,
                      ),
                      title: Text(_proofLabel(row['stage'])),
                      subtitle: Text(businessWhen(row['captured_at'])),
                      trailing: const Icon(
                        Icons.open_in_full_rounded,
                        size: 18,
                      ),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => _ProofDialog(
                          title: _proofLabel(row['stage']),
                          load: () => proofUrl(row['storage_path'] as String),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _section(
                    'Yêu cầu hỗ trợ',
                    data.tickets,
                    'Chưa có yêu cầu hỗ trợ từ tài khoản này.',
                    (row) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.support_agent_outlined,
                        color: BusinessVisual.accent,
                      ),
                      title: Text(businessValue(row['subject'])),
                      subtitle: Text(
                        '${_ticketStatus(row['status'])} · ${businessWhen(row['created_at'])}',
                      ),
                    ),
                  ),
                ],
              ),
      );
    },
  );

  Widget _section(
    String title,
    List<BusinessRow> rows,
    String empty,
    Widget Function(BusinessRow) buildRow,
  ) => BusinessChartCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessChartTitle(title),
        const SizedBox(height: 8),
        if (rows.isEmpty) BusinessLoadNote(message: empty),
        for (final row in rows) buildRow(row),
      ],
    ),
  );
}

class _TimingSummary extends StatelessWidget {
  const _TimingSummary({required this.order});

  final BusinessRow order;

  @override
  Widget build(BuildContext context) {
    final milestones = [
      (label: 'Cập nhật gần nhất', value: order['updated_at']),
      (label: 'Dự kiến lấy hàng', value: order['estimated_pickup_at']),
      (label: 'Dự kiến giao hàng', value: order['estimated_delivery_at']),
    ].where((item) => item.value != null);
    if (milestones.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          for (final item in milestones)
            DecoratedBox(
              decoration: BoxDecoration(
                color: BusinessVisual.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      style: const TextStyle(color: BusinessVisual.muted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      businessWhen(item.value),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({
    required this.title,
    required this.when,
    required this.latest,
    required this.connectsToNext,
  });

  final String title, when;
  final bool latest, connectsToNext;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 24,
          child: Column(
            children: [
              const SizedBox(height: 4),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: latest
                      ? BusinessVisual.accent
                      : BusinessVisual.tintActive,
                  shape: BoxShape.circle,
                  border: Border.all(color: BusinessVisual.tint, width: 3),
                ),
                child: const SizedBox.square(dimension: 16),
              ),
              if (connectsToNext)
                const Expanded(
                  child: VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: BusinessVisual.line,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: connectsToNext ? 15 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(when, style: const TextStyle(color: BusinessVisual.muted)),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

String _proofLabel(Object? stage) {
  final value = stage?.toString() ?? '';
  if (value.startsWith('return_signature')) return 'Chữ ký hoàn hàng';
  if (value.startsWith('return')) return 'Ảnh hoàn hàng';
  if (value.startsWith('pickup')) return 'Ảnh lấy hàng';
  if (value.startsWith('delivery')) return 'Ảnh giao hàng';
  return 'Bằng chứng đơn hàng';
}

String _ticketStatus(Object? status) => switch (status) {
  'open' => 'Đang chờ tiếp nhận',
  'in_progress' => 'Đang xử lý',
  'waiting_customer' => 'Chờ phản hồi',
  'resolved' => 'Đã giải quyết',
  'closed' => 'Đã đóng',
  _ => businessValue(status),
};

class _ProofDialog extends StatefulWidget {
  const _ProofDialog({required this.title, required this.load});

  final String title;
  final Future<String> Function() load;

  @override
  State<_ProofDialog> createState() => _ProofDialogState();
}

class _ProofDialogState extends State<_ProofDialog> {
  late Future<String> _url = widget.load();

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: SizedBox(
      width: 640,
      child: FutureBuilder(
        future: _url,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          Widget retry() => BusinessLoadNote(
            message: 'Chưa mở được ảnh.',
            retry: () => setState(() {
              _url = widget.load();
            }),
          );
          if (snapshot.hasError) return retry();
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .60,
            ),
            child: InteractiveViewer(
              child: Image.network(
                snapshot.requireData,
                fit: BoxFit.contain,
                semanticLabel: widget.title,
                errorBuilder: (_, _, _) => retry(),
              ),
            ),
          );
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(BusinessText.close),
      ),
    ],
  );
}
