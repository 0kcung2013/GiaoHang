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
import '../data/support_ticket_repository.dart';
import '../data/support_order_context_repository.dart';
import '../models/support_ticket.dart';
import 'support_case_order_tools.dart';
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
            if (widget.showOverviewCard)
              SupportCaseOrderTools(
                order: order,
                prioritizePayment:
                    SupportIssue.fromSubject(widget.subject ?? '') ==
                    SupportIssue.payment,
                onContactCustomer: onContactCustomer,
                onContactDriver: onContactDriver,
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
              for (final ticket in row.tickets)
                if (ticket.id != widget.currentTicketId)
                  TextButton.icon(
                    icon: Icon(
                      CupertinoIcons.chat_bubble_2,
                      size: 15,
                      color: isDark ? SupportWorkColors.cyan : null,
                    ),
                    label: Text(
                      '${switch (ticket.requesterRole) {
                        'driver' => 'Tài xế',
                        'customer' => 'Khách hàng',
                        _ => SupportOrderInformationStrings.unknownRequester,
                      }}: ${ticket.subject}',
                    ),
                    onPressed: () {
                      if (widget.onSelectLinkedTicket != null) {
                        widget.onSelectLinkedTicket!(ticket.id);
                      } else {
                        context.push('/support-ticket/${ticket.id}');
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
        foregroundColor: isDark ? SupportWorkColors.cyan : AppColors.primary,
        minimumSize: const Size(0, 32),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        textStyle: SupportWorkText.sans(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: isDark ? SupportWorkColors.cyan : AppColors.primary,
        ),
      ),
      icon: Icon(
        CupertinoIcons.arrow_2_circlepath,
        size: 13.5,
        color: isDark ? SupportWorkColors.cyan : null,
      ),
      label: const Text(SupportOrderInformationStrings.reload),
    ),
  );
}
