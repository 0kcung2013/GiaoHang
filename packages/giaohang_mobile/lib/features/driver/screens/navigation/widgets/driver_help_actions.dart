import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../../../core/mobile_app_role.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../assistant/models/assistant_models.dart';
import '../../../../assistant/screens/assistant_chat_screen.dart';
import '../../../../order_help/data/customer_support_ticket_repository.dart';
import '../../../../risk_reports/data/participant_risk_report_query_repository.dart';
import '../../../../risk_reports/models/participant_risk_report_summary.dart';
import '../../../../risk_reports/utils/risk_report_strings.dart';
import '../../../../risk_reports/widgets/risk_chat_sheet.dart';
import '../../../../risk_reports/widgets/risk_report_sheet.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'driver_risk_action.dart';
import 'driver_support_action.dart';

Future<void> openDriverHelpMenuSheet(
  BuildContext context, {
  required OrderModel order,
  double? initialLatitude,
  double? initialLongitude,
}) async {
  final driverId = order.driverId;
  final activeRiskReport = _findActiveRiskReport(order);

  final choice = await showModalBottomSheet<_DriverHelpChoice>(
    context: context,
    backgroundColor: DriverColors.bgCard,
    shape: const RoundedRectangleBorder(borderRadius: DriverRadius.xl2),
    builder: (_) => _DriverHelpActionSheet(
      canAskAssistant: driverId != null,
      canReportRisk: order.status != 'delivered' && order.status != 'returned',
      activeRiskReport: activeRiskReport,
    ),
  );
  if (choice == null || !context.mounted) return;

  switch (choice) {
    case _DriverHelpChoice.activeRiskChat:
      final report = await activeRiskReport;
      if (report != null && driverId != null && context.mounted) {
        final repo = SupabaseParticipantRiskReportQueryRepository();
        await showParticipantRiskChatSheet(
          context,
          report: report,
          requesterId: driverId,
          orderCode: order.trackingCode,
          repository: repo,
        );
      }
      break;
    case _DriverHelpChoice.assistant:
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => AssistantChatScreen(
            role: MobileAppRole.driver,
            screenContext: order.trackingCode.isEmpty
                ? null
                : 'tracking:${order.trackingCode}',
            lockedSupportOrder: AssistantSupportOrder(
              id: order.id,
              trackingCode: order.trackingCode,
              statusLabel: '',
              pickupAddress: order.pickupAddress,
              deliveryAddress: order.deliveryAddress,
            ),
          ),
        ),
      );
      break;
    case _DriverHelpChoice.risk:
      await showRiskReportSheet(
        context,
        order: order,
        role: RiskReporterRole.driver,
        initialLatitude: initialLatitude,
        initialLongitude: initialLongitude,
      );
      break;
  }
}

Future<ParticipantRiskReportSummary?> _findActiveRiskReport(
  OrderModel order,
) async {
  if (order.driverId == null) return null;
  try {
    final reports = await SupabaseParticipantRiskReportQueryRepository()
        .fetchForOrder(order.id);
    return reports.where((item) => !item.status.isClosed).firstOrNull;
  } catch (_) {
    // Keep the other support actions available while offline.
    return null;
  }
}

class DriverHelpActions extends StatelessWidget {
  const DriverHelpActions({
    required this.order,
    this.initialLatitude,
    this.initialLongitude,
    this.dark = false,
    this.collapsed = false,
    this.supportRepository,
    super.key,
  });

  final OrderModel order;
  final double? initialLatitude;
  final double? initialLongitude;
  final bool dark;
  final bool collapsed;
  final ParticipantSupportTicketRepository? supportRepository;

  @override
  Widget build(BuildContext context) {
    if (collapsed) {
      return _CollapsedDriverHelpActions(
        order: order,
        initialLatitude: initialLatitude,
        initialLongitude: initialLongitude,
      );
    }

    return Wrap(
      alignment: WrapAlignment.end,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        DriverSupportAction(
          order: order,
          dark: dark,
          repository: supportRepository,
        ),
        DriverRiskAction(
          order: order,
          initialLatitude: initialLatitude,
          initialLongitude: initialLongitude,
          dark: dark,
        ),
      ],
    );
  }
}

enum _DriverHelpChoice { activeRiskChat, assistant, risk }

class _CollapsedDriverHelpActions extends StatelessWidget {
  const _CollapsedDriverHelpActions({
    required this.order,
    required this.initialLatitude,
    required this.initialLongitude,
  });

  final OrderModel order;
  final double? initialLatitude;
  final double? initialLongitude;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Hỗ trợ và báo cáo sự cố',
      child: Material(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.full,
        elevation: 3,
        shadowColor: DriverColors.primary.withValues(alpha: 0.2),
        child: IconButton(
          key: const Key('driver-help-menu-button'),
          onPressed: () => openDriverHelpMenuSheet(
            context,
            order: order,
            initialLatitude: initialLatitude,
            initialLongitude: initialLongitude,
          ),
          tooltip: 'Hỗ trợ và sự cố',
          icon: const Icon(
            Icons.headset_mic_rounded,
            color: DriverColors.info,
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _DriverHelpActionSheet extends StatelessWidget {
  const _DriverHelpActionSheet({
    required this.canAskAssistant,
    required this.canReportRisk,
    required this.activeRiskReport,
  });

  final bool canAskAssistant;
  final bool canReportRisk;
  final Future<ParticipantRiskReportSummary?> activeRiskReport;

  static const _title = 'Hỗ trợ chuyến đi';
  static const _assistantTitle = 'Hỏi Trợ lý AI';
  static const _assistantSubtitle = 'Tra cứu đơn và hỏi cách xử lý';
  static const _incidentSubtitle =
      'Gửi báo cáo về hàng hóa, lấy hoặc giao hàng';
  static const _activeReportTitle = 'Trao đổi báo cáo đang xử lý';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenH,
          AppSpacing.sm,
          AppSpacing.screenH,
          AppSpacing.xl2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: AppSpacing.xl4,
                height: AppSpacing.xs,
                decoration: BoxDecoration(
                  color: DriverColors.border,
                  borderRadius: DriverRadius.full,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(_title, style: AppTextStyles.headingMedium),
            const SizedBox(height: AppSpacing.md),
            _DriverHelpActionTile(
              key: const Key('driver-help-assistant-option'),
              icon: const _DriverHelpArtwork(
                'assets/images/driver_help_ai.png',
              ),
              color: DriverColors.info,
              title: _assistantTitle,
              subtitle: _assistantSubtitle,
              emphasized: canAskAssistant,
              onTap: canAskAssistant
                  ? () => Navigator.pop(context, _DriverHelpChoice.assistant)
                  : null,
            ),
            if (canReportRisk) ...[
              const SizedBox(height: AppSpacing.sm),
              _DriverHelpActionTile(
                key: const Key('driver-help-risk-option'),
                icon: const _DriverHelpArtwork(
                  'assets/images/driver_help_incident.png',
                ),
                color: DriverColors.warning,
                title: RiskReportStrings.driverIncidentTitle,
                subtitle: _incidentSubtitle,
                onTap: () => Navigator.pop(context, _DriverHelpChoice.risk),
              ),
            ],
            FutureBuilder<ParticipantRiskReportSummary?>(
              future: activeRiskReport,
              builder: (context, snapshot) {
                final report = snapshot.data;
                if (report == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: _DriverHelpActionTile(
                    key: const Key('driver-help-active-risk-chat-option'),
                    icon: const Icon(
                      Icons.mark_chat_unread_rounded,
                      color: DriverColors.accentInk,
                      size: 24,
                    ),
                    color: DriverColors.accent,
                    title: _activeReportTitle,
                    subtitle: report.title,
                    onTap: () => Navigator.pop(
                      context,
                      _DriverHelpChoice.activeRiskChat,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DriverHelpArtwork extends StatelessWidget {
  const _DriverHelpArtwork(this.path);

  final String path;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 36,
    child: Image.asset(
      path,
      package: 'giaohang_mobile',
      excludeFromSemantics: true,
      // The mobile package's own asset bundle uses unprefixed paths.
      errorBuilder: (_, _, _) => Image.asset(path, excludeFromSemantics: true),
    ),
  );
}

class _DriverHelpActionTile extends StatelessWidget {
  const _DriverHelpActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.emphasized = false,
    super.key,
  });

  final Widget icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: emphasized
          ? Color.alphaBlend(color.withValues(alpha: 0.06), DriverColors.bgCard)
          : DriverColors.bgCard,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: emphasized
              ? color.withValues(alpha: 0.25)
              : DriverColors.border,
        ),
        borderRadius: AppRadius.xl,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: AppSpacing.xl5,
                height: AppSpacing.xl5,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: DriverRadius.md,
                ),
                alignment: Alignment.center,
                child: icon,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: DriverColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: DriverColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
