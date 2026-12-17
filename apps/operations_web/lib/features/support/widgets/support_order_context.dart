import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show SupportIssue;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support_monitoring/widgets/monitoring_contact_hub_card.dart';
import '../../support_monitoring/widgets/monitoring_mini_gps_map.dart';
import '../../support_orders/widgets/support_order_information.dart';
import '../../support_orders/utils/support_order_information_strings.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../dialogs/create_support_ticket_dialog.dart';
import '../dialogs/support_simulated_call_dialog.dart';
import '../data/support_ticket_repository.dart';
import '../data/support_order_context_repository.dart';
import '../models/support_ticket.dart';
import 'support_case_order_tools.dart';
import 'support_work_hud.dart';
import 'support_work_theme.dart';

/// Shared order context for support tickets and incident investigations.
/// Conversation links stay scoped to each requester; no shared public thread.
class SupportOrderContext extends StatefulWidget {
  const SupportOrderContext({
    required this.orderId,
    this.ticket,
    this.currentTicketId,
    this.subject,
    this.repository,
    this.showOverviewCard = false,
    this.showMiniGpsMap = false,
    this.showContactHub = false,
    this.tileProvider,
    this.onOrderChanged,
    this.onOpenJourneyReplay,
    this.onSelectLinkedTicket,
    this.onSimulatedCall,
    super.key,
  });
  final String orderId;
  final SupportTicket? ticket;
  final String? currentTicketId;
  final String? subject;
  final SupportOrderContextRepository? repository;
  final bool showOverviewCard;
  final bool showMiniGpsMap;
  final bool showContactHub;
  final TileProvider? tileProvider;
  final ValueChanged<String>? onOrderChanged;
  final ValueChanged<String>? onOpenJourneyReplay;
  final ValueChanged<String>? onSelectLinkedTicket;
  final ValueChanged<SupportCallTarget>? onSimulatedCall;

  @override
  State<SupportOrderContext> createState() => _SupportOrderContextState();
}

class _SupportOrderContextState extends State<SupportOrderContext> {
  late Future<SupportOrderContextData> _data = _load();
  bool _creating = false;
  String? _lastOrderStatus;
  StreamSubscription<void>? _changes;
  Timer? _refreshTimer;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _watchChanges();
  }

  void _watchChanges() {
    final repository =
        widget.repository ??
        SupabaseSupportOrderContextRepository(Supabase.instance.client);
    if (repository is! SupportOrderContextChangesRepository) return;
    _changes = (repository as SupportOrderContextChangesRepository)
        .watchOrder(widget.orderId)
        .listen(
          (_) => _scheduleRefresh(),
          onError: (Object error) => _scheduleRefresh(),
        );
    _pollTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _scheduleRefresh(),
    );
  }

  void _scheduleRefresh() {
    if (_refreshTimer != null) return;
    _refreshTimer = Timer(const Duration(seconds: 2), () {
      _refreshTimer = null;
      if (mounted && !_creating) setState(() => _data = _load());
    });
  }

  @override
  void dispose() {
    _changes?.cancel();
    _refreshTimer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant SupportOrderContext oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderId != widget.orderId ||
        oldWidget.repository != widget.repository) {
      _changes?.cancel();
      _pollTimer?.cancel();
      _refreshTimer?.cancel();
      _refreshTimer = null;
      _watchChanges();
      _data = _load();
    }
  }

  Future<void> _contact(SupportOrderContextData data, String party) async {
    if (_creating) return;
    final order = data.order;
    final requesterId = party == 'customer' ? order.customerId : order.driverId;
    final contact = party == 'customer' ? order.customer : order.driver;
    for (final ticket in data.tickets) {
      if (ticket.requesterId == requesterId &&
          widget.subject != null &&
          ticket.subject == widget.subject &&
          !ticket.isClosed) {
        if (ticket.id != widget.currentTicketId) {
          if (widget.onSelectLinkedTicket != null) {
            widget.onSelectLinkedTicket!(ticket.id);
          } else {
            await context.push('/support-ticket/${ticket.id}');
          }
        }
        return;
      }
    }
    final draft = await showCreateSupportTicketDialog(
      context,
      requesterId: requesterId,
      requesterLabel: contact?.name,
      orderId: widget.orderId,
      orderLabel: order.trackingCode,
      subject: widget.subject,
    );
    if (draft == null || !mounted) return;
    setState(() => _creating = true);
    try {
      final client = Supabase.instance.client;
      await SupabaseSupportTicketRepository(
        client,
      ).createTicket(draft, client.auth.currentUser!.id);
      if (mounted) {
        setState(() {
          _data = _load();
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chưa tạo được trao đổi. Vui lòng thử lại.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<SupportOrderContextData> _load() async {
    final result =
        await (widget.repository ??
                SupabaseSupportOrderContextRepository(Supabase.instance.client))
            .fetch(widget.orderId);
    final nextStatus = result.order.status;
    if (_lastOrderStatus != null && _lastOrderStatus != nextStatus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onOrderChanged?.call(nextStatus);
      });
    }
    _lastOrderStatus = nextStatus;
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FutureBuilder<SupportOrderContextData>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                SupportOrderInformationStrings.loadError,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark ? ReviewHudColors.red : AppColors.error,
                ),
              ),
              _reload(isDark),
            ],
          );
        }
        final row = snapshot.data;
        if (row == null) {
          return LinearProgressIndicator(
            color: isDark ? ReviewHudColors.cyan : AppColors.accent,
          );
        }
        final order = row.order;
        final isAppealTicket =
            widget.ticket != null && isGoodsRecoveryAppealTicket(widget.ticket!);
        final showGoodsRecovery =
            isAppealTicket ||
            (widget.ticket?.requesterRole == 'customer' &&
                SupportIssue.fromSubject(widget.ticket!.subject) ==
                    SupportIssue.recipientDidNotReceive);
        final onContactCustomer =
            order.customerId != null && !_creating && !row.ticketLoadFailed
            ? () => _contact(row, 'customer')
            : null;
        final onContactDriver =
            order.driverId != null && !_creating && !row.ticketLoadFailed
            ? () => _contact(row, 'driver')
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.showContactHub) ...[
              MonitoringContactHubCard(
                order: order,
                ticket: widget.ticket,
                onContactDriver: onContactDriver,
                onContactCustomer: onContactCustomer,
                linkedTickets: row.tickets,
                currentTicketId: widget.currentTicketId,
                onSelectLinkedTicket: (ticketId) {
                  if (widget.onSelectLinkedTicket != null) {
                    widget.onSelectLinkedTicket!(ticketId);
                  } else {
                    context.push('/support-ticket/$ticketId');
                  }
                },
              ),
              const SizedBox(height: 12),
            ],
            if (widget.showMiniGpsMap) ...[
              MonitoringMiniGpsMap(
                order: order,
                tileProvider: widget.tileProvider,
                onOpenJourneyReplay: widget.onOpenJourneyReplay == null
                    ? null
                    : () => widget.onOpenJourneyReplay!(order.id),
              ),
              const SizedBox(height: 12),
            ],
            if (widget.showOverviewCard || showGoodsRecovery)
              SupportCaseOrderTools(
                order: order,
                showGoodsRecovery: showGoodsRecovery,
                isAppeal: isAppealTicket,
                prioritizePayment:
                    SupportIssue.fromSubject(widget.subject ?? '') ==
                    SupportIssue.payment,
                onContactCustomer: onContactCustomer,
                onContactDriver: onContactDriver,
                onSimulatedCall: widget.onSimulatedCall,
              )
            else
              SupportOrderInformation(
                order: order,
                onContactCustomer: onContactCustomer,
                onContactDriver: onContactDriver,
              ),
            if (row.ticketLoadFailed) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                SupportOrderInformationStrings.ticketLoadError,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark ? ReviewHudColors.red : AppColors.error,
                ),
              ),
            ],
            Align(alignment: Alignment.centerRight, child: _reload(isDark)),
            if (!widget.showContactHub)
              _LinkedOrderTicketsSection(
                tickets: row.tickets
                    .where((t) => t.id != widget.currentTicketId)
                    .toList(),
                grouped: widget.showOverviewCard || isDark,
                onSelect: (ticketId) {
                  if (widget.onSelectLinkedTicket != null) {
                    widget.onSelectLinkedTicket!(ticketId);
                  } else {
                    context.push('/support-ticket/$ticketId');
                  }
                },
              ),
          ],
        );
      },
    );
  }

  Widget _reload(bool isDark) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: TextButton.icon(
      onPressed: _creating
          ? null
          : () => setState(() {
              _data = _load();
            }),
      style: TextButton.styleFrom(
        foregroundColor: isDark
            ? SupportWorkColors.textSecondary
            : AppColors.primary,
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        textStyle: SupportWorkText.sans(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: isDark ? SupportWorkColors.textSecondary : AppColors.primary,
        ),
      ),
      icon: Icon(
        CupertinoIcons.arrow_2_circlepath,
        size: 13,
        color: isDark ? SupportWorkColors.textMuted : null,
      ),
      label: const Text(SupportOrderInformationStrings.reload),
    ),
  );
}

class _LinkedOrderTicketsSection extends StatefulWidget {
  const _LinkedOrderTicketsSection({
    required this.tickets,
    required this.grouped,
    required this.onSelect,
  });

  final List<SupportOrderLinkedTicket> tickets;
  final bool grouped;
  final ValueChanged<String> onSelect;

  @override
  State<_LinkedOrderTicketsSection> createState() =>
      _LinkedOrderTicketsSectionState();
}

class _LinkedOrderTicketsSectionState
    extends State<_LinkedOrderTicketsSection> {
  bool _showMonitoring = false;

  static bool _isMonitoringTicket(SupportOrderLinkedTicket ticket) =>
      ticket.subject.trimLeft().startsWith('Giám sát:');

  static String _rolePrefix(String? role) => switch (role) {
    'driver' => 'Tài xế',
    'customer' => 'Khách hàng',
    _ => SupportOrderInformationStrings.unknownRequester,
  };

  @override
  Widget build(BuildContext context) {
    if (widget.tickets.isEmpty) return const SizedBox.shrink();
    final humanTickets = widget.tickets
        .where((t) => !_isMonitoringTicket(t))
        .toList();
    final monitoringTickets = widget.tickets
        .where(_isMonitoringTicket)
        .toList();
    final collapseMonitoring = monitoringTickets.length >= 2;

    if (!widget.grouped) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final ticket in widget.tickets)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(CupertinoIcons.chat_bubble_2, size: 15),
                label: Text(
                  '${_rolePrefix(ticket.requesterRole)}: ${ticket.subject}',
                ),
                onPressed: () => widget.onSelect(ticket.id),
              ),
            ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 8),
            child: Text(
              'HỒ SƠ LIÊN QUAN (${widget.tickets.length})',
              style: SupportWorkText.sans(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: SupportWorkColors.textMuted,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: SupportWorkColors.panel,
              borderRadius: SupportWorkRadius.modalBorder,
              border: Border.all(color: SupportWorkColors.border),
              boxShadow: SupportWorkColors.cardShadow,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < humanTickets.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: SupportWorkColors.border,
                    ),
                  _LinkedTicketTile(
                    roleLabel: _rolePrefix(humanTickets[i].requesterRole),
                    subject: humanTickets[i].subject,
                    muted: false,
                    onTap: () => widget.onSelect(humanTickets[i].id),
                  ),
                ],
                if (monitoringTickets.isNotEmpty) ...[
                  if (humanTickets.isNotEmpty)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: SupportWorkColors.border,
                    ),
                  if (collapseMonitoring) ...[
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () =>
                            setState(() => _showMonitoring = !_showMonitoring),
                        hoverColor: SupportWorkColors.panelElevated,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                CupertinoIcons.clock,
                                size: 14,
                                color: SupportWorkColors.textMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${monitoringTickets.length} sự kiện giám sát tự động',
                                  style: SupportWorkText.sans(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: SupportWorkColors.textSecondary,
                                  ),
                                ),
                              ),
                              Icon(
                                _showMonitoring
                                    ? CupertinoIcons.chevron_up
                                    : CupertinoIcons.chevron_down,
                                size: 13,
                                color: SupportWorkColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_showMonitoring)
                      for (final ticket in monitoringTickets) ...[
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: SupportWorkColors.border,
                        ),
                        _LinkedTicketTile(
                          roleLabel: _rolePrefix(ticket.requesterRole),
                          subject: ticket.subject,
                          muted: true,
                          onTap: () => widget.onSelect(ticket.id),
                        ),
                      ],
                  ] else
                    _LinkedTicketTile(
                      roleLabel: _rolePrefix(
                        monitoringTickets.first.requesterRole,
                      ),
                      subject: monitoringTickets.first.subject,
                      muted: true,
                      onTap: () => widget.onSelect(monitoringTickets.first.id),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkedTicketTile extends StatelessWidget {
  const _LinkedTicketTile({
    required this.roleLabel,
    required this.subject,
    required this.muted,
    required this.onTap,
  });

  final String roleLabel;
  final String subject;
  final bool muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      hoverColor: SupportWorkColors.panelElevated,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                CupertinoIcons.chat_bubble_2,
                size: 14,
                color: muted
                    ? SupportWorkColors.textMuted
                    : SupportWorkColors.textSecondary,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    roleLabel,
                    style: SupportWorkText.sans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: SupportWorkColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subject,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: SupportWorkText.sans(
                      fontSize: 13,
                      fontWeight: muted ? FontWeight.w400 : FontWeight.w600,
                      color: muted
                          ? SupportWorkColors.textSecondary
                          : SupportWorkColors.text,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                CupertinoIcons.chevron_right,
                size: 13,
                color: SupportWorkColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
