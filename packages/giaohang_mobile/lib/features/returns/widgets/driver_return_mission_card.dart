import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../core/theme/mobile_ui_style.dart';

const _missionCardShadow = <BoxShadow>[
  BoxShadow(color: Color(0x0F0B1C30), blurRadius: 16, offset: Offset(0, 6)),
];

class DriverReturnMissionCard extends StatelessWidget {
  const DriverReturnMissionCard({
    required this.mission,
    required this.onOpen,
    super.key,
  });

  final OrderReturn? mission;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final item = mission;

    return Semantics(
      container: true,
      label: 'Nhiệm vụ hoàn đơn',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: style.bgCard,
          borderRadius: style.radius.xl,
          border: Border.all(color: style.border),
          boxShadow: _missionCardShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: style.accentLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    item == null
                        ? Icons.sync_rounded
                        : Icons.keyboard_return_rounded,
                    color: style.accentInk,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item == null
                            ? 'Đang nhận lệnh hoàn đơn'
                            : 'Hoàn hàng về điểm lấy',
                        style: AppTextStyles.headingSmall.copyWith(
                          color: style.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (item != null && item.driverReturnEarning > 0) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: style.success.withValues(alpha: 0.1),
                            borderRadius: style.radius.full,
                          ),
                          child: Text(
                            'Phụ cấp hoàn: +${formatVnd(item.driverReturnEarning)}',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: style.success,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: style.bgWarm,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.location_on_rounded,
                      size: 18,
                      color: style.accentInk,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      item?.destinationAddress ??
                          'CSKH đang đồng bộ địa chỉ và lộ trình hoàn trả.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: style.textPrimary,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (item != null) ...[
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('open-return-mission-button'),
                  onPressed: onOpen,
                  icon: const Icon(Icons.navigation_rounded, size: 20),
                  label: Text(
                    item.canStart
                        ? 'Mở lộ trình hoàn hàng'
                        : 'Tiếp tục hoàn hàng',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: style.accent,
                    foregroundColor: style.textOnAccent,
                    minimumSize: const Size.fromHeight(52),
                    elevation: 0,
                    textStyle: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: style.radius.full,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
