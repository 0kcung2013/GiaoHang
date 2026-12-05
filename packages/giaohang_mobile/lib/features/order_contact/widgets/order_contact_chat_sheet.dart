import 'dart:async';
import '../../../core/theme/mobile_ui_style.dart';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show RiskReporterRole;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/customer_order_service.dart';
import '../../risk_reports/widgets/risk_report_sheet.dart';
import '../models/order_contact_message.dart';
import '../models/order_contact_quick_replies.dart';
import '../models/order_contact_timeline.dart';
import '../order_contact_strings.dart';
import '../services/order_contact_transport.dart';
import '../utils/order_contact_time_formatter.dart';
import 'order_chat_evidence_picker.dart';

part 'order_contact_chat_components.dart';

Future<void> showOrderContactChatSheet({
  required BuildContext context,
  required String orderId,
  required String currentUserId,
  required OrderContactSenderRole currentRole,
  required String counterpartName,
  required OrderContactStage stage,
  String? expectedDriverId,
}) {
  final transport = SupabaseOrderContactTransport(
    client: Supabase.instance.client,
    orderId: orderId,
    currentUserId: currentUserId,
    expectedDriverId: expectedDriverId,
  );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => OrderContactChatSheet(
      orderId: orderId,
      currentUserId: currentUserId,
      currentRole: currentRole,
      counterpartName: counterpartName,
      stage: stage,
      transport: transport,
      onReport: (reportContext, messages) async {
        final order = await CustomerOrderService().getOrderById(orderId);
        if (!reportContext.mounted) return false;
        if (order == null ||
            OrderContactStage.fromStatus(order.status) ==
                OrderContactStage.general ||
            (expectedDriverId != null && order.driverId != expectedDriverId)) {
          ScaffoldMessenger.of(reportContext).showSnackBar(
            const SnackBar(
              content: Text(OrderContactStrings.reportUnavailable),
            ),
          );
          return false;
        }
        final report = await showRiskReportSheet(
          reportContext,
          order: order,
          role: currentRole == OrderContactSenderRole.driver
              ? RiskReporterRole.driver
              : RiskReporterRole.customer,
          initialMessageIds: messages,
        );
        return report != null;
      },
    ),
  );
}

class OrderContactChatSheet extends StatefulWidget {
  const OrderContactChatSheet({
    super.key,
    required this.orderId,
    required this.currentUserId,
    required this.currentRole,
    required this.counterpartName,
    required this.stage,
    required this.transport,
    this.onReport,
  });

  final String orderId;
  final String currentUserId;
  final OrderContactSenderRole currentRole;
  final String counterpartName;
  final OrderContactStage stage;
  final OrderContactTransport transport;
  final Future<bool> Function(BuildContext, List<String>)? onReport;

  @override
  State<OrderContactChatSheet> createState() => _OrderContactChatSheetState();
}

class _OrderContactChatSheetState extends State<OrderContactChatSheet> {
  final _controller = TextEditingController();
  final _timeline = OrderContactTimeline();
  Timer? _syncTimer;
  bool _refreshInFlight = false;
  bool _hasLoadedConversation = false;
  String? _lastReadMessageId;
  bool _connected = false;
  bool _connectionFailed = false;
  bool _sending = false;
  bool _canSend = true;
  bool _assignmentChanged = false;
  bool _reporting = false;
  bool _reportSent = false;
  late OrderContactStage _stage = widget.stage;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    // Register realtime before starting the history read, then catch up once
    // the channel joins. A message sent between those steps is never erased.
    final connecting = _connect();
    _syncTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      unawaited(_refreshConversation());
    });
    await _refreshConversation();
    await connecting;
    if (mounted && _connected) await _refreshConversation();
  }

  Future<void> _refreshConversation() async {
    if (!mounted || _refreshInFlight || _assignmentChanged) return;
    _refreshInFlight = true;
    try {
      final conversation = await widget.transport.loadConversation();
      if (!mounted) return;
      setState(() {
        _timeline.merge(conversation.messages);
        _canSend = conversation.canSend;
        _assignmentChanged = conversation.assignmentChanged;
        _stage = conversation.stage ?? _stage;
        _hasLoadedConversation = true;
        if (_connected) _connectionFailed = false;
      });
      if (!_assignmentChanged) unawaited(_markLatestRead());
    } catch (_) {
      if (mounted && !_hasLoadedConversation) {
        setState(() => _connectionFailed = true);
      }
    } finally {
      _refreshInFlight = false;
    }
  }

  Future<void> _markLatestRead() async {
    final message = _timeline.latestPersisted;
    if (message == null || message.id == _lastReadMessageId) return;
    _lastReadMessageId = message.id;
    try {
      await widget.transport.markRead(message.id);
    } catch (_) {
      if (_lastReadMessageId == message.id) _lastReadMessageId = null;
    }
  }

  Future<void> _connect() async {
    try {
      await widget.transport.connect(
        onMessage: (message) {
          if (!mounted ||
              _assignmentChanged ||
              message.orderId != widget.orderId) {
            return;
          }
          setState(() => _timeline.merge([message]));
          unawaited(_markLatestRead());
        },
        onConnectionChanged: (connected) {
          if (!mounted) return;
          setState(() {
            _connected = connected;
            if (connected) _connectionFailed = false;
          });
          if (connected && _hasLoadedConversation) {
            unawaited(_refreshConversation());
          }
        },
      );
    } catch (_) {
      if (mounted) setState(() => _connectionFailed = true);
    }
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _controller.dispose();
    unawaited(widget.transport.close());
    super.dispose();
  }

  Future<void> _send(String rawBody, OrderContactMessageKind kind) async {
    final body = rawBody.trim();
    if (body.isEmpty ||
        _sending ||
        !_connected ||
        !_canSend ||
        !_hasLoadedConversation) {
      return;
    }
    final message = OrderContactMessage.createPending(
      orderId: widget.orderId,
      senderId: widget.currentUserId,
      senderRole: widget.currentRole,
      body: body,
      sentAt: DateTime.now().toUtc(),
      kind: kind,
    );
    final clientMessageId = message.clientMessageId;
    setState(() {
      _sending = true;
      _timeline.merge([message]);
    });
    if (kind == OrderContactMessageKind.text) _controller.clear();
    try {
      final saved = await widget.transport.send(message);
      if (!mounted) return;
      setState(() => _timeline.merge([saved]));
    } catch (_) {
      if (!mounted) return;
      if (_timeline.hasPersisted(
        clientMessageId: clientMessageId,
        senderId: widget.currentUserId,
      )) {
        return;
      }
      setState(() => _timeline.removePending(clientMessageId));
      if (kind == OrderContactMessageKind.text && _controller.text.isEmpty) {
        _controller.text = body;
      }
      unawaited(_refreshConversation());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa gửi được tin nhắn. Vui lòng thử lại.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _reportMessages() async {
    final report = widget.onReport;
    if (report == null || _reporting || !_canSend) return;
    setState(() {
      _reporting = true;
      _reportSent = false;
    });
    try {
      final selection = await pickOrderChatEvidence(
        context,
        messages: _timeline.messages
            .where((message) => !message.id.startsWith('pending:'))
            .toList(),
        currentUserId: widget.currentUserId,
      );
      if (!mounted || !_canSend || selection == null) return;
      final sent = await report(context, selection);
      if (sent && mounted) setState(() => _reportSent = true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(OrderContactStrings.reportUnavailable)),
        );
      }
    } finally {
      if (mounted) setState(() => _reporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final responses = OrderContactQuickReplies.responsesFor(
      latest: _timeline.messages.lastOrNull,
      currentUserId: widget.currentUserId,
      role: widget.currentRole,
      stage: _stage,
    );
    final canCompose = _hasLoadedConversation && _connected && !_sending;
    return FractionallySizedBox(
      heightFactor: 0.9,
      child: Container(
        padding: EdgeInsets.only(bottom: bottomInset),
        decoration: BoxDecoration(
          color: MobileUiStyle.of(context).bgCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            _ChatHeader(
              counterpartName: widget.counterpartName,
              connected: _connected,
              connectionFailed: _connectionFailed,
              onReport:
                  _hasLoadedConversation &&
                      _canSend &&
                      widget.onReport != null &&
                      !_reporting &&
                      _timeline.latestPersisted != null
                  ? _reportMessages
                  : null,
              onClose: () => Navigator.pop(context),
            ),
            if (_reportSent)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Text(
                    OrderContactStrings.reportSent,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: MobileUiStyle.of(context).success,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _MessageList(
                messages: _timeline.messages,
                currentUserId: widget.currentUserId,
              ),
            ),
            if (_canSend) ...[
              if (bottomInset == 0)
                _QuickMessages(
                  title: responses == null
                      ? OrderContactStrings.sendQuickly
                      : OrderContactStrings.respondQuickly,
                  messages:
                      responses ??
                      OrderContactQuickReplies.suggestions(
                        stage: _stage,
                        role: widget.currentRole,
                      ),
                  enabled: canCompose,
                  onSend: (body) =>
                      _send(body, OrderContactMessageKind.quickReply),
                ),
              _MessageComposer(
                controller: _controller,
                enabled: canCompose,
                onSend: () =>
                    _send(_controller.text, OrderContactMessageKind.text),
              ),
            ] else
              _ReadOnlyConversationNotice(
                assignmentChanged: _assignmentChanged,
              ),
          ],
        ),
      ),
    );
  }
}
