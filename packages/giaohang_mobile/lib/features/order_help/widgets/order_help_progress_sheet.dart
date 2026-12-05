import 'dart:async';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../notifications/widgets/support_chat_bubble_scope.dart';
import '../../risk_reports/data/participant_risk_report_query_repository.dart';
import '../../risk_reports/models/participant_risk_report_summary.dart';
import '../data/customer_support_ticket_repository.dart';
import '../utils/order_help_ui.dart';
import 'order_help_conversation.dart';
import 'order_help_event_row.dart';
import 'support_chat/support_chat_sheet.dart';

Future<void> showSupportTicketProgressSheet(
  BuildContext context,
  SupportTicket ticket,
  ParticipantSupportTicketRepository repository, {
  String? orderCode,
}) async {
  await showParticipantSupportChatSheet(
    context,
    requesterId: ticket.requesterId,
    requesterRole: ticket.requesterRole,
    orderId: ticket.orderId ?? '',
    orderCode: orderCode,
    subject: ticket.subject,
    priority: ticket.priority,
    repository: repository,
    initialTicket: ticket,
  );
}

Future<void> showRiskReportProgressSheet(
  BuildContext context,
  ParticipantRiskReportSummary report,
  ParticipantRiskReportQueryRepository repository,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RiskProgressLoader(report: report, repository: repository),
  );
}

class _RiskProgressLoader extends StatefulWidget {
  const _RiskProgressLoader({required this.report, required this.repository});

  final ParticipantRiskReportSummary report;
  final ParticipantRiskReportQueryRepository repository;

  @override
  State<_RiskProgressLoader> createState() => _RiskProgressLoaderState();
}

class _RiskProgressLoaderState extends State<_RiskProgressLoader>
    with HideSupportChatBubble<_RiskProgressLoader> {
  late final Future<List<RiskReportEvent>> _events = widget.repository
      .fetchEvents(widget.report.id);
  List<CaseMessage>? _messages;
  late ParticipantRiskReportSummary _report;
  StreamSubscription<List<CaseMessage>>? _messageSubscription;
  StreamSubscription<ParticipantRiskReportSummary?>? _reportSubscription;
  String? _error;
  int _messageRevision = 0;

  @override
  void initState() {
    super.initState();
    _report = widget.report;
    final repository = widget.repository;
    if (repository is ParticipantRiskLiveRepository) {
      final live = repository as ParticipantRiskLiveRepository;
      _messageSubscription = live
          .watchMessages(_report.id)
          .listen(
            (messages) {
              ++_messageRevision;
              if (mounted) {
                setState(() {
                  _messages = messages;
                  _error = null;
                });
              }
            },
            onError: (_) {
              if (mounted) {
                setState(
                  () =>
                      _error = 'Mất kết nối hội thoại. Hãy mở lại để kết nối.',
                );
              }
            },
          );
      _reportSubscription = live
          .watchReport(_report.id)
          .listen(
            (report) {
              if (mounted && report != null) setState(() => _report = report);
            },
            onError: (_) {
              if (mounted) {
                setState(() => _error = 'Chưa đồng bộ được trạng thái hồ sơ.');
              }
            },
          );
    }
    _loadMessages();
  }

  @override
  void dispose() {
    unawaited(_messageSubscription?.cancel());
    unawaited(_reportSubscription?.cancel());
    super.dispose();
  }

  Future<void> _loadMessages() async {
    final repository = widget.repository;
    if (repository is! ParticipantRiskConversationRepository) {
      if (mounted) setState(() => _messages = const []);
      return;
    }
    final conversations = repository as ParticipantRiskConversationRepository;
    final revision = _messageRevision;
    try {
      final messages = await conversations.fetchMessages(widget.report.id);
      if (mounted && revision == _messageRevision) {
        setState(() => _messages = messages);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _messages ??= [];
          _error = 'Không tải được hội thoại. Hãy mở lại để thử.';
        });
      }
    }
  }

  Future<void> _send(String body) async {
    final repository = widget.repository;
    if (repository is! ParticipantRiskConversationRepository) return;
    final conversations = repository as ParticipantRiskConversationRepository;
    await conversations.postMessage(widget.report.id, body);
    await _loadMessages();
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return FutureBuilder<List<RiskReportEvent>>(
      future: _events,
      builder: (context, snapshot) => _ProgressSheet(
        title: report.title,
        recordId: report.id,
        statusLabel: OrderHelpUi.riskStatusLabel(report.status),
        statusColor: OrderHelpUi.riskStatusColor(report.status),
        statusIcon: OrderHelpUi.riskStatusIcon(report.status),
        description: _error == null
            ? report.description
            : '${report.description}\n\n$_error',
        resolution: report.resolution,
        updatedAt: report.updatedAt,
        events: snapshot.data,
        messages: _messages,
        onSend: report.status.isClosed ? null : _send,
      ),
    );
  }
}

class _ProgressSheet extends StatelessWidget {
  const _ProgressSheet({
    required this.title,
    required this.recordId,
    required this.statusLabel,
    required this.statusColor,
    required this.statusIcon,
    required this.description,
    required this.updatedAt,
    this.resolution,
    this.events,
    this.messages,
    this.onSend,
  });

  final String title;
  final String recordId;
  final String statusLabel;
  final Color statusColor;
  final IconData statusIcon;
  final String description;
  final String? resolution;
  final DateTime updatedAt;
  final List<RiskReportEvent>? events;
  final List<CaseMessage>? messages;
  final Future<void> Function(String body)? onSend;

  @override
  Widget build(BuildContext context) {
    final shortId = recordId.length <= 8
        ? recordId.toUpperCase()
        : recordId.substring(0, 8).toUpperCase();
    return FractionallySizedBox(
      heightFactor: 0.86,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: MobileUiStyle.of(context).bgLight,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: AppShadow.elevated,
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: MobileUiStyle.of(context).bgCard,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(
                  bottom: BorderSide(color: MobileUiStyle.of(context).border),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: MobileUiStyle.of(context).radius.md,
                    ),
                    child: Icon(statusIcon, color: statusColor),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: AppTextStyles.headingMedium),
                        Text('#$shortId', style: AppTextStyles.mono),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenH),
                children: [
                  _StatusCard(
                    label: statusLabel,
                    color: statusColor,
                    icon: statusIcon,
                    updatedAt: updatedAt,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _ContentCard(title: 'Nội dung đã gửi', body: description),
                  if ((resolution ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    _ContentCard(
                      title: 'Kết quả xử lý',
                      body: resolution!,
                      color: MobileUiStyle.of(context).success,
                    ),
                  ],
                  if (events != null) ...[
                    const SizedBox(height: AppSpacing.xl),
                    Text('Tiến độ', style: AppTextStyles.headingSmall),
                    const SizedBox(height: AppSpacing.md),
                    for (final event in events!)
                      OrderHelpEventRow(event: event),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  OrderHelpConversation(messages: messages, onSend: onSend),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.label,
    required this.color,
    required this.icon,
    required this.updatedAt,
  });

  final String label;
  final Color color;
  final IconData icon;
  final DateTime updatedAt;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: MobileUiStyle.of(context).radius.lg,
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(label, style: AppTextStyles.labelLarge)),
          Text(
            OrderHelpUi.dateTime(updatedAt),
            style: AppTextStyles.labelSmall.copyWith(
              color: MobileUiStyle.of(context).textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContentCard extends StatelessWidget {
  const _ContentCard({required this.title, required this.body, this.color});

  final String title;
  final String body;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: MobileUiStyle.of(context).bgCard,
        borderRadius: MobileUiStyle.of(context).radius.lg,
        border: Border.all(
          color:
              color?.withValues(alpha: 0.3) ?? MobileUiStyle.of(context).border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            style: AppTextStyles.bodyMedium.copyWith(
              color: MobileUiStyle.of(context).textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
