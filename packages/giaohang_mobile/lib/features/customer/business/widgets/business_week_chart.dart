import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_strings.dart';
import 'business_ui.dart';

/// Biểu đồ cột 7 ngày gần nhất. Mỗi cột có số đơn in rõ nên không phụ thuộc
/// vào màu; cột hôm nay dùng màu nhấn.
class BusinessWeekChart extends StatelessWidget {
  const BusinessWeekChart({super.key, required this.week, required this.today});

  /// 7 giá trị, từ cũ đến hôm nay.
  final List<int> week;
  final DateTime today;

  static const _barArea = 88.0;
  static const _weekdays = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];

  @override
  Widget build(BuildContext context) {
    final max = week.fold<int>(0, (m, v) => v > m ? v : m);
    final days = [
      for (var i = 0; i < week.length; i++)
        DateTime(today.year, today.month, today.day - (week.length - 1 - i)),
    ];
    return BusinessSurface(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(BusinessText.last7Days, style: AppTextStyles.headingSmall),
            const SizedBox(height: 2),
            Text(
              BusinessText.last7DaysHint,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Semantics(
              label: BusinessText.chartSemantics(week.join(', ')),
              excludeSemantics: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < week.length; i++)
                    Expanded(
                      child: _Bar(
                        value: week[i],
                        max: max,
                        label: i == week.length - 1
                            ? BusinessText.today
                            : _weekdays[days[i].weekday % 7],
                        highlighted: i == week.length - 1,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.value,
    required this.max,
    required this.label,
    required this.highlighted,
  });
  final int value;
  final int max;
  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final fraction = max == 0 ? 0.0 : value / max;
    final height = value == 0
        ? 6.0
        : 12 + (BusinessWeekChart._barArea - 12) * fraction;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$value',
            style: AppTextStyles.labelSmall.copyWith(
              color: highlighted ? AppColors.accent : AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppDuration.normal,
          curve: AppCurve.decelerate,
          width: 22,
          height: height,
          decoration: BoxDecoration(
            borderRadius: AppRadius.sm,
            color: highlighted
                ? AppColors.accent
                : AppColors.primary.withValues(alpha: value == 0 ? 0.12 : 0.82),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: highlighted ? AppColors.textPrimary : AppColors.textMuted,
              fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
              letterSpacing: 0,
            ),
          ),
        ),
      ],
    );
  }
}

/// Ngày hiện tại theo giờ Việt Nam, để màn hình không tự đọc đồng hồ trong build.
DateTime businessToday() => VietnamTime.dateOnly(VietnamTime.now());
