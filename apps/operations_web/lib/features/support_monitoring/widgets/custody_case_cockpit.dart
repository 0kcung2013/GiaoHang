import 'dart:async';

import 'package:flutter/material.dart';

import '../../support/data/support_ticket_repository.dart';
import '../../support/models/support_ticket.dart';
import '../../support/widgets/support_work_theme.dart';
import '../constants/custody_strings.dart';
import '../models/custody_escalation.dart';
import '../models/monitoring_order_case.dart';
import 'custody_escalation_card.dart';
import 'custody_verdict_card.dart';

/// Khung xử lý vụ "Mất GPS khi đang giữ hàng": các bước leo thang theo
/// thời gian và kết luận xác minh. Đọc ghi chú của kênh Tài xế để biết việc
/// đã làm, ghi thêm bằng ghi chú nội bộ sẵn có.
class CustodyCaseCockpit extends StatefulWidget {
  const CustodyCaseCockpit({
    required this.orderCase,
    required this.repository,
    required this.currentUserId,
    required this.onSelectTicket,
    this.onChanged,
    super.key,
  });

  final MonitoringOrderCase orderCase;
  final SupportTicketConversationRepository repository;
  final String currentUserId;
  final ValueChanged<String> onSelectTicket;
  final VoidCallback? onChanged;

  /// Chỉ hiển thị khi đơn có sự cố mất GPS lúc tài xế đang giữ hàng.
  static bool appliesTo(MonitoringOrderCase orderCase) =>
      orderCase.custodyDriverTicket != null;

  @override
  State<CustodyCaseCockpit> createState() => _CustodyCaseCockpitState();
}

class _CustodyCaseCockpitState extends State<CustodyCaseCockpit> {
  final _verdictKey = GlobalKey();
  StreamSubscription<List<CaseMessage>>? _subscription;
  Timer? _ticker;
  List<CaseMessage>? _messages;
  String? _loadError;
  DateTime _now = DateTime.now();
  bool _recordingAdmin = false;

  SupportTicket? get _driverTicket => widget.orderCase.custodyDriverTicket;

  @override
  void initState() {
    super.initState();
    _subscribe();
    _ticker = Timer.periodic(
      const Duration(seconds: 30),
      (_) => mounted ? setState(() => _now = DateTime.now()) : null,
    );
  }

  @override
  void didUpdateWidget(CustodyCaseCockpit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderCase.custodyDriverTicket?.id != _driverTicket?.id) {
      _subscribe();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _ticker?.cancel();
    super.dispose();
  }

  void _subscribe() {
    _subscription?.cancel();
    _messages = null;
    _loadError = null;
    final ticket = _driverTicket;
    if (ticket == null) return;
    _subscription = widget.repository
        .watchMessages(ticket.id)
        .listen(
          (messages) {
            if (mounted) {
              setState(() {
                _messages = messages;
                _loadError = null;
              });
            }
          },
          onError: (_) {
            if (mounted) setState(() => _loadError = CustodyStrings.loadError);
          },
        );
  }

  bool get _canWrite {
    final ticket = _driverTicket;
    return ticket != null &&
        widget.currentUserId.isNotEmpty &&
        ticket.assignedTo == widget.currentUserId &&
        !ticket.status.isClosed;
  }

  Future<void> _postInternal(String body) async {
    final ticket = _driverTicket;
    if (ticket == null) return;
    await widget.repository.postMessage(
      ticket.id,
      body,
      visibility: CaseMessageVisibility.internal,
    );
    widget.onChanged?.call();
  }

  Future<void> _recordAdmin() async {
    if (_recordingAdmin) return;
    setState(() => _recordingAdmin = true);
    try {
      await _postInternal(
        '${CustodyStrings.adminMarker} ${CustodyStrings.adminNoteBody}',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text(CustodyStrings.saveError)),
        );
      }
    } finally {
      if (mounted) setState(() => _recordingAdmin = false);
    }
  }

  void _scrollToVerdict() {
    final target = _verdictKey.currentContext;
    if (target == null) return;
    unawaited(
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 250),
        alignment: 0.1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final driverTicket = _driverTicket;
    final event = widget.orderCase.custodyGpsEvent;
    if (driverTicket == null || event == null) return const SizedBox.shrink();
    final customerTicket = widget.orderCase.custodyCustomerTicket;
    final closed = driverTicket.status.isClosed;
    final escalation = CustodyEscalation.build(
      driverTicket: driverTicket,
      customerTicket: customerTicket,
      detectedAt: event.occurredAt,
      now: _now,
      driverMessages: _messages,
    );
    final canWrite = _canWrite;

    return Column(
      key: const Key('custody-case-cockpit'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (_loadError != null)
          Text(
            _loadError!,
            style: SupportWorkText.sans(
              fontSize: 12,
              color: SupportWorkColors.error,
            ),
          ),
        if (!closed)
          CustodyEscalationCard(
            escalation: escalation,
            now: _now,
            onOpenDriver: () => widget.onSelectTicket(driverTicket.id),
            onOpenCustomer: customerTicket == null
                ? null
                : () => widget.onSelectTicket(customerTicket.id),
            onRecordAdmin: canWrite && !_recordingAdmin ? _recordAdmin : null,
            onGoToVerdict: _scrollToVerdict,
          ),
        KeyedSubtree(
          key: _verdictKey,
          child: CustodyVerdictCard(
            record: escalation.verdict,
            canWrite: canWrite,
            closed: closed,
            orderId: widget.orderCase.orderId,
            onSave: (verdict, note) =>
                _postInternal(CustodyVerdictRecord.encode(verdict, note)),
          ),
        ),
      ],
    );
  }
}
