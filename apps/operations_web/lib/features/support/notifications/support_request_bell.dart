import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import 'support_alert_item.dart';
import 'support_request_alert_strings.dart';
import 'support_request_alerts_host.dart';
import 'support_request_alerts_controller.dart';
import 'support_request_inbox.dart';

class SupportRequestBell extends StatelessWidget {
  const SupportRequestBell({super.key, this.foregroundColor});
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final controller = SupportRequestAlertsScope.maybeOf(context);
    final count = controller?.unreadCount ?? 0;
    return IconButton(
      tooltip: controller?.adminDecisionsOnly == true
          ? SupportRequestAlertStrings.adminTitle
          : SupportRequestAlertStrings.title,
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: foregroundColor ?? AppColors.primary,
      ),
      onPressed: controller == null
          ? null
          : () => _openInbox(context, controller),
      icon: Badge.count(
        count: count,
        isLabelVisible: count > 0,
        backgroundColor: AppColors.accent,
        textColor: AppColors.textOnAccent,
        child: Icon(
          controller?.failed == true
              ? Icons.notifications_paused_outlined
              : Icons.notifications_outlined,
        ),
      ),
    );
  }

  Future<void> _openInbox(
    BuildContext context,
    SupportRequestAlertsController controller,
  ) async {
    final selected = await showModalBottomSheet<SupportAlertItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.bgCard,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SupportRequestInbox(controller: controller),
    );
    if (selected != null && context.mounted) {
      controller.markAlertRead(selected);
      if (selected.isRisk) {
        context.go(
          Uri(
            path: '/support-risk',
            queryParameters: {'risk': selected.id},
          ).toString(),
        );
      } else {
        context.push(
          '${controller.adminDecisionsOnly ? '/admin-ticket' : '/support-ticket'}/${selected.id}',
        );
      }
    }
  }
}
