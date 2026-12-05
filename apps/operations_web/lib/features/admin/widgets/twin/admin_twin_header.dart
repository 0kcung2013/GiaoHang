import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../support_orders/utils/support_order_ui.dart';
import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../constants/admin_strings.dart';
import '../../constants/admin_twin_strings.dart';

/// Thanh tiêu đề Digital Twin cho Admin: chọn khoảng thời gian, làm mới và trạng thái đồng bộ.
/// Tích hợp sẵn rãnh tiến trình 2px ở đáy để không gây giật bố cục khi đồng bộ lại.
class AdminTwinHeader extends StatelessWidget {
  const AdminTwinHeader({
    required this.range,
    required this.loading,
    required this.syncedAt,
    required this.onRangeChanged,
    required this.onRefresh,
    super.key,
  });

  final String range;
  final bool loading;
  final DateTime? syncedAt;
  final ValueChanged<String> onRangeChanged;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 780 || largeText;
        final refreshButton = OutlinedButton.icon(
          onPressed: loading ? null : onRefresh,
          style: OutlinedButton.styleFrom(
            foregroundColor: ReviewHudColors.cyan,
            backgroundColor: const Color(0xFF0A1A33),
            side: const BorderSide(color: ReviewHudColors.borderStrong),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(7),
            ),
          ),
          icon: const Icon(Icons.refresh_rounded, size: 16),
          label: const Text(AdminStrings.refresh),
        );

        final rangePills = Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0xFF040D1E),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: ReviewHudColors.border),
          ),
          child: Wrap(
            spacing: 2,
            runSpacing: 2,
            children: [
              for (final entry in AdminTwinStrings.ranges.entries)
                ReviewHudPillButton(
                  key: ValueKey('admin-twin-range-${entry.key}'),
                  label: entry.value,
                  selected: range == entry.key,
                  onTap: () {
                    if (range != entry.key) onRangeChanged(entry.key);
                  },
                ),
            ],
          ),
        );

        final statusRow = Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: ReviewHudColors.emerald.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: ReviewHudColors.emerald.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: ReviewHudColors.emerald,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    AdminTwinStrings.live,
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: ReviewHudColors.emerald,
                    ),
                  ),
                ],
              ),
            ),
            if (syncedAt != null)
              Text(
                AdminTwinStrings.synced(
                  SupportOrderUi.formatDateTime(syncedAt!),
                ),
                style: AppTextStyles.mono.copyWith(
                  fontSize: 10.5,
                  color: ReviewHudColors.textMuted,
                ),
              ),
          ],
        );

        final titleBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AdminStrings.overview,
              style: AppTextStyles.headingLarge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              AdminTwinStrings.bannerSubtitle,
              style: AppTextStyles.mono.copyWith(
                fontSize: 10,
                letterSpacing: 1.0,
                color: ReviewHudColors.cyan.withValues(alpha: 0.88),
              ),
            ),
          ],
        );

        final body = compact
            ? Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    titleBlock,
                    const SizedBox(height: 10),
                    statusRow,
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [rangePills, refreshButton],
                    ),
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: titleBlock),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.end,
                        children: [statusRow, rangePills, refreshButton],
                      ),
                    ),
                  ],
                ),
              );

        return Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0A1B36), Color(0xFF071326)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ReviewHudColors.borderStrong),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              body,
              SizedBox(
                height: 2,
                child: loading
                    ? const LinearProgressIndicator(
                        minHeight: 2,
                        color: ReviewHudColors.cyan,
                        backgroundColor: Colors.transparent,
                      )
                    : const ColoredBox(color: Colors.transparent),
              ),
            ],
          ),
        );
      },
    );
  }
}
