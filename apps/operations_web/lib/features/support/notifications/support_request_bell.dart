import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import '../widgets/support_work_theme.dart';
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
    final tooltip = controller?.adminDecisionsOnly == true
        ? SupportRequestAlertStrings.adminTitle
        : SupportRequestAlertStrings.title;
    final iconColor = foregroundColor ?? SupportWorkColors.cyan;

    return Tooltip(
      message: tooltip,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: const Key('support-request-bell-button'),
          onTap: controller == null
              ? null
              : () => _openInbox(context, controller),
          borderRadius: SupportWorkRadius.controlBorder,
          hoverColor: SupportWorkColors.cyanSoft,
          focusColor: SupportWorkColors.cyanSoft,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: count > 0
                  ? SupportWorkColors.cyanSoft
                  : Colors.transparent,
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(
                color: count > 0
                    ? SupportWorkColors.cyanBorder
                    : Colors.transparent,
              ),
            ),
            child: Badge.count(
              count: count,
              isLabelVisible: count > 0,
              backgroundColor: AppColors.accent,
              textColor: AppColors.textOnAccent,
              child: Icon(
                controller?.failed == true
                    ? Icons.notifications_paused_outlined
                    : count > 0
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_outlined,
                color: iconColor,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openInbox(
    BuildContext context,
    SupportRequestAlertsController controller,
  ) async {
    final desktop = MediaQuery.sizeOf(context).width >= 760;
    final selected = await showGeneralDialog<SupportAlertItem>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: SupportRequestAlertStrings.close,
      barrierColor: SupportWorkColors.modalOverlay,
      transitionDuration: supportWorkMotion(context, 160),
      pageBuilder: (dialogContext, _, _) {
        final panel = Theme(
          data: supportWorkThemeData(Theme.of(dialogContext)),
          child: Material(
            color: SupportWorkColors.panel,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: desktop
                  ? SupportWorkRadius.modalBorder
                  : const BorderRadius.vertical(top: Radius.circular(20)),
              side: const BorderSide(color: SupportWorkColors.borderStrong),
            ),
            clipBehavior: Clip.antiAlias,
            child: SupportRequestInbox(controller: controller),
          ),
        );
        final reducedMotion = MediaQuery.disableAnimationsOf(dialogContext);
        final framed = SafeArea(
          child: Align(
            alignment: desktop ? Alignment.topLeft : Alignment.bottomCenter,
            child: Padding(
              padding: desktop
                  ? const EdgeInsets.fromLTRB(234, 14, 16, 14)
                  : EdgeInsets.zero,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: desktop ? 460 : 560,
                  maxHeight: desktop
                      ? MediaQuery.sizeOf(dialogContext).height - 28
                      : MediaQuery.sizeOf(dialogContext).height * 0.78,
                ),
                child: panel,
              ),
            ),
          ),
        );
        if (reducedMotion) return framed;
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
          child: framed,
        );
      },
      transitionBuilder: (dialogContext, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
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
      } else if (selected.isMonitoring && !controller.adminDecisionsOnly) {
        context.go(
          Uri(
            path: '/support-monitoring',
            queryParameters: {'ticket': selected.id},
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
