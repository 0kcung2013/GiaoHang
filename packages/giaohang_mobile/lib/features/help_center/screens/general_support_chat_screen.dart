import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/mobile_app_role.dart';
import '../../notifications/widgets/support_chat_bubble_scope.dart';
import '../../order_help/data/customer_support_ticket_repository.dart';
import '../../order_help/widgets/support_chat/support_chat_sheet.dart';
import '../help_center_strings.dart';

class GeneralSupportChatScreen extends StatefulWidget {
  const GeneralSupportChatScreen({
    required this.role,
    this.repository,
    this.requesterId,
    this.initialTicketId,
    this.orderId,
    this.orderCode,
    this.subject,
    this.initialBody,
    this.contextMarker,
    super.key,
  });

  final MobileAppRole role;
  final ParticipantGeneralSupportTicketRepository? repository;
  final String? requesterId;
  final String? initialTicketId;
  final String? orderId;
  final String? orderCode;
  final String? subject, initialBody, contextMarker;

  @override
  State<GeneralSupportChatScreen> createState() =>
      _GeneralSupportChatScreenState();
}

class _GeneralSupportChatScreenState extends State<GeneralSupportChatScreen>
    with HideSupportChatBubble<GeneralSupportChatScreen> {
  late final _repository =
      widget.repository ?? SupabaseParticipantSupportTicketRepository();
  late final _requesterId =
      widget.requesterId ?? Supabase.instance.client.auth.currentUser?.id;
  late Future<SupportTicket?> _conversation = _load();

  Future<SupportTicket?> _load() async {
    if (_requesterId == null) return null;
    final targetId = widget.initialTicketId?.trim();
    if (targetId != null && targetId.isNotEmpty) {
      final repo = _repository;
      if (repo is SupabaseParticipantSupportTicketRepository) {
        return repo.fetchById(targetId);
      }
      if (widget.orderId != null && widget.orderId!.isNotEmpty) {
        final orderTickets = await repo.fetchForOrder(widget.orderId!);
        final matched = orderTickets.where((t) => t.id == targetId).firstOrNull;
        if (matched != null) return matched;
      }
      final generalTickets = await repo.fetchGeneralTickets();
      final matched = generalTickets.where((t) => t.id == targetId).firstOrNull;
      if (matched != null) return matched;
    }
    final orderId = widget.orderId;
    if (orderId != null && orderId.isNotEmpty) {
      final tickets =
          (await _repository.fetchForOrder(orderId))
              .where(
                (ticket) =>
                    ticket.requesterId == _requesterId &&
                    ticket.orderId == orderId &&
                    !ticket.status.isClosed &&
                    !ticket.isMonitoring,
              )
              .toList()
            ..sort((left, right) => right.updatedAt.compareTo(left.updatedAt));
      return tickets.firstOrNull;
    }
    final tickets =
        (await _repository.fetchGeneralTickets())
            .where(
              (ticket) =>
                  ticket.requesterId == _requesterId &&
                  ticket.orderId == null &&
                  (widget.contextMarker == null
                      ? !ticket.message.contains('[GD:')
                      : ticket.message.contains(widget.contextMarker!)) &&
                  !ticket.isMonitoring,
            )
            .toList()
          ..sort((left, right) {
            if (left.status.isClosed != right.status.isClosed) {
              return left.status.isClosed ? 1 : -1;
            }
            return right.updatedAt.compareTo(left.updatedAt);
          });
    return tickets.firstOrNull;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MobileUiStyle.of(context).bgLight,
    body: SafeArea(
      child: FutureBuilder<SupportTicket?>(
        future: _conversation,
        builder: (context, snapshot) {
          if (_requesterId == null) return _message(HelpCenterStrings.signIn);
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: CircularProgressIndicator(
                color: MobileUiStyle.of(context).accent,
              ),
            );
          }
          if (snapshot.hasError) {
            return _message(HelpCenterStrings.generalLoadError, retry: true);
          }
          final loaded = snapshot.data;
          return SupportChatSheet(
            key: ValueKey(loaded?.id),
            requesterId: _requesterId,
            requesterRole: widget.role.name,
            orderId: loaded?.orderId ?? widget.orderId,
            orderCode: widget.orderCode,
            subject:
                loaded?.subject ?? widget.subject ?? HelpCenterStrings.subject,
            initialBody: loaded == null || widget.orderId != null
                ? widget.initialBody
                : null,
            contextMarker: widget.contextMarker,
            priority: loaded?.priority ?? SupportTicketPriority.normal,
            repository: _repository,
            initialTicket: loaded,
            onNewRequest: () => setState(() {
              _conversation = Future<SupportTicket?>.value();
            }),
            embedded: true,
          );
        },
      ),
    ),
  );

  Widget _message(String message, {bool retry = false}) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.support_agent_rounded,
            color: MobileUiStyle.of(context).accent,
            size: 40,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            message,
            style: AppTextStyles.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (retry)
            TextButton(
              onPressed: () => setState(() {
                _conversation = _load();
              }),
              child: const Text(HelpCenterStrings.retry),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(HelpCenterStrings.close),
          ),
        ],
      ),
    ),
  );
}
