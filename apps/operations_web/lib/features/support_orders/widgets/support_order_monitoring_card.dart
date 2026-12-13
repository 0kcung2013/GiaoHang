import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support/widgets/support_work_theme.dart';
import '../utils/support_order_ui.dart';
import 'support_order_information_components.dart';

class SupportOrderMonitoringCard extends StatelessWidget {
  const SupportOrderMonitoringCard({
    required this.order,
    this.collapsible = false,
    this.heading = 'Giám sát hành trình',
    super.key,
  });
  final RiskOrderSummary order;
  final bool collapsible;
  final String heading;
  @override
  Widget build(BuildContext context) {
    final state = order.driverMonitoring;
    if (state == null) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final incident = state.incidentReason;
    final title = state.isReclaimed
        ? 'Đã thu hồi phân công'
        : incident != null
        ? 'Sự cố hành trình cần đối chiếu'
        : heading;
    return SupportOrderInfoSection(
      title: title,
      icon: CupertinoIcons.location_north,
      collapsible: collapsible,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (incident != null) ...[
            Text(
              incident == 'not_departed'
                  ? 'Chưa xuất phát sau 10 phút'
                  : 'Mất GPS liên tục 10 phút',
              style: isDark
                  ? SupportWorkText.sans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.warning,
                    )
                  : AppTextStyles.labelMedium.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
            ),
            const SizedBox(height: 4),
            Text(
              state.isReclaimed
                  ? 'Đơn đã quay về tìm tài xế thay thế. Hồ sơ và hội thoại của tài xế cũ được giữ lại.'
                  : 'Giữ nguyên người giữ hàng. CSKH liên hệ xác minh và theo dõi giao hàng.',
              style: isDark
                  ? SupportWorkText.sans(
                      fontSize: 12.5,
                      color: SupportWorkColors.textSecondary,
                    )
                  : AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 12),
          ],
          SupportOrderInfoFacts(
            columns: 3,
            children: [
              SupportOrderInfoFact(
                label: 'Nhận đơn',
                value: SupportOrderUi.formatDateTime(
                  state.acceptedAt.toLocal(),
                ),
                mono: true,
              ),
              SupportOrderInfoFact(
                label: 'Xuất phát',
                value: state.departedAt == null
                    ? state.atPickupAt == null
                          ? 'Chưa xác nhận'
                          : 'Đã ở điểm lấy'
                    : SupportOrderUi.formatDateTime(
                        state.departedAt!.toLocal(),
                      ),
                mono: state.departedAt != null,
              ),
              SupportOrderInfoFact(
                label: 'GPS hợp lệ gần nhất',
                value: state.lastReceivedAt == null
                    ? 'Chưa có mẫu mới'
                    : SupportOrderUi.formatDateTime(
                        state.lastReceivedAt!.toLocal(),
                      ),
                mono: state.lastReceivedAt != null,
              ),
              if (state.incidentAt != null)
                SupportOrderInfoFact(
                  label: 'Phát hiện sự cố',
                  value: SupportOrderUi.formatDateTime(
                    state.incidentAt!.toLocal(),
                  ),
                  mono: true,
                ),
              if (state.reclaimedAt != null)
                SupportOrderInfoFact(
                  label: 'Thu hồi',
                  value: SupportOrderUi.formatDateTime(
                    state.reclaimedAt!.toLocal(),
                  ),
                  mono: true,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
