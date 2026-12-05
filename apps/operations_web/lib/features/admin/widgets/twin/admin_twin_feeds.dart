import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../constants/admin_twin_strings.dart';
import '../../models/admin_section.dart';
import '../../models/admin_twin_snapshot.dart';
import 'admin_twin_panel.dart';

/// Bảng danh sách cảnh báo đang mở cho Admin Digital Twin.
/// Phân tách rõ nhóm "Cần xử lý" (khớp với lõi điều hành) và nhóm "Tự động".
class AdminTwinAlertsPanel extends StatefulWidget {
  const AdminTwinAlertsPanel({
    required this.snapshot,
    required this.onNavigate,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final ValueChanged<AdminSection> onNavigate;

  @override
  State<AdminTwinAlertsPanel> createState() => _AdminTwinAlertsPanelState();
}

class _AdminTwinAlertsPanelState extends State<AdminTwinAlertsPanel> {
  bool _showAuto = false;

  Color _color(String severity) => switch (severity) {
    'critical' => ReviewHudColors.red,
    'high' => ReviewHudColors.amber,
    'warning' => ReviewHudColors.blue,
    _ => ReviewHudColors.cyan,
  };

  AdminSection _target(AdminTwinAlert alert) => switch (alert.type) {
    'order_expiring' => AdminSection.orders,
    'monitoring_gps' => AdminSection.journeys,
    _ => AdminSection.monitoring,
  };

  @override
  Widget build(BuildContext context) {
    final actionable = widget.snapshot.actionableAlerts;
    final auto = widget.snapshot.autoAlerts;
    final showingAuto = _showAuto && auto.isNotEmpty;
    final items = showingAuto ? auto : actionable;

    return AdminTwinPanel(
      title: AdminTwinStrings.alertsTitle,
      icon: Icons.notifications_active_outlined,
      accent: actionable.isEmpty ? ReviewHudColors.emerald : ReviewHudColors.red,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (auto.isNotEmpty) ...[
            ReviewHudPillButton(
              label: 'Cần xử lý (${actionable.length})',
              selected: !showingAuto,
              onTap: () => setState(() => _showAuto = false),
            ),
            const SizedBox(width: 4),
            ReviewHudPillButton(
              label: 'Tự động (${auto.length})',
              selected: showingAuto,
              onTap: () => setState(() => _showAuto = true),
            ),
          ] else if (actionable.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: ReviewHudColors.red.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: ReviewHudColors.red.withValues(alpha: 0.55),
                ),
              ),
              child: Text(
                '${actionable.length}',
                style: AppTextStyles.mono.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: ReviewHudColors.red,
                ),
              ),
            ),
        ],
      ),
      child: items.isEmpty
          ? const AdminTwinNote(AdminTwinStrings.alertsEmpty)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length && i < 5; i++) ...[
                  if (i > 0) const SizedBox(height: 6),
                  _AlertTile(
                    alert: items[i],
                    color: _color(items[i].severity),
                    now: widget.snapshot.generatedAt,
                    onTap: () => widget.onNavigate(_target(items[i])),
                  ),
                ],
                if (items.length > 5)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      AdminTwinStrings.more(items.length - 5),
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 10,
                        color: ReviewHudColors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({
    required this.alert,
    required this.color,
    required this.now,
    required this.onTap,
  });

  final AdminTwinAlert alert;
  final Color color;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final agoText = AdminTwinStrings.ago(alert.at, now);
    return Material(
      color: const Color(0x88040C1B),
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: color.withValues(alpha: 0.08),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: ReviewHudColors.borderSubtle),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 3, color: color),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 7,
                      horizontal: 9,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          alert.message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            fontSize: 11.5,
                            color: ReviewHudColors.text,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          children: [
                            Text(
                              AdminTwinStrings.severity(alert.severity),
                              style: AppTextStyles.mono.copyWith(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: color,
                              ),
                            ),
                            if (alert.code != null)
                              Text(
                                alert.code!,
                                style: AppTextStyles.mono.copyWith(
                                  fontSize: 9.5,
                                  color: ReviewHudColors.cyan,
                                ),
                              ),
                            if (alert.driverCode != null)
                              Text(
                                alert.driverCode!,
                                style: AppTextStyles.mono.copyWith(
                                  fontSize: 9.5,
                                  color: ReviewHudColors.amber,
                                ),
                              ),
                            if (agoText.isNotEmpty)
                              Text(
                                agoText,
                                style: AppTextStyles.mono.copyWith(
                                  fontSize: 9.5,
                                  color: ReviewHudColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: ReviewHudColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dòng sự kiện thời gian thực (đơn mới, hồ sơ CSKH, sự cố rủi ro).
class AdminTwinRealtimeFeedPanel extends StatelessWidget {
  const AdminTwinRealtimeFeedPanel({
    required this.snapshot,
    required this.onNavigate,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final ValueChanged<AdminSection> onNavigate;

  Color _kindColor(String kind) => switch (kind) {
    'order' => ReviewHudColors.cyan,
    'ticket' => ReviewHudColors.amber,
    'risk' => ReviewHudColors.red,
    _ => ReviewHudColors.blue,
  };

  String _kindLabel(String kind) => switch (kind) {
    'order' => 'Đơn hàng',
    'ticket' => 'Hỗ trợ',
    'risk' => 'Sự cố',
    _ => kind,
  };

  AdminSection _target(String kind) => switch (kind) {
    'order' => AdminSection.orders,
    _ => AdminSection.monitoring,
  };

  @override
  Widget build(BuildContext context) {
    final items = snapshot.feed;
    return AdminTwinPanel(
      title: AdminTwinStrings.feedTitle,
      icon: Icons.bolt_rounded,
      accent: ReviewHudColors.blue,
      child: items.isEmpty
          ? const AdminTwinNote(AdminTwinStrings.feedEmpty)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length && i < 6; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 8,
                      color: ReviewHudColors.borderSubtle,
                    ),
                  InkWell(
                    onTap: () => onNavigate(_target(items[i].kind)),
                    borderRadius: BorderRadius.circular(5),
                    hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.06),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 5,
                        horizontal: 4,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _kindColor(
                                items[i].kind,
                              ).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: _kindColor(
                                  items[i].kind,
                                ).withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              _kindLabel(items[i].kind),
                              style: AppTextStyles.mono.copyWith(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: _kindColor(items[i].kind),
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  items[i].code ?? items[i].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.mono.copyWith(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: ReviewHudColors.text,
                                  ),
                                ),
                                Text(
                                  items[i].status != null
                                      ? AdminTwinStrings.statusLabel(
                                          items[i].status!,
                                        )
                                      : items[i].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    fontSize: 10.5,
                                    color: items[i].slaOverdue
                                        ? ReviewHudColors.red
                                        : ReviewHudColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AdminTwinStrings.ago(
                              items[i].at,
                              snapshot.generatedAt,
                            ),
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 9.5,
                              color: ReviewHudColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
